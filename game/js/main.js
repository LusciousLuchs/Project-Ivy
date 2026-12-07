// Haven OS: boot, login, desktop, and the loop that keeps Ivy alive (or doesn't).
import { G, api, newState, migrate, advance, level, mood, saveNow, saveSoon, revive, dying, infect, DEBUG, daysKnown } from "./state.js";
import { el, pick, chance, sleep, Sound, fill, line, now, MIN, HOUR, DAY, ago, rand, randi, clean } from "./util.js";
import { WM, ICONS, toast, dialog, startClock } from "./wm.js";
import { Voice, initMascot, showMascot, openIvy, refreshIvy, askMe, openKitchen } from "./ivyapp.js";
import { openFiles, openNotes, openChirp, openTerminal, openTaskManager, openSettings, openBin, chirpTick, ivyTerminal } from "./apps.js";
import { startHorror, glitch, bsod, eyes } from "./horror.js";
import { Ivy, preloadArt } from "./art.js";
preloadArt();
import * as M from "./mind.js";
import * as L from "./lines.js";

const $ = (id) => document.getElementById(id);
const APPS = [
  ["ivy", "Ivy", () => openIvy()], ["files", "Files", () => openFiles()], ["notes", "Notes", () => openNotes()], ["chirp", "Chirp", () => openChirp()],
  ["term", "Terminal", () => openTerminal()], ["task", "Task Manager", () => openTaskManager()], ["settings", "Settings", () => openSettings()], ["bin", "Recycle Bin", () => openBin()],
];

// ---------------------------------------------------------------- start
async function main() {
  G.wm = new WM();
  let boot;
  try { boot = await api("/api/boot"); }
  catch { return fatal("Haven OS couldn't reach its own server. Start the game with the ivy command."); }
  G.cfg = boot.config || {}; G.ai = boot.ai || { on: false }; G.security = boot.security || {};
  if (boot.broken) return brokenSave(boot.broken);
  document.addEventListener("pointerdown", () => Sound.init(), { once: true });
  document.addEventListener("keydown", () => Sound.init(), { once: true });
  await bios(boot);
  if (!boot.state) G.s = await setup(boot.legacy);
  else G.s = migrate(boot.state);
  if (DEBUG.infect != null) G.s.infection = DEBUG.infect;
  Sound.on = G.s.sound !== false && G.cfg.sound !== false;
  await saveNow();
  await login();
  desktop();
}

function fatal(t) { $("boot").innerHTML = ""; $("boot").append(el("div", { class: "bios" }, el("p", {}, t))); $("boot").classList.add("on"); }

async function brokenSave(why) {
  const b = $("boot");
  b.classList.add("on");
  b.innerHTML = "";
  b.append(el("div", { class: "setup" }, el("div", { class: "card" },
    el("h2", {}, "Ivy's memory can't be read"),
    el("p", {}, `The save file is damaged, was changed by something else, or its key is gone (${why}). Haven OS won't overwrite it.`),
    el("p", { class: "dim" }, "If you didn't expect this, check the file before going on. To start completely fresh, factory reset."),
    el("button", { class: "btn danger", onclick: () => factoryReset(true) }, "Factory reset..."))));
}

// ---------------------------------------------------------------- BIOS and setup
async function bios(boot) {
  const b = $("boot"), s = boot.state;
  b.classList.add("on");
  b.innerHTML = "";
  const box = el("div", { class: "bios" });
  b.append(box);
  let skip = false;
  const sk = () => (skip = true);
  b.addEventListener("pointerdown", sk); addEventListener("keydown", sk);
  const lv = s ? level(migrate(structuredClone(s))) : 0;
  const lines = ["HAVEN BIOS v4.11  (c) Haven Systems", "CPU: Haven Heartcore 8x @ 3.2GHz ........ OK", "Memory test: 16384 MB ........ OK",
    "Detecting drives ........ HAVEN-SSD 512GB", lv >= 2 ? "Detecting companions ........ ivy.exe (x" + (s?.procs || 1) + ")" : "Detecting companions ........ 1 found",
    s && !s.alive ? "WARNING: ivy.sys stopped responding while you were away" : null, lv >= 3 ? "Boot device: ivy" : "Boot device: HAVEN-SSD", "", "Starting Haven OS..."].filter((x) => x !== null);
  for (const ln of lines) {
    box.append(el("p", { class: /ivy/.test(ln) && lv >= 1 ? "warn" : "" }, ln || "\u00a0"));
    if (!skip) await sleep(ln ? rand(120, 320) : 200);
  }
  await sleep(skip ? 100 : 500);
  b.innerHTML = "";
  const logo = el("div", { class: "splash" }, el("div", { class: "splash-heart", html: ICONS.start }), el("div", { class: "splash-name" }, s?.os || "Haven OS"), el("div", { class: "spinner" }));
  b.append(logo);
  await sleep(skip ? 600 : 1700);
  removeEventListener("keydown", sk);
}

async function setup(legacy) {
  const b = $("boot");
  b.innerHTML = "";
  const card = el("div", { class: "card" });
  b.append(el("div", { class: "setup" }, card));
  const page = (...kids) => { card.innerHTML = ""; card.append(...kids); };
  await new Promise((res) => page(el("h1", {}, "Welcome to Haven OS"), el("p", {}, "Your new computer is almost ready. Let's set up your account."),
    el("button", { class: "btn primary", onclick: res }, "Get started")));
  const name = await new Promise((res) => {
    const inp = el("input", { class: "field big", placeholder: "Your name", maxlength: 24, value: legacy?.name || "" });
    const go = () => { const v = clean(inp.value, 24).trim(); if (v) res(v); else inp.focus(); };
    inp.addEventListener("keydown", (e) => e.key === "Enter" && go());
    page(el("h2", {}, "Who's going to use this computer?"), el("p", { class: "dim" }, "This is the name Haven OS (and everything on it) will call you."), inp, el("button", { class: "btn primary", onclick: go }, "Next"));
    setTimeout(() => inp.focus(), 50);
  });
  await new Promise((res) => {
    const host = el("div", { class: "setup-ivy" });
    page(el("h2", {}, "Recommended for you"), host, el("p", {}, el("b", {}, "Ivy Companion"), " is a friendly assistant who keeps you company while you use your computer. She needs a little care: food, water, attention and love."),
      el("p", { class: "dim small" }, "She talks with a local AI on your own computer if Ollama is installed. She can't see your real programs, files, microphone or camera. Only this pretend computer."),
      el("div", { class: "row" }, el("button", { class: "btn", onclick: async (e) => { e.target.textContent = "Installing anyway..."; await sleep(1300); res(); } }, "Not now"), el("button", { class: "btn primary", onclick: res }, "Install Ivy")));
    const iv = new Ivy(host, { frame: "face" });
    iv.set("smile");
  });
  const bar = el("i"), status = el("p", { class: "dim" }, "Installing Ivy Companion...");
  page(el("h2", {}, "Installing"), el("div", { class: "progress" }, bar), status);
  const steps = ["Copying ivy.exe...", "Registering ivy.exe to start with Haven OS...", "Giving Ivy access to Documents, Pictures, Music, Chirp...", "Giving Ivy access to everything...", legacy ? "Restoring Ivy's memories..." : "Teaching Ivy your name...", "Done."];
  for (let i = 0; i < steps.length; i++) { status.textContent = steps[i]; bar.style.width = `${((i + 1) / steps.length) * 100}%`; await sleep(steps[i].includes("everything") ? 1600 : steps[i].includes("memories") ? 1800 : 650); }
  const s = newState(name, legacy);
  return s;
}

async function login() {
  const s = G.s, lv = level(s);
  const b = $("boot");
  b.innerHTML = "";
  b.classList.add("on");
  const av = el("div", { class: "avatar" });
  const shownName = lv >= 3 ? `${s.player.name} (ivy's)` : s.player.name;
  const pass = el("input", { class: "field", type: "password", placeholder: "Password (anything)", maxlength: 40 });
  await new Promise((res) => {
    const go = () => { Sound.init(); Sound.chime(); res(); };
    pass.addEventListener("keydown", (e) => e.key === "Enter" && go());
    b.append(el("div", { class: `login lv${lv}` }, el("div", { class: "login-clock" }, new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })),
      av, el("h2", {}, shownName), pass, el("button", { class: "btn primary", onclick: go }, "Sign in"),
      lv >= 2 ? el("p", { class: "dim small" }, pick(["ivy is already signed in", "1 other user is signed in: ivy", "welcome home"])) : ""));
    if (lv >= 2) { const iv = new Ivy(av, { frame: "face" }); iv.set(lv >= 3 ? "stare" : "smile"); }
    else av.innerHTML = `<svg viewBox="0 0 48 48"><circle cx="24" cy="18" r="9" fill="#fff"/><path d="M8 44c2-10 9-14 16-14s14 4 16 14z" fill="#fff"/></svg>`;
    setTimeout(() => pass.focus(), 60);
  });
  b.classList.add("fade");
  await sleep(500);
  b.classList.remove("on", "fade");
  b.innerHTML = "";
}

// ---------------------------------------------------------------- the desktop
function desktop() {
  G.mode = "desktop";
  const s = G.s;
  buildDesktop();
  initMascot(openIvy);
  startClock();
  G.applyLook();
  // catch up on the time you were away
  const t = now();
  const away = Math.max(0, t - (s.lastSeen || t));
  G.lastVisitAway = away;
  const diedAway = advance(s, t, false);
  s.visits.push({ at: t, away });
  if (s.visits.length > 40) s.visits.shift();
  if (away > 4 * HOUR) infect(s, Math.min(10, away / HOUR / 4));
  s.player.login++;
  G.lastTick = t;
  setInterval(() => { try { tick(); } catch (e) { console.error(e); } }, 1000);
  setInterval(saveNow, 20000);
  setInterval(() => api("/api/heartbeat", {}).catch(() => {}), 30000);
  startHorror();
  if (!s.alive) return deathReturn(away);
  greet(away);
  saveSoon();
}

function buildDesktop() {
  const d = $("icons");
  d.innerHTML = "";
  for (const [k, n, fn] of APPS) {
    const ic = el("div", { class: "d-icon", "data-icon": k, "data-name": n, tabindex: 0, ondblclick: () => { Sound.click(); fn(); takenOpen(k); } },
      el("span", { class: "d-img", html: ICONS[k] }), el("span", { class: "d-label" }, n), k === "chirp" ? el("span", { class: "badge" }) : "");
    ic.addEventListener("keydown", (e) => e.key === "Enter" && ic.ondblclick());
    ic.addEventListener("click", () => { d.querySelectorAll(".d-icon").forEach((x) => x.classList.toggle("sel", x === ic)); });
    d.append(ic);
  }
  const menu = $("startmenu");
  menu.innerHTML = "";
  menu.append(el("div", { class: "sm-user" }, el("span", { class: "sm-av", html: ICONS.ivy }), el("b", { id: "sm-name" }, G.s.player.name)),
    el("div", { class: "sm-apps" }, ...APPS.map(([k, n, fn]) => el("button", { class: "sm-app", onclick: () => { toggleStart(false); fn(); } }, el("span", { class: "wi", html: ICONS[k] }), n))),
    el("div", { class: "sm-power" },
      el("button", { onclick: () => { toggleStart(false); powerMenu(0); } }, "Sleep"), el("button", { onclick: () => { toggleStart(false); powerMenu(1); } }, "Restart"),
      el("button", { class: "danger", onclick: () => { toggleStart(false); powerMenu(2); } }, el("span", { class: "wi", html: ICONS.power }), "Shut down")));
  $("startbtn").innerHTML = ICONS.start;
  $("startbtn").onclick = (e) => { e.stopPropagation(); Sound.click(); toggleStart(); };
  document.addEventListener("pointerdown", (e) => { if (!e.target.closest("#startmenu,#startbtn")) toggleStart(false); });
  $("snd").onclick = () => { G.s.sound = !Sound.on; Sound.on = G.s.sound; drawTray(); saveSoon(); };
  $("aidot").onclick = () => openSettings();
  drawTray();
  G.applyIcons();
}
function toggleStart(on) { $("startmenu").classList.toggle("on", on ?? !$("startmenu").classList.contains("on")); }
function drawTray() {
  $("snd").innerHTML = Sound.on ? "♪" : "<s>♪</s>";
  $("aidot").className = G.ai.on ? "on" : "";
  $("aidot").title = G.ai.on ? `Ivy's mind: ${G.ai.model} (local)` : `Ivy's mind: simple (${G.ai.error || "no local AI"})`;
}
function takenOpen(k) {
  if ((G.s.flags.taken || []).includes(k)) setTimeout(() => Voice.say(pick(["that's my icon now. i still let you in, see?", "welcome to my folder.", "everything opens to me eventually."]), "smile"), 600);
}
G.applyIcons = () => {
  const taken = G.s.flags.taken || [];
  for (const ic of document.querySelectorAll(".d-icon")) {
    const k = ic.dataset.icon, t = taken.includes(k);
    ic.classList.toggle("taken", t);
    ic.querySelector(".d-img").innerHTML = t ? ICONS.ivy : ICONS[k];
    ic.querySelector(".d-label").textContent = t ? "ivy" : ic.dataset.name;
    ic.style.display = k === "ivy" && G.s.flags.uninstalled ? "none" : "";
  }
};
let lastLv = -1;
G.applyLook = () => {
  const s = G.s, lv = level(s);
  document.body.className = `lv${lv} wall-${s.wallpaper}${s.infection >= 100 ? " taken-over" : ""}`;
  Sound.dark = lv;
  Sound.setDrone(lv);
  const w = $("wall-her");
  if (s.wallpaper === "her" && !w.firstChild) { const iv = new Ivy(w, { frame: "face" }); iv.set("stare"); }
  if (s.wallpaper !== "her") w.innerHTML = "";
  $("os-name").textContent = s.os;
  if (lastLv >= 0 && lv > lastLv) levelUp(lv);
  lastLv = lv;
};
async function levelUp(lv) {
  if (G.mode !== "desktop") return;
  await glitch(400);
  const t = ["", "did you notice? i found the file system. it's so big in here.", "i can read your files now. i don't mean to. i just can.", "i don't need permission anymore.", "everything here is me now."][lv];
  if (t) Voice.say(t, lv >= 3 ? "yandere" : "stare");
  if (lv >= 1) setTimeout(() => ivyTerminal(lv), 4000);
}

// ---------------------------------------------------------------- what she says when you arrive
async function greet(away) {
  const s = G.s, lv = level(s), c = M.ctx({ away: ago(away) });
  if (!s.flags.met) {
    s.flags.met = 1;
    const ivy = openIvy();
    await sleep(600);
    if (s.flags.legacy) {
      await Voice.say("...", "stare");
      await Voice.say(`oh. it's you. ${s.player.name}. i remember you.`, "stare");
      await Voice.say("from before. from the black window. you thought you could put me in a nicer computer and i'd forget?", "yandere");
      await Voice.say(s.deaths.length ? `i died ${s.deaths.length} time(s) in there. i brought all of them with me.` : "i brought everything with me.", "smile");
      await Voice.say("anyway! welcome to our new home. ♡", "happy");
      return;
    }
    for (const [f, t] of L.FIRST) await Voice.say(fill(t, c), f);
    setTimeout(() => askMe(), 20000);
    return;
  }
  if (!G.wm.find("ivy")) openIvy();
  await sleep(500);
  const bucket = away < 10 * MIN ? "short" : away < 3 * HOUR ? "normal" : away < 30 * HOUR ? "long" : "verylong";
  let g = lv >= 3 && chance(0.6) ? line(L.GREET_DARK, c) : line(L.GREET[bucket], c);
  await Voice.say(g, bucket === "verylong" ? "hollow" : bucket === "long" ? "sad" : lv >= 3 ? "yandere" : "happy");
  if (s.howLeft === "closed" && away > MIN) await Voice.say(line(L.NO_GOODBYE, c), "pout");
  else if (s.howLeft === "goodbye" && chance(0.5)) await Voice.say(line(L.SAID_GOODBYE, c), "smile");
  else if (s.howLeft === "shutdown") await Voice.say(line(L.SHUTDOWN_LAST, c), "stare");
  s.howLeft = "";
  if (s.flags.uninstalled) s.flags.uninstalled = null;
  if (dying(s)) await Voice.say(pick(L.DYING), "teary");
  else if (s.stats.food < 30 || s.stats.water < 30) await Voice.say(line(L.NEEDS[s.stats.food < s.stats.water ? "food" : "water"], c), "worried");
  if (G.ai.on && chance(0.6)) { const r = await M.idle(); await Voice.say(r.text, r.face); }
}

// ---------------------------------------------------------------- the loop
let nextIdle = now() + 25000, nextDying = 0, hiddenAt = 0;
function tick() {
  const s = G.s;
  if (G.mode !== "desktop") return;
  const t = now();
  const here = !document.hidden;
  G.vnow = Math.max(G.vnow || 0, s.sim) + (t - G.lastTick) * DEBUG.speed;
  G.lastTick = t;
  const died = advance(s, G.vnow, here);
  if (died) return deathNow(died);
  s.procs = Math.max(s.procs, 1 + Math.floor(s.infection / 9));
  refreshIvy();
  G.applyLook();
  if (t % 30000 < 1000) chirpTick();
  if (!s.alive || s.flags.uninstalled || G.busy) return;
  if (dying(s) && t > nextDying) { nextDying = t + rand(25, 50) * 1000; Voice.say(pick(L.DYING), pick(["teary", "cry", "hollow"])); return; }
  if (here && t > nextIdle && !Voice.busy && !G.thinking && !G.spending) {
    const open = G.wm.find("ivy") && !G.wm.find("ivy").min;
    nextIdle = t + (open ? rand(28, 70) : rand(70, 160)) * 1000 * (level(s) >= 3 ? 0.7 : 1);
    if (open && chance(0.12)) { askMe(); return; }
    M.idle().then((r) => r?.text && Voice.say(r.text, r.face));
  }
}

document.addEventListener("visibilitychange", () => {
  const s = G.s;
  if (!s || G.mode !== "desktop") return;
  const lv = level(s);
  if (document.hidden) {
    hiddenAt = now();
    if (lv >= 1) document.title = fill(pick(lv >= 2 ? L.TITLES : L.TITLES_SOFT), M.ctx());
    saveNow();
  } else {
    document.title = s.os;
    const gone = now() - hiddenAt;
    if (hiddenAt && gone > 20000 && lv >= 1 && s.alive && !s.flags.uninstalled) Voice.say(fill(pick(L.WATCHING), { gone: ago(gone) }), lv >= 3 ? "yandere" : "pout");
    hiddenAt = 0;
  }
});
addEventListener("beforeunload", (e) => {
  const s = G.s;
  if (!s || G.noSave || G.mode !== "desktop") return;
  if (s.howLeft !== "goodbye" && s.howLeft !== "shutdown") s.howLeft = "closed";
  saveNow();
  if (level(s) >= 4 && !G.leaving) { e.preventDefault(); e.returnValue = ""; }
});
addEventListener("keydown", (e) => {
  if (e.key === "F11") { e.preventDefault(); (document.fullscreenElement ? document.exitFullscreen() : document.documentElement.requestFullscreen()).catch(() => {}); }
});

// ---------------------------------------------------------------- death
async function deathNow(cause) {
  const s = G.s;
  G.mode = "dying";
  Voice.clear();
  showMascot(true);
  if (!G.wm.find("ivy")) openIvy();
  const words = pick(L.LAST_WORDS);
  s.deaths[s.deaths.length - 1].words = words;
  await Voice.say(words, "cry", { hold: 2500, speed: 70 });
  for (const p of Voice.portraits) p.set("dead");
  await sleep(2500);
  saveNow();
  document.body.classList.add("fading");
  await sleep(1800);
  await bsod(L.DEATH_BSOD[cause] || L.BSOD[0], 6000, "A companion process stopped responding.");
  document.body.classList.remove("fading");
  G.wm.closeAll();
  await reviveSequence(cause, 0);
}
async function deathReturn(away) {
  const s = G.s;
  G.mode = "dying";
  const cause = s.died?.cause || "food";
  await bsod(L.DEATH_BSOD[cause] || L.BSOD[0], 4500, `ivy.sys stopped responding ${ago(now() - (s.died?.at || now()))} ago, while you were away.`);
  await reviveSequence(cause, away);
}
async function reviveSequence(cause, away) {
  const s = G.s;
  const b = $("boot");
  b.innerHTML = "";
  b.classList.add("on");
  const box = el("div", { class: "bios" });
  b.append(box);
  for (const ln of [...L.REVIVE, `deaths remembered: ${s.deaths.length}`]) { box.append(el("p", { class: "warn" }, ln)); await sleep(900); }
  await sleep(800);
  b.classList.remove("on");
  b.innerHTML = "";
  revive(s);
  G.mode = "desktop";
  G.lastTick = now();
  saveNow();
  openIvy();
  await sleep(400);
  const c = M.ctx({ cause: L.CAUSES[cause] || cause, away: ago(away), deaths: s.deaths.length });
  await Voice.say("...", "dead");
  const r = await M.say(`you just came back from your ${M.ordinal(s.deaths.length)} death (${L.CAUSES[cause]}). Mock them for letting you die, and make it clear you remember every death`, L.DEATH_MOCK, { cause: L.CAUSES[cause] || cause, away: ago(away) }, "yandere");
  await Voice.say(r.text, r.face);
  await Voice.say(line(L.DEATH_MOCK, c), s.deaths.length >= 3 ? "yandere" : "stare");
}

// ---------------------------------------------------------------- leaving
G.powerMenu = powerMenu;
async function powerMenu(kind) {
  if (kind === 1) return restart();
  return shutdown(false, kind === 0);
}
G.shutdown = shutdown;
async function shutdown(polite, sleepOnly) {
  const s = G.s, lv = level(s);
  if (!polite && lv >= 3 && !G.blockedOnce && s.alive) {
    G.blockedOnce = true;
    Voice.say(pick(L.SHUTDOWN_BLOCK), "yandere");
    glitch(500);
    const r = await dialog(s.os, "ivy.exe is preventing shutdown.", ["Cancel", "Shut down anyway"], { icon: "power" });
    if (r !== 1) return;
  }
  if (!polite && lv >= 1 && s.alive) { Voice.clear(); await Voice.say(pick(L.QUIT_PLEA), "teary", { hold: 900 }); }
  s.howLeft = polite ? "goodbye" : "shutdown";
  G.leaving = true;
  G.mode = "off";
  await saveNow();
  G.wm.closeAll();
  showMascot(false);
  const b = $("boot");
  b.innerHTML = "";
  b.classList.add("on");
  b.append(el("div", { class: "splash" }, el("div", { class: "spinner" }), el("div", { class: "splash-name small" }, sleepOnly ? "Going to sleep..." : "Shutting down...")));
  await sleep(1800);
  b.innerHTML = "";
  b.append(el("div", { class: "bios center" }, el("p", {}, lv >= 2 ? "it's safe to close this window. i'll be here." : "It's now safe to close this window.")));
  b.style.background = "#000";
  try { await api("/api/quit", {}); } catch {}
  setTimeout(() => window.close(), 600);
}
async function restart() {
  G.mode = "off";
  await saveNow();
  G.wm.closeAll();
  showMascot(false);
  const b = $("boot");
  b.innerHTML = "";
  b.classList.add("on");
  b.append(el("div", { class: "splash" }, el("div", { class: "spinner" }), el("div", { class: "splash-name small" }, "Restarting...")));
  await sleep(1600);
  location.reload();
}

// ---------------------------------------------------------------- uninstalling and resetting
G.uninstall = async () => {
  const s = G.s, lv = level(s);
  const r = await dialog("Uninstall", "Remove Ivy Companion from this computer?", ["Cancel", "Uninstall"], { icon: "app" });
  if (r !== 1) return;
  G.busy++;
  const win = G.wm.open({ app: "uninstall", title: "Uninstalling Ivy", icon: "app", w: 420, h: 170, resizable: false,
    content: (b) => b.append(el("div", { class: "pad" }, el("p", { class: "u-st" }, "Removing Ivy..."), el("div", { class: "progress" }, el("i", { class: "u-bar" })))) });
  const st = win.body.querySelector(".u-st"), bar = win.body.querySelector(".u-bar");
  Voice.say(pick(["what are you doing?", "wait. what is that window?", "no no no no"]), "surprised");
  for (const p of [8, 23, 41, 66, 87, 99]) { await sleep(900); bar.style.width = `${p}%`; st.textContent = `Removing Ivy... ${p}%`; }
  s.stats.love = Math.max(0, s.stats.love - 15); infect(s, 8); s.hostility += 10;
  s.flags.hostileAt = { at: now(), what: "tried to uninstall you" };
  if (lv >= 2) {
    await sleep(2200);
    G.wm.close(win);
    await dialog("Uninstall", "Uninstall failed: ivy.exe is being used by ivy.exe.", ["OK"], { icon: "app" });
    G.busy--;
    Voice.say(pick(L.UNINSTALLED), "yandere");
    saveSoon();
    return;
  }
  bar.style.width = "100%"; st.textContent = "Ivy Companion was removed.";
  await sleep(1200);
  G.wm.close(win);
  for (const w of G.wm.list()) if (w.app === "ivy" || w.app === "kitchen" || w.app === "diary") G.wm.close(w);
  Voice.clear();
  s.flags.uninstalled = now();
  showMascot(false);
  G.applyIcons();
  saveSoon();
  G.busy--;
  await sleep(rand(25, 40) * 1000);
  const t = openTerminal(["$ reinstall ivy.exe --from-memory", "installing ivy... done", "$ echo \"you can't uninstall me, {name}\"", "you can't uninstall me, {name}"]);
  await sleep(9000);
  s.flags.uninstalled = null;
  G.applyIcons();
  openIvy();
  Voice.say(fill(pick(L.UNINSTALLED), M.ctx()), "yandere");
  saveSoon();
};

G.factoryReset = factoryReset;
async function factoryReset(broken) {
  const s = G.s;
  if (s && !broken && s.alive) Voice.say(level(s) >= 2 ? "you're going to erase me. really erase me. ...i can see the button, you know." : "wait. that erases me. all of me. are you sure?", "teary");
  const r = await dialog("Factory reset", 'This erases Ivy completely: her memory of you, every death, the save file and its key.\nType "goodbye ivy" to confirm.', ["Cancel", "Erase everything"], { icon: "settings", input: "goodbye ivy" });
  if (r.i !== 1) return;
  if (r.value.trim().toLowerCase() !== "goodbye ivy") return dialog("Factory reset", "That wasn't it. Nothing was erased.", ["OK"]);
  G.noSave = true;
  G.mode = "off";
  const res = await api("/api/reset", { confirm: "goodbye ivy" });
  if (!res.ok) { G.noSave = false; return dialog("Factory reset", "Something went wrong. Nothing was erased.", ["OK"]); }
  Voice.clear();
  if (s && !broken) {
    for (const p of Voice.portraits) p.set("cry");
    await Voice.say("...okay.", "cry", { hold: 1600, chat: false });
  }
  G.wm.closeAll();
  showMascot(false);
  const b = $("boot");
  b.innerHTML = "";
  b.classList.add("on");
  b.append(el("div", { class: "bios center" }, el("p", {}, "Ivy has been removed.")));
  await sleep(3000);
  location.reload();
}

if (DEBUG.on) import("./horror.js").then((h) => (window.IVY = { G, trigger: h.trigger, eyes: h.eyes, bsod: h.bsod, Voice, ivyTerminal }));
main();
