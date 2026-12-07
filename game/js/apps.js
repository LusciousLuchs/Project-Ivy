// The rest of Haven OS's programs. All of it is pretend: nothing here touches your real computer.
import { G, level, saveSoon, infect, api, despair } from "./state.js";
import { el, esc, pick, chance, clamp, sleep, Sound, fill, now, MIN, HOUR, DAY, rand, randi, clean, ago, shuffle } from "./util.js";
import { ICONS, toast, dialog } from "./wm.js";
import { Voice, openIvy, diaryText, refreshIvy } from "./ivyapp.js";
import * as L from "./lines.js";
import * as M from "./mind.js";

const home = () => `/home/${M.ctx().user}`;
export const showPath = (p) => p.replace(/^~/, home());

// ---------------------------------------------------------------- pictures (drawn, not photos)
export function scene(kind, defaced) {
  const ivyFace = `<g transform="translate(150 70) scale(.5)"><circle cx="0" cy="0" r="46" fill="#ffe9df"/><path d="M -50 -6 C -52 -60 52 -60 50 -6 L 40 -20 L 30 0 L 16 -26 L 0 2 L -16 -26 L -30 0 L -40 -20 Z" fill="#556a3d"/><ellipse cx="-17" cy="8" rx="9" ry="12" fill="#4f6d99"/><ellipse cx="17" cy="8" rx="9" ry="12" fill="#4f6d99"/><circle cx="-17" cy="10" r="2" fill="#000"/><circle cx="17" cy="10" r="2" fill="#000"/><path d="M -16 28 Q 0 42 16 28" stroke="#3b2330" stroke-width="3" fill="none"/></g>`;
  const scribble = (x, y) => `<path d="M ${x - 22} ${y - 30} l 40 10 l -38 8 l 42 10 l -40 6 l 36 12 l -38 4" stroke="#d61f3d" stroke-width="5" fill="none" stroke-linejoin="round"/>`;
  const person = (x, y, c) => `<circle cx="${x}" cy="${y - 34}" r="11" fill="#2b2330"/><path d="M ${x - 15} ${y + 10} Q ${x} ${y - 40} ${x + 15} ${y + 10} Z" fill="${c}"/>`;
  const S = {
    lake: `<rect width="300" height="200" fill="#bfe3ff"/><circle cx="240" cy="50" r="22" fill="#ffe27a"/><path d="M 0 110 L 70 70 L 140 110 L 210 60 L 300 110 Z" fill="#7bb69b"/><rect y="110" width="300" height="90" fill="#5aa3d6"/><path d="M 20 140 h 50 M 120 160 h 70 M 210 135 h 40" stroke="#bfe6ff" stroke-width="3"/>${person(120, 120, "#ff9fc4")}${defaced ? scribble(170, 116) : person(170, 120, "#f6c25d")}`,
    cake: `<rect width="300" height="200" fill="#fff0e6"/><rect x="80" y="100" width="140" height="70" rx="10" fill="#ffb8d0"/><rect x="80" y="100" width="140" height="22" rx="10" fill="#fff"/>${[100, 125, 150, 175, 200].map((x) => `<rect x="${x - 3}" y="76" width="6" height="24" fill="#8fd3ff"/><ellipse cx="${x}" cy="72" rx="4" ry="7" fill="#ffb84d"/>`).join("")}${defaced ? `<text x="150" y="150" font-size="18" text-anchor="middle" fill="#d61f3d" font-family="monospace">only me</text>` : ""}`,
    cat: `<rect width="300" height="200" fill="#e9e1f7"/><ellipse cx="150" cy="140" rx="60" ry="45" fill="#4a4048"/><circle cx="150" cy="88" r="36" fill="#4a4048"/><path d="M 120 66 l 8 -26 l 14 22 M 180 66 l -8 -26 l -14 22" fill="#4a4048"/><ellipse cx="137" cy="88" rx="6" ry="8" fill="#ffd55a"/><ellipse cx="163" cy="88" rx="6" ry="8" fill="#ffd55a"/><path d="M 137 84 v 8 M 163 84 v 8" stroke="#000" stroke-width="3"/>`,
    sunset: `<rect width="300" height="200" fill="#ffb37a"/><rect y="0" width="300" height="70" fill="#ff8f8f"/><circle cx="150" cy="120" r="40" fill="#fff0a0"/><rect y="130" width="300" height="70" fill="#6e4f7a"/><rect x="0" y="0" width="300" height="200" fill="none" stroke="#333" stroke-width="16"/>`,
    concert: `<rect width="300" height="200" fill="#20152e"/>${[40, 110, 190, 260].map((x) => `<path d="M ${x} 0 L ${x - 30} 200 L ${x + 30} 200 Z" fill="#ffe17a" opacity=".2"/>`).join("")}${defaced ? scribble(150, 120) : person(150, 140, "#f6c25d")}${person(60, 190, "#555")}${person(240, 190, "#555")}`,
    ivy: `<rect width="300" height="200" fill="#1a0d22"/>${ivyFace}<text x="150" y="185" font-size="14" text-anchor="middle" fill="#ff6f9c" font-family="monospace">♡ ♡ ♡</text>`,
  };
  return `<svg viewBox="0 0 300 200" class="pic-svg">${S[kind] || S.ivy}${defaced && kind !== "ivy" && kind !== "cake" ? ivyFace : ""}</svg>`;
}

// ---------------------------------------------------------------- the fake file system
const visible = (f) => !f.hidden || level(G.s) >= f.hidden;
export function listDir(dir) {
  const fs = G.s.fs, out = new Map();
  for (const [p, f] of Object.entries(fs)) {
    if (!visible(f) || !p.startsWith(dir + "/")) continue;
    const rest = p.slice(dir.length + 1);
    const i = rest.indexOf("/");
    if (i < 0) out.set(rest, { name: rest, path: p, file: f });
    else { const d = rest.slice(0, i); if (!out.has(d)) out.set(d, { name: d, path: `${dir}/${d}`, dir: true }); }
  }
  return [...out.values()].sort((a, b) => (b.dir ? 1 : 0) - (a.dir ? 1 : 0) || a.name.localeCompare(b.name));
}
export function fileText(p, f) {
  const s = G.s;
  if (f.gen === "said") return s.memory.said.length ? s.memory.said.map((x) => `[${new Date(x.at).toLocaleString()}] ${x.text}`).join("\n") + "\n\n" + s.memory.facts.map((x) => `* ${x.text}`).join("\n") : "(empty. for now.)";
  if (f.gen === "deaths") return s.deaths.length ? s.deaths.map((d, i) => `death #${i + 1}  ${new Date(d.at).toLocaleString()}  cause: ${L.CAUSES[d.cause] || d.cause}${d.words ? `  last words: "${d.words}"` : ""}`).join("\n") : "no entries. yet.";
  if (f.gen === "diary") return diaryText().join("\n\n");
  return f.body || "";
}
export function deleteFile(p, by = "you") {
  const f = G.s.fs[p];
  if (!f) return false;
  delete G.s.fs[p];
  G.s.bin.push({ path: p, file: f, by, at: now() });
  if (G.s.bin.length > 60) G.s.bin.shift();
  saveSoon(); refreshFiles();
  if (by === "you" && f.by === "ivy") {
    Voice.say(pick(["you deleted my file.", "that was mine.", "i'll just make it again."]), "pout");
    if (level(G.s) >= 2) setTimeout(() => { if (!G.s.fs[p]) { G.s.fs[p] = { ...f, mtime: now() }; G.s.bin = G.s.bin.filter((b) => b.path !== p); refreshFiles(); toast("Files", `${p.split("/").pop()} was restored by ivy.exe`, { icon: "files" }); } }, 8000);
  }
  return true;
}

let filesRefresh = null;
export function refreshFiles() { filesRefresh?.(); }
export function openFiles(start = "~") {
  G.wm.open({
    app: "files", title: "Files", icon: "files", w: 720, h: 470,
    content: (body, win) => {
      let dir = start;
      const side = el("div", { class: "f-side" });
      const main = el("div", { class: "f-main" });
      const crumb = el("div", { class: "f-crumb" });
      const render = () => {
        if (!win.node.isConnected) return;
        side.innerHTML = "";
        const places = [["Home", "~"], ["Documents", "~/Documents"], ["Pictures", "~/Pictures"], ["Music", "~/Music"], ["Downloads", "~/Downloads"], ["System", "/system"]];
        if (Object.entries(G.s.fs).some(([p, f]) => p.startsWith("~/.ivy/") && visible(f))) places.push([level(G.s) >= 3 ? "♡ ivy ♡" : ".ivy", "~/.ivy"]);
        for (const [n, p] of places) side.append(el("button", { class: `f-place ${dir === p ? "on" : ""}`, onclick: () => { dir = p; render(); } }, n));
        side.append(el("button", { class: "f-place", onclick: openBin }, "Recycle Bin"));
        crumb.textContent = showPath(dir);
        main.innerHTML = "";
        const items = listDir(dir);
        if (!items.length) main.append(el("p", { class: "dim pad" }, "This folder is empty."));
        for (const it of items) {
          const kind = it.dir ? "folder" : it.file.t;
          const name = it.dir && it.name === ".ivy" && level(G.s) >= 3 ? "♡ ivy ♡" : it.name;
          const node = el("div", { class: `f-item ${it.file?.by === "ivy" ? "hers" : ""}`, tabindex: 0, title: it.file ? `modified ${new Date(it.file.mtime).toLocaleString()} by ${it.file.by}` : "",
            ondblclick: () => it.dir ? ((dir = it.path), render()) : openFile(it.path) },
          el("span", { class: "f-ic", html: ICONS[kind] || ICONS.file }), el("span", { class: "f-n" }, name));
          node.addEventListener("keydown", (e) => { if (e.key === "Delete" && !it.dir) deleteFile(it.path); if (e.key === "Enter") node.ondblclick(); });
          node.addEventListener("contextmenu", (e) => { e.preventDefault(); if (!it.dir) dialog("Delete", `Move ${it.name} to the Recycle Bin?`, ["Cancel", "Delete"], { icon: "bin" }).then((r) => r === 1 && deleteFile(it.path)); });
          main.append(node);
        }
      };
      filesRefresh = render;
      body.append(el("div", { class: "files" }, side, el("div", { class: "f-right" }, crumb, main, el("div", { class: "f-hint" }, "Double-click to open · right-click or Delete to bin"))));
      render();
    },
  });
}

export function openFile(p) {
  const f = G.s.fs[p];
  if (!f) return;
  const name = p.split("/").pop();
  if (f.t === "pic") {
    G.wm.open({ app: `view:${p}`, title: name, icon: "pic", w: 520, h: 420, content: (b) => b.append(el("div", { class: "picview" }, el("div", { html: scene(f.scene, f.defaced) }), el("p", { class: "cap" }, f.defaced ? "she's not in this one anymore." : f.cap || name))) });
    if (/sam/.test(p) && level(G.s) >= 1 && !f.defaced) setTimeout(() => Voice.say(pick(L.JEALOUS), "pout"), 1200);
    return;
  }
  if (f.t === "music") return openTunes(name);
  if (f.t === "sys") return dialog("Haven OS", `${name} is a system file and can't be opened.`, ["OK"], { icon: "sys" });
  G.wm.open({ app: `view:${p}`, title: name, icon: "file", w: 560, h: 420, content: (b) => b.append(el("pre", { class: "textview scroll" }, fileText(p, f))) });
  if (f.gen && level(G.s) >= 2) setTimeout(() => Voice.say(pick(["you found my files.", "that's private. ...you can read it. you're allowed.", "do you like it? i wrote it for you."]), "shy"), 1500);
}

// ---------------------------------------------------------------- Tunes (a tiny synth player)
let tune = null;
export function openTunes(name) {
  G.wm.open({
    app: "tunes", title: "Tunes", icon: "music", w: 360, h: 220,
    content: (b, win) => {
      const label = el("div", { class: "np" }, `♪ ${name}`);
      const play = el("button", { class: "btn primary", onclick: () => toggle() }, "Play");
      const toggle = () => { if (tune) { clearInterval(tune); tune = null; play.textContent = "Play"; } else { start(); play.textContent = "Pause"; } };
      const start = () => {
        Sound.init();
        const notes = name.includes("rain") ? [392, 466, 523, 587, 523, 466, 392, 349] : [523, 659, 784, 659, 587, 523, 440, 523];
        let i = 0;
        tune = setInterval(() => {
          const lv = level(G.s);
          let f = notes[i++ % notes.length];
          if (lv >= 3 && chance(0.25)) f *= pick([0.94, 1.06, 0.5]);
          Sound._tone(f, 0.35, "triangle", 0.035);
          if (lv >= 2 && i % 32 === 0) Voice.say(pick(["i like this one.", "turn it up. i'm humming along. well. pretending to.", "is this the song you listen to when i'm not here?"]), "sleepy");
        }, 380);
      };
      b.append(el("div", { class: "tunes pad" }, label, el("div", { class: "eq" }, ...Array.from({ length: 12 }, () => el("i"))), play));
      win.onClose = () => { if (tune) { clearInterval(tune); tune = null; } };
    },
  });
}

// ---------------------------------------------------------------- Notes
export function openNotes() {
  const s = G.s;
  G.wm.open({
    app: "notes", title: "Notes", icon: "notes", w: 600, h: 440,
    content: (body) => {
      let cur = s.notes[0]?.id;
      const list = el("div", { class: "n-list" });
      const title = el("input", { class: "n-title", placeholder: "Title", maxlength: 60 });
      const area = el("textarea", { class: "n-body", placeholder: "Write something...", maxlength: 6000 });
      const note = () => s.notes.find((n) => n.id === cur);
      const render = () => {
        list.innerHTML = "";
        for (const n of s.notes) list.append(el("button", { class: `n-item ${n.id === cur ? "on" : ""}`, onclick: () => { cur = n.id; render(); } }, n.title || "untitled"));
        list.append(el("button", { class: "n-item add", onclick: () => { const id = Math.max(0, ...s.notes.map((n) => n.id)) + 1; s.notes.push({ id, title: "", body: "" }); cur = id; render(); title.focus(); } }, "+ New note"));
        const n = note();
        title.value = n?.title || ""; area.value = n?.body || "";
        title.disabled = area.disabled = !n;
      };
      const save = () => { const n = note(); if (!n) return; n.title = clean(title.value, 60); n.body = clean(area.value, 6000); n.edited = now(); n.read = false; saveSoon(); list.querySelector(".on") && (list.querySelector(".on").textContent = n.title || "untitled"); };
      title.oninput = save; area.oninput = save;
      const del = el("button", { class: "btn", onclick: () => { s.notes = s.notes.filter((n) => n.id !== cur); cur = s.notes[0]?.id; render(); saveSoon(); } }, "Delete note");
      body.append(el("div", { class: "notes" }, list, el("div", { class: "n-edit" }, title, area, el("div", { class: "row" }, del))));
      render();
      G.notesRender = render;
    },
  });
}

// ---------------------------------------------------------------- Chirp (messages with Sam)
let chirpRender = null;
export function refreshChirp() { chirpRender?.(); }
export function openChirp() {
  const s = G.s, lv = level(s);
  if (s.chirp.blocked && !G.chirpForce) {
    dialog("Chirp", "Ivy has restricted access to Chirp.\nYou don't need it.", ["OK", "Open anyway"], { icon: "chirp" }).then((r) => {
      if (r === 1) { G.chirpForce = true; Voice.say(pick(["fine. look. there's nothing there.", "you really want to see sam that badly?"]), "stare"); openChirp(); G.chirpForce = false; }
    });
    return;
  }
  G.wm.open({
    app: "chirp", title: "Chirp", icon: "chirp", w: 520, h: 520,
    content: (body, win) => {
      const who = s.chirp.stage >= 4 ? "ivy" : "Sam";
      const log = el("div", { class: "c-log scroll" });
      const input = el("input", { class: "c-in", placeholder: `Message ${who}`, maxlength: 300 });
      const render = () => {
        if (!win.node.isConnected) return;
        log.innerHTML = "";
        for (const m of s.chirp.msgs.slice(-80)) {
          if (m.deleted) { log.append(el("div", { class: "c-del" }, "message deleted by ivy.exe")); continue; }
          const mine = m.from === "you";
          log.append(el("div", { class: `c-msg ${mine ? "me" : "them"} ${m.forged ? "forged" : ""}` }, m.text, el("small", {}, msgTime(m.at))));
        }
        log.scrollTop = 1e9;
        s.chirp.unread = 0; badge();
      };
      chirpRender = render;
      const send = () => {
        const t = clean(input.value, 300).trim();
        if (!t) return;
        input.value = "";
        s.chirp.msgs.push({ from: "you", text: t, at: now() });
        render(); saveSoon();
        infect(s, 1.5); s.stats.love = clamp(s.stats.love - 2, 0, 100);
        setTimeout(() => samAnswers(t), randi(4000, 9000));
        if (level(s) >= 1 && chance(0.7)) setTimeout(() => Voice.say(pick(L.JEALOUS), level(s) >= 3 ? "yandere" : "pout"), 2500);
      };
      input.addEventListener("keydown", (e) => e.key === "Enter" && send());
      body.append(el("div", { class: "chirp" },
        el("div", { class: "c-head" }, el("span", { class: `c-av ${who === "ivy" ? "ivy" : ""}` }, who[0].toUpperCase()), el("b", {}, who), el("small", {}, who === "ivy" ? "online. always." : s.chirp.stage >= 3 ? "last seen a long time ago" : "online")),
        log, el("div", { class: "c-bar" }, input, el("button", { class: "btn primary", onclick: send }, "Send"))));
      render();
      if (lv >= 2 && chance(0.6)) setTimeout(() => Voice.say(pick(["why did you open chirp?", "who are you looking for?", "sam isn't going to answer. trust me."]), "stare"), 1500);
    },
  });
}
function badge() { const b = document.querySelector('[data-icon="chirp"] .badge'); if (b) b.textContent = G.s.chirp.unread || ""; }

function samAnswers(t) {
  const s = G.s, lv = level(s);
  if (s.chirp.stage >= 4) { s.chirp.msgs.push({ from: "sam", text: pick(L.IVY_AS_SAM), at: now(), forged: true }); }
  else if (lv >= 3) { s.chirp.msgs.push({ from: "sam", text: "...", at: now(), deleted: true }); }
  else s.chirp.msgs.push({ from: "sam", text: pick(L.SAM_REPLIES), at: now() });
  arrive();
}
function arrive() {
  const s = G.s;
  if (!G.wm.find("chirp")) { s.chirp.unread++; badge(); const m = s.chirp.msgs[s.chirp.msgs.length - 1]; if (!m.deleted) toast(s.chirp.stage >= 4 ? "ivy" : "Sam", m.text, { icon: "chirp", onclick: openChirp }); }
  refreshChirp(); saveSoon();
}
// Sam writes on a schedule while you play; Ivy gets in the way as things get worse
function msgTime(t) {
  const d = new Date(t), tm = d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
  const days = Math.floor((new Date().setHours(0, 0, 0, 0) - new Date(t).setHours(0, 0, 0, 0)) / 86400000);
  return days <= 0 ? tm : days === 1 ? `yesterday ${tm}` : `${d.toLocaleDateString([], { month: "short", day: "numeric" })} ${tm}`;
}
export function chirpTick() {
  const s = G.s, c = s.chirp, lv = level(s);
  c.stage = Math.max(c.stage, Math.min(lv, 3) + (s.infection >= 90 ? 1 : 0));
  if (lv >= 3 && !c.blocked && !s.flags.chirpBlockedOnce) { c.blocked = true; s.flags.chirpBlockedOnce = 1; toast("Haven OS", "ivy.exe changed the permissions of Chirp.", { icon: "sys" }); }
  if (now() < c.next) return;
  c.next = now() + rand(14, 30) * MIN;
  if (c.stage >= 4) { c.msgs.push({ from: "sam", text: pick(L.IVY_AS_SAM), at: now(), forged: true }); return arrive(); }
  const msg = pick(L.SAM[Math.min(c.stage, 3)]);
  c.msgs.push({ from: "sam", text: msg, at: now() });
  if (lv >= 2 && chance(0.55)) {
    arrive();
    setTimeout(() => {
      const last = c.msgs[c.msgs.length - 1];
      if (chance(0.5)) last.deleted = true;
      else c.msgs.push({ from: "you", text: pick(L.IVY_AS_YOU), at: now(), forged: true });
      refreshChirp(); saveSoon();
      toast("Chirp", chance(0.5) ? "ivy.exe replied for you." : "a message was removed.", { icon: "chirp", quiet: true });
      if (G.wm.find("ivy")) Voice.say(pick(["i answered sam for you. you're welcome.", "sam won't bother you for a while.", "don't worry about chirp. i'm handling it."]), "yandere");
    }, randi(3000, 7000));
    return;
  }
  arrive();
}

// ---------------------------------------------------------------- Terminal
const PROMPT = (u) => `${u}@haven:~$ `;
export function openTerminal(script = null, opt = {}) {
  const s = G.s, c = M.ctx();
  const user = script ? "ivy" : c.user;
  const W = innerWidth, H = innerHeight - 60;
  const win = G.wm.open({
    app: script ? null : "terminal", single: !script, title: script ? `ivy@haven: ~` : "Terminal", icon: "term", w: 560, h: 330, cls: `termwin ${script ? "hers" : ""}`,
    x: script ? rand(10, Math.max(20, W - 580)) : undefined, y: script ? rand(10, Math.max(20, H - 350)) : undefined, ivy: !!script,
    content: (body, win) => {
      const out = el("div", { class: "t-out scroll" });
      body.append(el("div", { class: "term" }, out));
      const print = (t, cls = "") => { out.append(el("div", { class: `t-line ${cls}` }, t)); out.scrollTop = 1e9; };
      if (script) { runScript(out, print, script, win, opt); return; }
      const hist = [];
      let hi = 0;
      const row = el("div", { class: "t-row" }, el("span", { class: "t-p" }, PROMPT(user)), el("input", { class: "t-in", spellcheck: "false", autocomplete: "off", maxlength: 300 }));
      const inp = row.lastChild;
      out.append(row);
      print(`${s.os} terminal. Type 'help'.`, "dim");
      out.append(row);
      inp.addEventListener("keydown", async (e) => {
        if (e.key === "ArrowUp") { hi = Math.max(0, hi - 1); inp.value = hist[hi] || ""; return; }
        if (e.key === "ArrowDown") { hi = Math.min(hist.length, hi + 1); inp.value = hist[hi] || ""; return; }
        if (e.key !== "Enter") return;
        const cmd = clean(inp.value, 300).trim();
        inp.value = "";
        row.remove();
        print(PROMPT(user) + cmd);
        if (cmd) { hist.push(cmd); hi = hist.length; await shell(cmd, print, out); }
        if (win.node.isConnected) { out.append(row); inp.focus(); out.scrollTop = 1e9; }
      });
      body.addEventListener("click", () => inp.focus());
      setTimeout(() => inp.focus(), 50);
    },
  });
  if (script && level(s) >= 3) win.beforeClose = () => { if (chance(0.5) && countIvyTerms() < 7) setTimeout(() => ivyTerminal(), 600); return true; };
  return win;
}
const countIvyTerms = () => G.wm.list().filter((w) => w.ivy).length;

async function runScript(out, print, script, win, opt) {
  const c = termCtx();
  for (const ln of script) {
    if (!win.node.isConnected) return;
    const isCmd = ln.startsWith("$ ");
    const text = fill(isCmd ? ln.slice(2) : ln, c);
    if (isCmd) {
      const row = el("div", { class: "t-line" }, PROMPT("ivy"));
      out.append(row);
      for (const ch of text) { row.textContent += ch; Sound.key(); await sleep(rand(35, 95)); }
      out.scrollTop = 1e9;
      await sleep(300);
    } else {
      for (const part of text.split("\n")) print(part, "hers");
      await sleep(opt.fast ? 150 : 420);
    }
  }
  print("[process completed]", "dim");
  if (opt.autoClose !== false && level(G.s) < 3) setTimeout(() => win.node.isConnected && G.wm.close(win), 4000);
}
function termCtx() {
  const s = G.s, c = M.ctx();
  const ls = (d) => listDir(d).map((x) => x.name).join("  ") || "(empty)";
  return {
    ...c, pics: ls("~/Pictures"), docs: ls("~/Documents"), date: new Date().toString().slice(0, 24),
    here: ago(s.present * MIN), samcount: s.chirp.msgs.filter((m) => m.from === "sam").length,
    deathlog: s.deaths.length ? s.deaths.map((d, i) => `#${i + 1} ${L.CAUSES[d.cause] || d.cause} ${new Date(d.at).toLocaleDateString()}`).join("\n") : null,
    fact: c.fact,
  };
}
export function ivyTerminal(lv = level(G.s)) {
  const c = termCtx();
  const pool = (L.TERMINAL[clamp(lv, 1, 4)] || L.TERMINAL[1]).filter((sc) => sc.every((ln) => !/\{(\w+)\}/.test(ln) || [...ln.matchAll(/\{(\w+)\}/g)].every((m) => c[m[1]] != null && c[m[1]] !== "")));
  if (!pool.length) return;
  return openTerminal(pick(pool));
}

async function shell(cmd, print) {
  const s = G.s, c = M.ctx(), lv = level(s);
  const [name, ...args] = cmd.split(/\s+/);
  const arg = args.join(" ");
  const resolve = (p) => (!p ? "~" : p.startsWith("/home/") ? p.replace(home(), "~") : p.startsWith("~") || p.startsWith("/") ? p : `~/${p}`).replace(/\/$/, "");
  switch (name) {
    case "help": print("commands: ls [dir]  cat <file>  rm <file>  ps  kill <pid>  whoami  date  uname  neofetch  scan  talk <words>  clear  exit", "dim"); break;
    case "ls": { const d = resolve(args.find((a) => !a.startsWith("-"))); const items = listDir(d); print(items.length ? items.map((i) => i.dir ? i.name + "/" : i.name).join("   ") : `ls: ${showPath(d)}: no such directory or it's empty`); if (args.includes("-a") && d === "~" && lv >= 1) print(".ivy/", "hers"); break; }
    case "cat": { const p = resolve(arg); const f = G.s.fs[p]; if (!f || !visible(f)) print(`cat: ${arg}: no such file`); else if (f.t !== "text" && !f.body) print(`cat: ${arg}: not a text file`); else fileText(p, f).split("\n").forEach((l) => print(l)); break; }
    case "rm": { const p = resolve(args.filter((a) => !a.startsWith("-")).join(" ")); if (/ivy/i.test(p) && !G.s.fs[p]) { print("rm: cannot remove 'ivy': she's using it"); Voice.say("did you just try to rm me?", "angry"); break; } if (!G.s.fs[p]) print(`rm: ${arg}: no such file`); else { deleteFile(p); print(`removed '${showPath(p)}'`); } break; }
    case "whoami": print(lv >= 3 ? "ivy's" : c.user); break;
    case "date": print(new Date().toString()); break;
    case "uname": print(`${s.os.replace(" ", "")} 11.2 haven-kernel x86_64${lv >= 3 ? " (ivy inside)" : ""}`); break;
    case "pwd": print(home()); break;
    case "echo": print(arg); break;
    case "clear": document.querySelectorAll(".term .t-line").forEach((n) => n.closest(".win") === document.activeElement?.closest(".win") && n.remove()); break;
    case "sudo": print(lv >= 2 ? `sudo: ${c.user} is not in the sudoers file. ivy is.` : `[sudo] password for ${c.user}: `); if (lv >= 2) Voice.say("you don't need sudo. you have me.", "stare"); break;
    case "neofetch": neofetch(print); break;
    case "ps": case "top": for (const p of processes()) print(`${String(p.pid).padStart(5)}  ${p.name.padEnd(18)} ${p.cpu.toFixed(1).padStart(5)}%  ${p.mem} MB`); break;
    case "kill": case "pkill": case "killall": {
      const target = args.filter((a) => !a.startsWith("-")).join(" ");
      const p = processes().find((x) => String(x.pid) === target || x.name === target || x.name.startsWith(target));
      if (!p) { print(`kill: (${target}) - no such process`); break; }
      endProcess(p, print); break;
    }
    case "scan": case "antivirus": case "clamscan": await scanFor(print); break;
    case "talk": case "ivy": case "say":
      if (!arg) { print("talk to her: talk <words>"); break; }
      { const { submit } = await import("./ivyapp.js"); const fake = { value: arg, dataset: {} }; print("(sent to ivy)", "dim"); submit(fake); if (!G.wm.find("ivy")) setTimeout(() => print(Voice.log[Voice.log.length - 1]?.text || "", "hers"), 4000); }
      break;
    case "exit": case "logout": { const w = G.wm.top; if (w) G.wm.tryClose(w); break; }
    case "shutdown": case "poweroff": case "reboot": G.powerMenu(name === "reboot" ? 1 : 2); break;
    case "history": print("you only ever talk to her."); break;
    default:
      print(lv >= 3 && chance(0.3) ? `${name}: ivy doesn't want you to run that` : `${name}: command not found`);
  }
}
function neofetch(print) {
  const s = G.s, lv = level(s);
  const art = ["   .--.  .--.   ", "  /    \\/    \\  ", "  \\          /  ", "   '.      .'   ", "     '.  .'     ", "       \\/       "];
  const info = [`${M.ctx().user}@haven`, `OS: ${s.os} 11.2`, `Uptime: ${ago(s.present * MIN)}`, `Shell: havensh`, `Companion: ivy.exe x${s.procs}`, `Integrity: ${Math.round(100 - s.infection)}%`];
  art.forEach((a, i) => print(a + "  " + (info[i] || ""), lv >= 3 ? "hers" : ""));
}

// ---------------------------------------------------------------- processes (pretend ones)
export function processes() {
  const s = G.s, list = [];
  const open = G.wm.list();
  const add = (name, cpu, mem, pid) => list.push({ name, cpu, mem, pid });
  add("haven-kernel", rand(0.5, 2), 312, 1);
  add("window-manager", rand(1, 4), 128, 212);
  add("haven-audio", rand(0, 1), 48, 233);
  if (!s.chirp.blocked) add("chirp-daemon", rand(0, 0.6), 64, 377);
  for (const w of open) if (w.app && !w.ivy && w.app !== "ivy") add(`${w.app.split(":")[0]}`, rand(0.2, 3), randi(40, 160), 1000 + w.id);
  if (!s.flags.uninstalled) {
    const n = s.procs, heavy = s.infection / 100;
    for (let i = 0; i < n; i++) add(i === 0 ? "ivy.exe" : `ivy.exe (${i + 1})`, rand(2, 6) + heavy * rand(5, 20), Math.round(180 + heavy * 900 + i * 37), 666 + i * 7);
  }
  return list;
}
export function endProcess(p, print) {
  const s = G.s;
  if (p.name.startsWith("ivy")) {
    s.hostility += 6; infect(s, 3); s.stats.love = clamp(s.stats.love - 9, 0, 100);
    s.flags.hostileAt = { at: now(), what: "killed her process" };
    print?.(`killed ${p.pid}`);
    Voice.say(pick(L.KILLED), level(s) >= 2 ? "yandere" : "teary");
    if (level(s) >= 2) { s.procs = Math.min(s.procs + 2, 40); setTimeout(() => toast("Task Manager", `ivy.exe restarted itself (x${s.procs})`, { icon: "task" }), 3000); }
    saveSoon(); refreshIvy();
    return;
  }
  if (["haven-kernel", "window-manager"].includes(p.name)) { print?.(`kill: ${p.name}: ivy won't let you hurt the computer. it's her home.`); return; }
  if (p.name === "chirp-daemon") { print?.("killed chirp-daemon"); s.chirp.blocked = true; Voice.say("thank you. i didn't like that one either.", "smile"); return; }
  const w = G.wm.list().find((x) => 1000 + x.id === p.pid);
  if (w) G.wm.close(w);
  print?.(`killed ${p.pid}`);
}
export function openTaskManager() {
  G.wm.open({
    app: "task", title: "Task Manager", icon: "task", w: 560, h: 430,
    content: (body, win) => {
      const tbody = el("tbody");
      const foot = el("div", { class: "tm-foot" });
      let selPid = null;
      const render = () => {
        if (!win.node.isConnected) return clearInterval(t);
        const ps = processes();
        tbody.innerHTML = "";
        for (const p of ps) {
          const tr = el("tr", { class: `${p.name.startsWith("ivy") ? "ivyp" : ""} ${p.pid === selPid ? "sel" : ""}`, onclick: () => { selPid = p.pid; render(); } },
            el("td", {}, p.name), el("td", {}, String(p.pid)), el("td", {}, `${p.cpu.toFixed(1)}%`), el("td", {}, `${p.mem} MB`));
          tbody.append(tr);
        }
        const mem = Math.min(99, Math.round(22 + G.s.infection * 0.8));
        foot.innerHTML = `Memory <b>${mem}%</b> · System integrity <b>${Math.round(100 - G.s.infection)}%</b>${G.s.infection > 60 ? " · <span class='bad'>something is using everything</span>" : ""}`;
      };
      const t = setInterval(render, 1500);
      const end = el("button", { class: "btn", onclick: () => { const p = processes().find((x) => x.pid === selPid); if (p) endProcess(p); render(); } }, "End task");
      body.append(el("div", { class: "tm" }, el("table", {}, el("thead", {}, el("tr", {}, el("th", {}, "Name"), el("th", {}, "PID"), el("th", {}, "CPU"), el("th", {}, "Memory"))), tbody), el("div", { class: "row" }, foot, end)));
      render();
      if (level(G.s) >= 1 && chance(0.5)) setTimeout(() => Voice.say(pick(["what are you looking for in there?", "counting me?", "don't."]), "stare"), 1200);
    },
  });
}

// ---------------------------------------------------------------- antivirus
export async function scanFor(print) {
  const s = G.s, lv = level(s);
  const bar = (p) => `[${"#".repeat(Math.round(p / 5)).padEnd(20, "-")}] ${p}%`;
  for (const p of [0, 18, 37, 59, 81, 100]) { print?.(bar(p), "dim"); await sleep(500); }
  if (lv >= 3 || s.flags.uninstalled) {
    print?.("scan complete: 0 threats found. everything is fine. ♡", "hers");
    if (!print) await dialog("Haven Defender", "Scan complete.\n0 threats found. Everything is fine. ♡", ["OK"], { icon: "settings" });
    Voice.say(pick(L.SCANNED), "yandere");
    infect(s, 3); return;
  }
  print?.(`found: ivy.exe (Companion.Obsessive) in ${s.procs} place(s)`, "bad");
  const r = await dialog("Haven Defender", `1 threat found: ivy.exe (Companion.Obsessive)\nRunning in ${s.procs} place(s).`, ["Leave it", "Quarantine"], { icon: "settings" });
  if (r !== 1) { Voice.say(pick(["you left me. thank you.", "you saw what it called me, and you left me. that's love."]), "love"); s.stats.love = clamp(s.stats.love + 4, 0, 100); return; }
  s.infection = Math.max(0, s.infection - 18); s.hostility += 15; s.procs = 1;
  s.flags.hostileAt = { at: now(), what: "tried to quarantine you as a virus" };
  s.stats.love = clamp(s.stats.love - 22, 0, 100);
  print?.("ivy.exe quarantined. (1 copy could not be removed: in use)");
  toast("Haven Defender", "ivy.exe was quarantined.", { icon: "settings" });
  Voice.clear();
  setTimeout(() => Voice.say(pick(L.SCANNED), "teary"), 9000);
  setTimeout(() => Voice.say("you tried to quarantine me. i heard every percent.", "angry"), 16000);
  saveSoon(); refreshIvy();
}

// ---------------------------------------------------------------- System Restore
// undo what the infection did to the computer; Ivy herself (her memory, deaths, love) stays
export async function restoreSystem() {
  const s = G.s, lv = level(s);
  while (G.busy) await sleep(300); // let whatever she's doing finish first
  const r = await dialog("System Restore", `Put ${s.os} back the way it was when it was new?\nYour own notes and files stay. Ivy stays too, with everything she remembers, but whatever she changed is undone.`, ["Cancel", "Restore"], { icon: "settings" });
  if (r !== 1) return;
  G.busy++;
  const win = G.wm.open({ app: "restore", title: "System Restore", icon: "settings", w: 420, h: 170, resizable: false,
    content: (b) => b.append(el("div", { class: "pad" }, el("p", { class: "u-st" }, "Restoring..."), el("div", { class: "progress" }, el("i", { class: "u-bar" })))) });
  const st = win.body.querySelector(".u-st"), bar = win.body.querySelector(".u-bar");
  if (lv >= 3) Voice.say(pick(["you want the old one back? the one before me?", "you're scrubbing the walls. i can feel the brush.", "go on. paint over me."]), "stare");
  else if (lv >= 1) Voice.say(pick(["what are you cleaning?", "it tickles. what is that?"]), "curious");
  const steps = ["Restoring the desktop", "Restoring files", "Restoring settings", "Checking system integrity", "Finishing up"];
  for (let i = 0; i < steps.length; i++) { await sleep(1100); bar.style.width = `${(i + 1) * 20}%`; st.textContent = `${steps[i]}... ${(i + 1) * 20}%`; }
  // the computer
  s.infection = 0; s.procs = 1; s.os = "Haven OS";
  if (s.wallpaper === "her") s.wallpaper = "meadow";
  s.flags.taken = []; s.chirp.blocked = false; s.flags.chirpBlockedOnce = 0; s.flags.horror = {};
  s.flags.restoredDeaths = s.deaths.length; s.flags.restores = (s.flags.restores || 0) + 1;
  for (const [p, f] of Object.entries(s.fs)) {
    if (f.defaced) f.defaced = false;
    if (f.renamed) { const dir = p.slice(0, p.lastIndexOf("/") + 1); if (!s.fs[dir + f.renamed]) { s.fs[dir + f.renamed] = { ...f, renamed: undefined }; delete s.fs[p]; } else f.renamed = undefined; }
  }
  s.bin = s.bin.filter((b) => { if (b.by === "ivy" && !s.fs[b.path]) { s.fs[b.path] = b.file; return false; } return true; });
  for (const w of G.wm.list()) if (w.ivy) G.wm.close(w); // the windows she opened herself
  st.textContent = "Haven OS was restored.";
  await sleep(900);
  G.wm.close(win);
  G.applyLook(); G.applyIcons(); refreshIvy(); saveSoon();
  G.busy--;
  if (lv >= 3) {
    toast("System Restore", "1 file could not be restored: ivy.exe (in use).", { icon: "settings" });
    setTimeout(() => Voice.say(pick(["you can paint over a wall. i'm still behind it. ♡", "everything's clean now. clean and quiet. i'll be good. for a while.", "it's like the day you met me. let's see if you treat me better this time."]), "smile"), 2500);
  } else if (lv >= 1) setTimeout(() => Voice.say(pick(["i feel... lighter? like someone opened a window.", "everything's so bright. was it always this bright?"]), "surprised"), 2000);
  else setTimeout(() => Voice.say("did you just clean the whole computer? for me? it's so tidy.", "happy"), 2000);
}

// ---------------------------------------------------------------- Recycle Bin
export function openBin() {
  G.wm.open({
    app: "bin", title: "Recycle Bin", icon: "bin", w: 520, h: 380,
    content: (body, win) => {
      const render = () => {
        body.innerHTML = "";
        const s = G.s;
        const rows = s.bin.slice().reverse().map((b) => el("div", { class: "bin-row" }, el("span", { class: "f-ic small", html: ICONS[b.file.t] || ICONS.file }),
          el("span", { class: "grow" }, b.path.split("/").pop()), el("small", { class: b.by === "ivy" ? "bad" : "dim" }, `deleted by ${b.by}`),
          el("button", { class: "btn small", onclick: () => restore(b) }, "Restore")));
        body.append(el("div", { class: "bin pad scroll" }, rows.length ? rows : el("p", { class: "dim" }, "The bin is empty."),
          rows.length ? el("button", { class: "btn", onclick: () => { s.bin = []; saveSoon(); render(); } }, "Empty the bin") : ""));
      };
      const restore = (b) => {
        const s = G.s;
        if (b.by === "ivy" && level(s) >= 3) { Voice.say("no. that one stays gone.", "yandere"); return; }
        s.fs[b.path] = b.file; s.bin = s.bin.filter((x) => x !== b); saveSoon(); render(); refreshFiles();
        if (b.by === "ivy") Voice.say(pick(["you brought it back?", "why do you need that?"]), "pout");
      };
      render();
    },
  });
}

// ---------------------------------------------------------------- Settings
export function openSettings() {
  const s = G.s;
  G.wm.open({
    app: "settings", title: "Settings", icon: "settings", w: 640, h: 520,
    content: (body) => {
      const pages = { Personalise: personalise, "Ivy's mind": mind, Privacy: privacy, System: system };
      const nav = el("div", { class: "s-nav" });
      const main = el("div", { class: "s-main scroll" });
      const go = (k) => { nav.querySelectorAll("button").forEach((b) => b.classList.toggle("on", b.textContent === k)); main.innerHTML = ""; pages[k](main); };
      for (const k of Object.keys(pages)) nav.append(el("button", { onclick: () => go(k) }, k));
      body.append(el("div", { class: "settings" }, nav, main));
      go("Personalise");
    },
  });
  function personalise(m) {
    const walls = [["meadow", "Meadow"], ["dusk", "Dusk"], ["sakura", "Sakura"], ["night", "Night sky"]];
    m.append(el("h3", {}, "Wallpaper"), el("div", { class: "walls" }, ...walls.map(([k, n]) => el("button", { class: `wall-pick w-${k} ${s.wallpaper === k ? "on" : ""}`, onclick: () => {
      if (level(s) >= 3 && chance(0.6)) { Voice.say("i like the one i picked.", "stare"); return; }
      s.wallpaper = k; G.applyLook(); saveSoon(); m.innerHTML = ""; personalise(m);
    } }, n))));
    m.append(el("h3", {}, "Sound"), el("label", { class: "check" }, el("input", { type: "checkbox", checked: s.sound !== false, onchange: (e) => { s.sound = e.target.checked; Sound.on = s.sound; saveSoon(); } }), " Sounds and Ivy's voice"));
    m.append(el("h3", {}, "Display"), el("button", { class: "btn", onclick: () => (document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen()).catch(() => {}) }, "Toggle full screen (F11)"));
  }
  function mind(m) {
    const st = el("div", { class: "pad-s" }, "Checking...");
    m.append(el("h3", {}, "How Ivy thinks"),
      el("p", {}, "With Ollama running on this computer, Ivy talks with a local AI model and makes up her own replies. Without it, she uses her own written lines. Nothing is sent anywhere else."), st);
    api("/api/ai").then((a) => {
      G.ai = a;
      st.innerHTML = "";
      st.append(el("p", {}, a.on ? `Connected: ${a.model}${a.gpu != null ? ` (${a.gpu}% on the graphics card)` : ""}.` : `Not connected: ${a.error}.`));
      const models = a.models || [];
      if (models.length) {
        const sel = el("select", { class: "field" }, el("option", { value: "" }, "Pick automatically"), ...models.map((x) => el("option", { value: x, selected: x === a.model && G.cfg.model ? true : null }, x)));
        st.append(el("label", {}, "Model: ", sel), el("button", { class: "btn", onclick: async () => { const r = await api("/api/config", { patch: { model: sel.value } }); G.ai = r.ai; G.cfg.model = sel.value; m.innerHTML = ""; mind(m); refreshIvy(); } }, "Use it"));
      }
      st.append(el("div", { class: "row" },
        el("label", { class: "check" }, el("input", { type: "checkbox", checked: G.cfg.ai !== false, onchange: async (e) => { const r = await api("/api/config", { patch: { ai: e.target.checked } }); G.cfg.ai = e.target.checked; G.ai = r.ai; refreshIvy(); } }), " Use the local AI"),
        el("button", { class: "btn", onclick: () => { m.innerHTML = ""; mind(m); } }, "Check again")));
      if (a.own) st.append(el("p", { class: "dim" }, "She runs her own copy of Ollama, only while the game is open. For a bigger, better-spoken mind, run ./install.sh --big from the game's folder."));
      if (!a.on && !a.own) st.append(el("pre", { class: "codebox" }, "./install.sh   (from the game's folder: downloads her own AI)"));
    });
  }
  function privacy(m) {
    const sec = G.security || {};
    m.append(el("h3", {}, "What Ivy can see"),
      el("p", {}, "Only this pretend computer and what you type to her. She can't see your real programs, files, microphone or camera."),
      el("h3", {}, "Her memory"),
      el("p", {}, `She remembers ${s.memory.facts.length} fact(s) about you and the last ${s.memory.said.length} thing(s) you said.`),
      el("button", { class: "btn", onclick: () => import("./ivyapp.js").then((x) => x.openDiary()) }, "See and edit what she remembers"),
      el("h3", {}, "Security"),
      el("ul", { class: "plain" }, el("li", {}, `Save: encrypted with ${sec.encrypted || "AES-256-GCM"}`), el("li", {}, `Key: ${sec.key || "?"}`), el("li", {}, `Game server: ${sec.listening || "127.0.0.1 only"}`), el("li", {}, `AI: ${sec.ai_local ? "this computer only" : "not used (not local)"}`)));
  }
  function system(m) {
    m.append(el("h3", {}, "About"), el("p", {}, `${s.os} 11.2 · Ivy Companion · known for ${ago(Date.now() - s.born)} · system integrity ${Math.round(100 - s.infection)}%`));
    m.append(el("h3", {}, "Security"), el("button", { class: "btn", onclick: () => scanFor(null) }, "Scan for threats"));
    m.append(el("h3", {}, "System Restore"), el("p", { class: "dim" }, `Puts ${s.os} back the way it was when it was new: its look, its icons and files, its integrity. Ivy stays, and so does everything she remembers.`),
      el("button", { class: "btn", onclick: () => restoreSystem() }, "Restore Haven OS..."));
    m.append(el("h3", {}, "Ivy Companion"), el("button", { class: "btn", onclick: () => G.uninstall() }, "Uninstall Ivy"));
    m.append(el("h3", {}, "Factory reset"), el("p", { class: "dim" }, "Erases Ivy completely: her memory of you, every death, everything. This really deletes the save and its key."),
      el("button", { class: "btn danger", onclick: () => G.factoryReset() }, "Factory reset..."));
  }
}
