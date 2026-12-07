#!/usr/bin/env python3
"""Ivy: a psychological horror game set inside a fake operating system.

Everything happens inside the game's own pretend computer. The game does not
read your real programs, files, microphone or camera. It talks to a local
Ollama model (on this computer only) and keeps its memory encrypted.
"""
import argparse
import atexit
import base64
import json
import os
import secrets
import shutil
import socket
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

VERSION = "2.0.0"
HERE = Path(__file__).resolve().parent
GAME = HERE / "game"
# Her own Ollama and model, downloaded by install.sh next to the game
OWN_OLLAMA = HERE / "ollama" / "bin" / "ollama"
OWN_MODELS = HERE / "models"
OWN_BRAIN = HERE / "brain"

def _xdg(var, default):
    v = os.environ.get(var)
    return Path(v) if v else Path.home() / default

DATA_DIR = _xdg("XDG_DATA_HOME", ".local/share") / "ivy"
CONFIG_DIR = _xdg("XDG_CONFIG_HOME", ".config") / "ivy"
CACHE_DIR = _xdg("XDG_CACHE_HOME", ".cache") / "ivy"
SAVE = DATA_DIR / "ivy-os.save"
OLD_SAVE = DATA_DIR / "ivy.save"        # the terminal version's save
REMNANT = DATA_DIR / ".remnant"
KEY_FILE = DATA_DIR / ".key"
CONFIG = CONFIG_DIR / "config.json"
WINDOW_PROFILE = CACHE_DIR / "window"
MAGIC = b"IVYENC1\n"
MAX_BODY = 4 * 1024 * 1024

DEFAULT_CONFIG = {
    "ai": True,
    "model": "",
    "ollama_url": "http://localhost:11434",
    "sound": True,
}
PREFERRED_MODELS = ["mistral-nemo", "llama3.1", "llama3.2", "qwen2.5", "qwen3",
                    "gemma3", "gemma2", "mistral", "dolphin", "llama3", "phi4"]

try:
    from cryptography.hazmat.primitives.ciphers.aead import AESGCM
except ImportError:  # pragma: no cover
    AESGCM = None


# ---------------------------------------------------------------- storage

def secure_dir(p):
    p.mkdir(parents=True, exist_ok=True)
    try:
        os.chmod(p, 0o700)
    except OSError:
        pass

def write_private(path, data):
    """Write bytes atomically, readable only by you."""
    secure_dir(path.parent)
    tmp = path.with_name(f".{path.name}.{secrets.token_hex(4)}.tmp")
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL | getattr(os, "O_NOFOLLOW", 0), 0o600)
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(data)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, path)
    finally:
        if tmp.exists():
            tmp.unlink()

def load_config():
    cfg = dict(DEFAULT_CONFIG)
    try:
        cfg.update(json.loads(CONFIG.read_text()))
    except (OSError, ValueError):
        pass
    if os.environ.get("IVY_MODEL"):
        cfg["model"] = os.environ["IVY_MODEL"]
    if os.environ.get("IVY_OLLAMA_URL"):
        cfg["ollama_url"] = os.environ["IVY_OLLAMA_URL"]
    return cfg

def save_config(cfg):
    secure_dir(CONFIG_DIR)
    keep = {k: cfg[k] for k in cfg if k in DEFAULT_CONFIG or k == "allow_remote_ai"}
    write_private(CONFIG, (json.dumps(keep, indent=2) + "\n").encode())


# ---------------------------------------------------------------- encryption

def use_keyring():
    """The system keyring holds her save's key, except on KDE: there the keyring is
    KDE Wallet, which pops up asking for a password, so a private file is used."""
    v = os.environ.get("IVY_KEYRING")
    if v in ("0", "1"):
        return v == "1"
    desk = (os.environ.get("XDG_CURRENT_DESKTOP", "") + ":" + os.environ.get("DESKTOP_SESSION", "")).lower()
    return not ("kde" in desk or "plasma" in desk or os.environ.get("KDE_FULL_SESSION"))

def keyring_get():
    if not shutil.which("secret-tool"):
        return None
    try:
        r = subprocess.run(["secret-tool", "lookup", "application", "ivy", "item", "memory-key"],
                           capture_output=True, timeout=10)
        if r.returncode == 0 and r.stdout.strip():
            return base64.b64decode(r.stdout.strip())
    except (OSError, subprocess.SubprocessError, ValueError):
        pass
    return None

def keyring_put(key):
    if not shutil.which("secret-tool"):
        return False
    try:
        r = subprocess.run(["secret-tool", "store", "--label", "Ivy memory key",
                            "application", "ivy", "item", "memory-key"],
                           input=base64.b64encode(key), capture_output=True, timeout=10)
        return r.returncode == 0 and keyring_get() == key
    except (OSError, subprocess.SubprocessError):
        return False

def keyring_clear():
    if shutil.which("secret-tool"):
        try:
            subprocess.run(["secret-tool", "clear", "application", "ivy", "item", "memory-key"],
                           capture_output=True, timeout=10)
        except (OSError, subprocess.SubprocessError):
            pass

def get_key(create):
    ring = use_keyring()
    if ring:
        k = keyring_get()
        if k and len(k) == 32:
            return k
    try:
        k = base64.b64decode(KEY_FILE.read_bytes().strip())
        if len(k) == 32:
            return k
    except (OSError, ValueError):
        pass
    if not ring and (SAVE.exists() or OLD_SAVE.exists()):
        # a save from before, its key still in KDE Wallet: ask it one last time, then keep it in the file
        k = keyring_get()
        if k and len(k) == 32:
            write_private(KEY_FILE, base64.b64encode(k))
            keyring_clear()
            return k
    if not create:
        return None
    k = AESGCM.generate_key(bit_length=256)
    if not (ring and keyring_put(k)):
        write_private(KEY_FILE, base64.b64encode(k))
    return k

def key_place():
    if KEY_FILE.exists():
        return f"{KEY_FILE} (only you can read it)"
    if use_keyring() and keyring_get():
        return "your system keyring (libsecret)"
    return "not made yet"

def seal(obj):
    key = get_key(True)
    nonce = secrets.token_bytes(12)
    data = json.dumps(obj, separators=(",", ":")).encode()
    return MAGIC + nonce + AESGCM(key).encrypt(nonce, data, MAGIC)

def unseal(blob):
    if not blob.startswith(MAGIC):
        raise ValueError("not an Ivy save")
    key = get_key(False)
    if not key:
        raise ValueError("the key for this save is missing")
    nonce, ct = blob[len(MAGIC):len(MAGIC) + 12], blob[len(MAGIC) + 12:]
    return json.loads(AESGCM(key).decrypt(nonce, ct, MAGIC))

class SaveBroken(Exception):
    pass

def load_state():
    if not SAVE.exists():
        return None
    try:
        return unseal(SAVE.read_bytes())
    except Exception as e:  # tampered, wrong key, broken file
        raise SaveBroken(str(e) or e.__class__.__name__)

def save_state(state):
    write_private(SAVE, seal(state))


# ---------------------------------------------------------------- the old terminal Ivy

def _strs(v, limit):
    out = []
    if isinstance(v, dict):
        for k, x in v.items():
            if isinstance(x, (str, int, float)) and str(x).strip():
                out.append(f"{str(k).replace('f_', '').replace('_', ' ')}: {x}")
    elif isinstance(v, list):
        for x in v:
            if isinstance(x, str):
                out.append(x)
            elif isinstance(x, dict) and isinstance(x.get("text"), str):
                out.append(x["text"])
    return [s[:160] for s in out if s.strip()][-limit:]

def legacy_summary():
    """What the terminal version of Ivy knew, if its save is still here."""
    for path in (OLD_SAVE, REMNANT):
        if not path.exists():
            continue
        try:
            s = unseal(path.read_bytes())
        except Exception:
            continue
        if not isinstance(s, dict):
            continue
        out = {"from": path.name}
        for k in ("player", "player_name", "you", "user", "name"):
            v = s.get(k)
            if isinstance(v, str) and 0 < len(v) < 40 and v.lower() != "ivy":
                out["name"] = v
                break
        d = s.get("deaths")
        if isinstance(d, int):
            out["deaths"] = d
        elif isinstance(d, list):
            out["deaths"] = len(d)
        facts = _strs(s.get("facts"), 30)
        if facts:
            out["facts"] = facts
        said = _strs(s.get("said"), 20)
        if said:
            out["said"] = said
        chat = s.get("chat")
        if isinstance(chat, list):
            out["chat"] = [{"role": m["role"], "content": m["content"][:600]} for m in chat[-12:]
                           if isinstance(m, dict) and m.get("role") in ("user", "assistant")
                           and isinstance(m.get("content"), str)]
        return out
    return None


# ---------------------------------------------------------------- local AI

def is_local(url):
    host = (urllib.parse.urlparse(url).hostname or "").lower()
    return host in ("localhost", "::1") or host.startswith("127.")

class OwnAI:
    """Ivy's own copy of Ollama: started privately for the game, stopped when it ends."""
    def __init__(self):
        self.proc = None
        self.url = ""
        self.error = ""

    def installed(self):
        return OWN_OLLAMA.exists() and not os.environ.get("IVY_OLLAMA_URL")

    def brain(self):
        try:
            return OWN_BRAIN.read_text().strip()
        except OSError:
            return ""

    def start(self, wait=20):
        if self.proc or not self.installed():
            return bool(self.proc)
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0))
            port = s.getsockname()[1]
        home = HERE / "ollama-home"
        home.mkdir(exist_ok=True)
        env = dict(os.environ, OLLAMA_HOST=f"127.0.0.1:{port}", OLLAMA_MODELS=str(OWN_MODELS),
                   HOME=str(home), OLLAMA_NOHISTORY="1")
        secure_dir(CACHE_DIR)
        log = open(CACHE_DIR / "ollama.log", "ab")

        def die_with_us():
            try:  # if the game is killed, take Ollama with it
                import ctypes
                ctypes.CDLL("libc.so.6", use_errno=True).prctl(1, 15)  # PR_SET_PDEATHSIG, SIGTERM
            except Exception:
                pass
        try:
            self.proc = subprocess.Popen([str(OWN_OLLAMA), "serve"], env=env, stdin=subprocess.DEVNULL,
                                         stdout=log, stderr=log, start_new_session=True,
                                         preexec_fn=die_with_us)
        except OSError as e:
            self.error = f"her AI couldn't start ({e})"
            return False
        finally:
            log.close()
        self.url = f"http://127.0.0.1:{port}"
        opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        end = time.time() + wait
        while time.time() < end:
            if self.proc.poll() is not None:
                break
            try:
                opener.open(self.url + "/api/version", timeout=1).read()
                atexit.register(self.stop)
                return True
            except Exception:
                time.sleep(0.25)
        self.stop()
        self.error = f"her AI didn't start (see {CACHE_DIR / 'ollama.log'})"
        return False

    def stop(self):
        p, self.proc = self.proc, None
        if p and p.poll() is None:
            p.terminate()
            try:
                p.wait(timeout=5)
            except subprocess.TimeoutExpired:
                p.kill()

OWN = OwnAI()

class Mind:
    def __init__(self, cfg):
        self.cfg = cfg
        self.own = bool(OWN.url)
        self.url = (OWN.url or cfg.get("ollama_url", DEFAULT_CONFIG["ollama_url"])).rstrip("/")
        self.model = None
        self.models = []
        self.error = ""
        self.think_ok = True
        self.opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
        self.lock = threading.Lock()

    def _req(self, path, body=None, timeout=10):
        data = json.dumps(body).encode() if body is not None else None
        req = urllib.request.Request(self.url + path, data=data,
                                     headers={"Content-Type": "application/json"})
        with self.opener.open(req, timeout=timeout) as r:
            return json.loads(r.read().decode())

    def probe(self):
        self.model, self.models, self.error = None, [], ""
        if not self.cfg.get("ai", True):
            self.error = "switched off in settings"
            return False
        if not is_local(self.url) and not self.cfg.get("allow_remote_ai"):
            self.error = "the Ollama address isn't on this computer, so it isn't used"
            return False
        if OWN.error and not self.own:
            self.error = OWN.error
            return False
        try:
            tags = self._req("/api/tags", timeout=4)
        except Exception:
            self.error = ("her AI stopped (start the game again)" if self.own
                          else "Ollama isn't running (sudo systemctl start ollama)")
            return False
        self.models = [m.get("name", "") for m in tags.get("models", []) if m.get("name")]
        if not self.models:
            self.error = ("her model isn't downloaded (run ./install.sh again)" if self.own
                          else "Ollama has no models yet (ollama pull mistral-nemo)")
            return False
        want = self.cfg.get("model") or ""
        brain = OWN.brain() if self.own else ""
        if want and brain and not any(m == want or m.split(":")[0] == want for m in self.models):
            want = brain  # a model picked for another Ollama: use the one she came with
        want = want or brain
        if want:
            match = [m for m in self.models if m == want or m.split(":")[0] == want]
            if not match:
                self.error = f"model '{want}' isn't downloaded (ollama pull {want})"
                return False
            self.model = match[0]
            return True
        for p in PREFERRED_MODELS:
            for m in self.models:
                if m.split(":")[0] == p:
                    self.model = m
                    return True
        self.model = self.models[0]
        return True

    def warm(self):
        if self.model:
            try:
                self._req("/api/generate", {"model": self.model, "keep_alive": "30m"}, timeout=180)
            except Exception:
                pass

    def gpu(self):
        try:
            for m in self._req("/api/ps", timeout=3).get("models", []):
                if m.get("name") == self.model and m.get("size"):
                    return round(100 * m.get("size_vram", 0) / m["size"])
        except Exception:
            pass
        return None

    def status(self):
        return {"on": bool(self.model), "model": self.model or "", "error": self.error,
                "local": is_local(self.url), "models": self.models[:30], "own": self.own}

    def chat(self, system, messages, fmt=None, max_tokens=160, temperature=0.8):
        if not self.model:
            raise RuntimeError(self.error or "no model")
        body = {
            "model": self.model, "stream": False, "keep_alive": "30m",
            "messages": [{"role": "system", "content": system}] + messages,
            "options": {"num_ctx": 8192, "num_predict": max_tokens, "temperature": temperature,
                        "top_p": 0.9, "repeat_penalty": 1.12, "repeat_last_n": 256},
        }
        if fmt == "json":
            body["format"] = "json"
        if self.think_ok:
            body["think"] = False
        try:
            r = self._req("/api/chat", body, timeout=180)
        except urllib.error.HTTPError as e:
            if e.code == 400 and "think" in body:
                self.think_ok = False
                body.pop("think")
                r = self._req("/api/chat", body, timeout=180)
            else:
                raise
        return (r.get("message") or {}).get("content", "")


# ---------------------------------------------------------------- web server

class App:
    token = secrets.token_hex(24)
    hosts = set()
    origins = set()
    cfg = {}
    mind = None
    last_beat = 0.0
    browser = None
    server = None
    save_lock = threading.Lock()

def _clean_messages(msgs):
    out = []
    for m in msgs[-40:] if isinstance(msgs, list) else []:
        if isinstance(m, dict) and m.get("role") in ("user", "assistant") and isinstance(m.get("content"), str):
            out.append({"role": m["role"], "content": m["content"][:2000]})
    return out

MIME = {".html": "text/html; charset=utf-8", ".js": "text/javascript; charset=utf-8",
        ".css": "text/css; charset=utf-8", ".svg": "image/svg+xml", ".png": "image/png",
        ".json": "application/json", ".ico": "image/x-icon"}

class Handler(BaseHTTPRequestHandler):
    server_version = "HavenOS"
    sys_version = ""

    def log_message(self, *a):
        pass

    def _send(self, code, body, ctype="application/json"):
        if isinstance(body, (dict, list)):
            body = json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        self.send_header("Content-Security-Policy",
                         "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; "
                         "img-src 'self' data:; connect-src 'self'; frame-ancestors 'none'")
        try:
            self.end_headers()
            self.wfile.write(body)
        except (BrokenPipeError, ConnectionResetError):
            pass  # the window closed while she was answering

    def _host_ok(self):
        return self.headers.get("Host", "") in App.hosts

    def _api_ok(self):
        tok = self.headers.get("X-Ivy-Token", "")
        if not secrets.compare_digest(tok, App.token):
            return False
        origin = self.headers.get("Origin")
        return origin is None or origin in App.origins

    def do_GET(self):
        if not self._host_ok():
            return self._send(403, b"forbidden", "text/plain")
        path = urllib.parse.urlparse(self.path).path
        if path.startswith("/api/"):
            if not self._api_ok():
                return self._send(403, {"error": "forbidden"})
            return self.api_get(path)
        if path == "/":
            path = "/index.html"
        target = (GAME / path.lstrip("/")).resolve()
        if GAME.resolve() not in target.parents or not target.is_file():
            return self._send(404, b"not found", "text/plain")
        self._send(200, target.read_bytes(), MIME.get(target.suffix, "application/octet-stream"))

    def do_POST(self):
        if not self._host_ok():
            return self._send(403, b"forbidden", "text/plain")
        path = urllib.parse.urlparse(self.path).path
        if not path.startswith("/api/") or not self._api_ok():
            return self._send(403, {"error": "forbidden"})
        n = int(self.headers.get("Content-Length") or 0)
        if n > MAX_BODY:
            return self._send(413, {"error": "too big"})
        try:
            body = json.loads(self.rfile.read(n) or b"{}")
        except ValueError:
            return self._send(400, {"error": "bad json"})
        App.last_beat = time.time()
        self.api_post(path, body if isinstance(body, dict) else {})

    # --------------------------------------------------- API
    def api_get(self, path):
        App.last_beat = time.time()
        if path == "/api/boot":
            out = {"version": VERSION, "config": {k: App.cfg.get(k) for k in ("ai", "sound", "model")},
                   "ai": App.mind.status(), "security": security_info()}
            try:
                out["state"] = load_state()
            except SaveBroken as e:
                out["state"] = None
                out["broken"] = str(e)
            if out["state"] is None and "broken" not in out:
                out["legacy"] = legacy_summary()
            return self._send(200, out)
        if path == "/api/ai":
            App.mind.probe()
            st = App.mind.status()
            st["gpu"] = App.mind.gpu() if st["on"] else None
            return self._send(200, st)
        self._send(404, {"error": "no such thing"})

    def api_post(self, path, body):
        if path == "/api/heartbeat":
            return self._send(200, {"ok": True})
        if path == "/api/save":
            state = body.get("state")
            if not isinstance(state, dict):
                return self._send(400, {"error": "no state"})
            if SAVE.exists():
                try:
                    load_state()
                except SaveBroken:
                    return self._send(409, {"error": "the save on disk is damaged; not overwriting it"})
            with App.save_lock:
                save_state(state)
            return self._send(200, {"ok": True})
        if path == "/api/chat":
            system = body.get("system")
            if not isinstance(system, str):
                return self._send(400, {"error": "no system"})
            fmt = "json" if body.get("json") else None
            max_tokens = max(16, min(int(body.get("max") or 160), 400))
            temp = float(body.get("temperature") or 0.8)
            try:
                with App.mind.lock:
                    text = App.mind.chat(system[:12000], _clean_messages(body.get("messages")), fmt,
                                         max_tokens, max(0.0, min(temp, 1.5)))
                return self._send(200, {"text": text})
            except Exception as e:
                return self._send(200, {"error": str(e)[:200] or "the model didn't answer"})
        if path == "/api/config":
            patch = body.get("patch") or {}
            for k in ("ai", "sound"):
                if isinstance(patch.get(k), bool):
                    App.cfg[k] = patch[k]
            if isinstance(patch.get("model"), str) and len(patch["model"]) < 120:
                App.cfg["model"] = patch["model"].strip()
            save_config(App.cfg)
            App.mind = Mind(App.cfg)
            App.mind.probe()
            threading.Thread(target=App.mind.warm, daemon=True).start()
            return self._send(200, {"ai": App.mind.status()})
        if path == "/api/reset":
            if (body.get("confirm") or "").strip().lower() != "goodbye ivy":
                return self._send(400, {"error": "not confirmed"})
            hard_reset()
            return self._send(200, {"ok": True})
        if path == "/api/quit":
            self._send(200, {"ok": True})
            threading.Thread(target=shutdown, daemon=True).start()
            return
        self._send(404, {"error": "no such thing"})


def security_info():
    return {
        "encrypted": "AES-256-GCM",
        "key": key_place(),
        "save": str(SAVE),
        "listening": "127.0.0.1 only, with a secret token for this run",
        "ai_local": is_local(App.cfg.get("ollama_url", "")) if App.cfg else True,
    }

def hard_reset():
    for p in (SAVE, OLD_SAVE, REMNANT, KEY_FILE):
        try:
            if p.exists():
                size = p.stat().st_size
                with open(p, "r+b") as f:
                    f.write(b"\0" * size)
                    f.flush()
                    os.fsync(f.fileno())
                p.unlink()
        except OSError:
            pass
    if use_keyring():
        keyring_clear()
    shutil.rmtree(WINDOW_PROFILE, ignore_errors=True)


# ---------------------------------------------------------------- the window

CHROMES = ["chromium", "google-chrome-stable", "google-chrome", "brave", "brave-browser",
           "vivaldi-stable", "microsoft-edge-stable", "thorium-browser"]

def open_window(url, fullscreen):
    for exe in CHROMES:
        path = shutil.which(exe)
        if path:
            secure_dir(WINDOW_PROFILE)
            args = [path, f"--app={url}", f"--user-data-dir={WINDOW_PROFILE}", "--no-first-run",
                    "--password-store=basic",  # don't ask KDE Wallet or GNOME Keyring for anything
                    "--no-default-browser-check", "--disable-features=Translate,MediaRouter",
                    "--autoplay-policy=no-user-gesture-required", "--window-size=1440,900",
                    "--class=Ivy"]
            if fullscreen:
                args.append("--start-fullscreen")
            return subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    ff = shutil.which("firefox") or shutil.which("librewolf")
    if ff:
        prof = WINDOW_PROFILE / "firefox"
        secure_dir(prof)
        (prof / "user.js").write_text(
            'user_pref("browser.shell.checkDefaultBrowser", false);\n'
            'user_pref("datareporting.policy.dataSubmissionEnabled", false);\n'
            'user_pref("toolkit.telemetry.reportingpolicy.firstRun", false);\n'
            'user_pref("media.autoplay.default", 0);\n'
            'user_pref("browser.startup.homepage_override.mstone", "ignore");\n')
        args = [ff, "--no-remote", "--profile", str(prof)]
        if fullscreen:
            args.append("--kiosk")
        return subprocess.Popen(args + [url], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    import webbrowser
    webbrowser.open(url)
    return None

def shutdown():
    time.sleep(0.3)
    if App.browser and App.browser.poll() is None:
        try:
            App.browser.terminate()
        except OSError:
            pass
    if App.server:
        App.server.shutdown()

def watchdog():
    while True:
        time.sleep(2)
        if App.browser is not None and App.browser.poll() is not None:
            break
        if App.last_beat and time.time() - App.last_beat > 180:
            break
    if App.server:
        App.server.shutdown()


# ---------------------------------------------------------------- commands

def need_crypto():
    if AESGCM is None:
        print("Ivy keeps her memory encrypted and needs python-cryptography:\n"
              "  sudo pacman -S python-cryptography")
        sys.exit(1)

def cmd_play(args):
    if not (GAME / "index.html").exists():
        print(f"The game files are missing (looked in {GAME}).")
        sys.exit(1)
    App.cfg = load_config()
    if args.model:
        App.cfg["model"] = args.model
    if OWN.installed():
        print("Waking Ivy's mind...")
        OWN.start()
    App.mind = Mind(App.cfg)
    App.mind.probe()
    threading.Thread(target=App.mind.warm, daemon=True).start()
    try:
        srv = ThreadingHTTPServer(("127.0.0.1", args.port), Handler)
    except OSError:
        srv = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    srv.daemon_threads = True
    App.server = srv
    port = srv.server_address[1]
    App.hosts = {f"127.0.0.1:{port}", f"localhost:{port}"}
    App.origins = {f"http://127.0.0.1:{port}", f"http://localhost:{port}"}
    url = f"http://127.0.0.1:{port}/?t={App.token}"
    st = App.mind.status()
    print("Haven OS is starting." + (f" Ivy's mind: {st['model']} (local)." if st["on"]
                                      else f" Ivy's mind: simple ({st['error']})."))
    if args.no_browser:
        print("Open this in a browser:\n  " + url)
    else:
        App.browser = open_window(url, args.fullscreen)
        if App.browser is None:
            print("Opened in your browser. Close the tab, then press Ctrl+C here.")
    threading.Thread(target=watchdog, daemon=True).start()
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        if App.browser and App.browser.poll() is None:
            App.browser.terminate()
        srv.server_close()
        OWN.stop()

def cmd_reset(args):
    print("This erases Ivy completely: her memory of you, every death, everything.\n"
          "Nothing of her is left afterwards.")
    try:
        ans = input('Type "goodbye ivy" to do it: ')
    except EOFError:
        ans = ""
    if ans.strip().lower() != "goodbye ivy":
        print("Nothing was erased.")
        return
    hard_reset()
    print("Done. She's gone.")

def cmd_memory(args):
    need_crypto()
    try:
        s = load_state()
    except SaveBroken as e:
        print(f"The save can't be read ({e}).")
        return
    if not s:
        print("There's no Ivy save yet.")
        return
    mem = s.get("memory") or {}
    if args.forget:
        needle = args.forget.lower()
        n = 0
        for k in ("facts", "said"):
            before = len(mem.get(k) or [])
            mem[k] = [x for x in mem.get(k) or [] if needle not in str(x.get("text", "")).lower()]
            n += before - len(mem[k])
        before = len(s.get("chat") or [])
        s["chat"] = [m for m in s.get("chat") or [] if needle not in str(m.get("content", "")).lower()]
        n += before - len(s["chat"])
        s["memory"] = mem
        save_state(s)
        print(f"Removed {n} thing(s) mentioning \"{args.forget}\".")
        return
    if args.wipe_chat:
        s["chat"] = []
        mem["said"] = []
        s["memory"] = mem
        save_state(s)
        print("Your conversations are gone from her memory. The facts list stays.")
        return
    print(f"What Ivy remembers about {((s.get('player') or {}).get('name')) or 'you'}:")
    for f in mem.get("facts") or []:
        print("  -", f.get("text"))
    if not mem.get("facts"):
        print("  (nothing yet)")
    said = mem.get("said") or []
    print(f"\nThe last things you typed to her ({len(said)} kept):")
    for x in said[-15:]:
        print("  >", x.get("text"))
    print(f"\nConversation lines the AI sees: {len(s.get('chat') or [])} (up to the last 12)")
    print('\nForget something: ivy memory --forget "word"   Clear conversations: ivy memory --wipe-chat')

def cmd_security(args):
    App.cfg = load_config()
    info = security_info()
    print("Ivy's security:")
    print(f"  Save file:   {info['save']} ({'exists' if SAVE.exists() else 'not made yet'})")
    print(f"  Encryption:  {info['encrypted']}, tampering is detected and the save isn't overwritten")
    print(f"  Key:         {info['key']}")
    print(f"  Game server: {info['listening']}")
    print(f"  AI:          {App.cfg.get('ollama_url')} "
          f"({'this computer' if info['ai_local'] else 'NOT this computer: not used'})")
    print("  Reads:       nothing of yours. No processes, files, microphone or camera.")

def cmd_ai(args):
    cfg = load_config()
    if args.model:
        cfg["model"] = args.model
        save_config(cfg)
    if OWN.installed():
        OWN.start()
    m = Mind(cfg)
    if m.probe():
        print(f"Ivy's mind: {m.model} through {'her own Ollama' if m.own else 'Ollama'} on this computer.")
        print("Other models you have: " + ", ".join(x for x in m.models if x != m.model) if len(m.models) > 1 else "")
    else:
        print(f"Ivy's mind isn't connected: {m.error}.")
        if OWN.installed():
            print("Run ./install.sh again from the game's folder to download her mind.")
        else:
            print("Set up: run ./install.sh from the game's folder (it downloads her own Ollama and model).")
    OWN.stop()

def main():
    ap = argparse.ArgumentParser(prog="ivy", description="Ivy: a psychological horror game in a fake OS.")
    ap.add_argument("command", nargs="?", default="play")
    ap.add_argument("--no-browser", action="store_true", help="just print the address")
    ap.add_argument("--fullscreen", action="store_true", help="start fullscreen")
    ap.add_argument("--here", action="store_true", help="stay in this terminal (the ivy command runs the game in the background)")
    ap.add_argument("--port", type=int, default=0)
    ap.add_argument("--model", default="", help="which Ollama model she thinks with")
    ap.add_argument("--forget", default="", help="(memory) remove anything mentioning this")
    ap.add_argument("--wipe-chat", action="store_true", help="(memory) clear conversations")
    args, _ = ap.parse_known_args()
    cmds = {"play": cmd_play, "reset": cmd_reset, "memory": cmd_memory,
            "security": cmd_security, "ai": cmd_ai}
    if args.command in ("version", "--version"):
        print(f"Ivy {VERSION}")
        return
    if args.command not in cmds:
        # Old shell hooks from the terminal version may call commands that no longer exist.
        return
    if args.command in ("play", "memory", "reset"):
        need_crypto()
    cmds[args.command](args)

if __name__ == "__main__":
    main()
