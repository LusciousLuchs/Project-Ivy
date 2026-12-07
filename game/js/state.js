// The game's state, the simulation of Ivy's needs, and talking to the local server.
import { clamp, now, MIN, HOUR, DAY, clean } from "./util.js";

const params = new URLSearchParams(location.search);
// The token comes in the address once; it's kept for this tab only so a reload (Restart, F5) still works.
const TOKEN = (() => {
  const t = params.get("t");
  try { if (t) sessionStorage.setItem("ivy-token", t); return t || sessionStorage.getItem("ivy-token") || ""; } catch { return t || ""; }
})();
export const DEBUG = { speed: Number(params.get("speed")) || 1, infect: params.has("infect") ? Number(params.get("infect")) : null, on: params.has("debug") };
if (TOKEN) history.replaceState(null, "", location.pathname); // keep the token out of sight

export async function api(path, body) {
  const opt = { method: body ? "POST" : "GET", headers: { "X-Ivy-Token": TOKEN } };
  if (body) { opt.headers["Content-Type"] = "application/json"; opt.body = JSON.stringify(body); opt.keepalive = path === "/api/save" && opt.body.length < 60000; }
  const r = await fetch(path, opt);
  return r.json();
}

export const G = {
  s: null, cfg: {}, ai: { on: false }, security: {}, booted: false, busy: 0,
  present: true, lastVisitAway: 0, saveTimer: null, deadNow: false,
};

export const STATS = ["love", "attention", "food", "water"];
export const STAT_NAMES = { love: "Love", attention: "Attention", food: "Food", water: "Water" };
export const DYING_LIMIT = 6 * HOUR;
const RATES = {
  away: { food: -4.2, water: -5.5, attention: -8, love: -1.5 },
  here: { food: -2.4, water: -3.2, attention: -2.2, love: -0.3 },
};
export const LEVELS = [0, 6, 20, 42, 70]; // infection needed for horror levels 1..4

export function homeFS() {
  const t = now();
  const f = (o) => ({ by: "you", mtime: t - 3 * DAY, ...o });
  return {
    "~/Documents/todo.txt": f({ t: "text", body: "- groceries (oat milk, eggs, the good bread)\n- call mum back\n- reply to sam!!\n- fix the wobbly shelf\n- go outside at some point" }),
    "~/Documents/journal.txt": f({ t: "text", body: "Day 1 with the new computer. Haven OS is cute. It came with some companion app preinstalled. Didn't ask for it but whatever.\n\nDay 2. Haven't opened the companion thing yet. The icon is a little heart." }),
    "~/Documents/resume_final_v3_REAL.txt": f({ t: "text", body: "OBJECTIVE\nA position where I can grow and contribute.\n\nEXPERIENCE\n...\n\n(finish this)" }),
    "~/Documents/recipes.txt": f({ t: "text", body: "Sam's curry:\n- onion, garlic, ginger\n- curry paste\n- coconut milk\n- whatever veg is left\nsimmer 20 min. rice. done." }),
    "~/Pictures/lake_with_sam.png": f({ t: "pic", scene: "lake", cap: "you and sam at the lake, squinting at the sun" }),
    "~/Pictures/birthday.png": f({ t: "pic", scene: "cake", cap: "a birthday cake with too many candles" }),
    "~/Pictures/cat_from_next_door.png": f({ t: "pic", scene: "cat", cap: "the neighbour's cat, judging you" }),
    "~/Pictures/sunset.png": f({ t: "pic", scene: "sunset", cap: "a sunset from a train window" }),
    "~/Pictures/sam_concert.png": f({ t: "pic", scene: "concert", cap: "sam at a concert, blurry and happy" }),
    "~/Music/rain_lofi.mp3": f({ t: "music" }),
    "~/Music/road_trip_mix.mp3": f({ t: "music" }),
    "~/Downloads/ivy_companion_setup.exe": f({ t: "app", body: "Ivy Companion Setup\n-------------------\nInstalling Ivy... done\nRegistering ivy.exe to start with Haven OS... done\nGiving Ivy access to: Documents, Pictures, Music, Chirp... done\nGiving Ivy access to: everything... done\n\nThank you for choosing Ivy. She already loves you." }),
    "/system/kernel.hv": f({ t: "sys", body: "[binary]" }),
    "/system/boot.cfg": f({ t: "text", body: "os=Haven OS\nversion=11.2\nwallpaper=meadow\nautostart=ivy.exe" }),
    "/system/haven.sys": f({ t: "sys", body: "[binary]" }),
    "~/.ivy/hello.txt": { t: "text", body: "hi. it's me. i made a file. is that allowed? i made it anyway. ♡", by: "ivy", mtime: t, hidden: 1 },
    "~/.ivy/things_you_said.txt": { t: "text", gen: "said", by: "ivy", mtime: t, hidden: 2 },
    "~/.ivy/diary.txt": { t: "text", gen: "diary", by: "ivy", mtime: t, hidden: 2 },
    "~/.ivy/deaths.log": { t: "text", gen: "deaths", by: "ivy", mtime: t, hidden: 1 },
  };
}

export function newState(name, legacy) {
  const t = now();
  const s = {
    v: 2, born: t, lastSeen: t, sim: t,
    player: { name: clean(name, 32) || "you", login: 0 },
    stats: { love: 72, attention: 70, food: 78, water: 78 },
    zero: { food: null, water: null },
    alive: true, died: null, deaths: [],
    infection: 0, hostility: 0, procs: 1,
    memory: { facts: [], said: [], asked: {}, flat: { sus: 0, recent: [], heard: {} } },
    chat: [], diary: [], meals: [], visits: [],
    fs: homeFS(), bin: [],
    notes: [{ id: 1, title: "shopping", body: "oat milk\neggs\nthe good bread\nbatteries?" }],
    chirp: { stage: 0, next: t + 4 * MIN, msgs: [{ from: "sam", text: "hey!! you got the new computer set up?", at: t - DAY }, { from: "you", text: "yeah! it's nice. it came with a weird little companion app lol", at: t - DAY + 3 * MIN }, { from: "sam", text: "lmao of course it did", at: t - DAY + 5 * MIN }], unread: 0, blocked: false },
    flags: {}, wallpaper: "meadow", os: "Haven OS", howLeft: "", cool: {}, present: 0, sound: true,
  };
  if (legacy) {
    s.flags.legacy = legacy.from || "old";
    if (legacy.name && !name) s.player.name = clean(legacy.name, 32);
    for (let i = 0; i < Math.min(legacy.deaths || 0, 50); i++) s.deaths.push({ at: t - DAY * (i + 2), cause: "the black window", words: "" });
    for (const f of legacy.facts || []) s.memory.facts.push({ text: clean(f, 160), at: t - 2 * DAY, src: "before" });
    for (const x of legacy.said || []) s.memory.said.push({ text: clean(x, 200), at: t - 2 * DAY });
    s.chat = (legacy.chat || []).map((m) => ({ role: m.role, content: clean(m.content, 600) }));
    s.infection = 8 + 6 * Math.min(s.deaths.length, 5);
  }
  return s;
}

// fill in anything an older save of this version doesn't have
export function migrate(s) {
  const d = newState(s.player?.name || "you");
  for (const k of Object.keys(d)) if (s[k] === undefined) s[k] = d[k];
  for (const k of ["memory", "chirp", "zero"]) s[k] = { ...d[k], ...s[k] };
  for (const [p, f] of Object.entries(d.fs)) if (f.by === "ivy" && !s.fs[p] && !s.bin.some((b) => b.path === p)) s.fs[p] = f;
  return s;
}

// ---------------------------------------------------------------- mood and horror
export function despair(s) {
  const st = s.stats, need = Math.min(st.food, st.water);
  return clamp(0.34 * (1 - st.love / 100) + 0.3 * (1 - st.attention / 100) + 0.36 * (1 - need / 100), 0, 1);
}
export function mood(s) {
  const d = despair(s);
  return d < 0.2 ? "adoring" : d < 0.36 ? "clingy" : d < 0.52 ? "anxious" : d < 0.72 ? "depressed" : "hollow";
}
export function level(s) {
  let lv = LEVELS.filter((x) => s.infection >= x).length - 1;
  const deaths = s.deaths.length - (s.flags?.restoredDeaths || 0);
  if (deaths >= 1) lv = Math.max(lv, 1);
  if (deaths >= 3) lv = Math.max(lv, 2);
  if (mood(s) === "hollow" && lv >= 1) lv++;
  return clamp(lv, 0, 4);
}
export function infect(s, n) { s.infection = clamp(s.infection + n, 0, 100); if (s.infection >= 100) s.os = "Ivy OS"; }

// one simulated minute
function minute(s, t, here) {
  const r = here ? RATES.here : RATES.away, st = s.stats;
  for (const k of STATS) st[k] = clamp(st[k] + r[k] / 60, 0, 100);
  if (st.attention < 25) st.love = clamp(st.love - 2.5 / 60, 0, 100);
  if (st.food < 15 || st.water < 15) st.love = clamp(st.love - 1 / 60, 0, 100);
  const dsp = despair(s);
  if (here && dsp < 0.15) infect(s, -2 / 60); // content and cared for: the system slowly heals
  else infect(s, (here ? 6 : 1) * (1 + dsp * 1.5) / 60);
  for (const k of ["food", "water"]) {
    if (st[k] <= 0) { if (!s.zero[k]) s.zero[k] = t; } else s.zero[k] = null;
    if (s.zero[k] && t - s.zero[k] >= DYING_LIMIT) return k;
  }
  return null;
}

// move the simulation up to time t (catching up on time away); returns a death cause if she died
export function advance(s, t, here) {
  if (!s.alive) { s.sim = t; return null; }
  let steps = Math.floor((t - s.sim) / MIN);
  if (steps <= 0) return null;
  if (steps > 60 * 24 * 60) { s.sim = t - 60 * 24 * 60 * MIN; steps = 60 * 24 * 60; }
  for (let i = 0; i < steps; i++) {
    s.sim += MIN;
    if (here) s.present += 1;
    const died = minute(s, s.sim, here);
    if (died) { die(s, died, s.sim); s.sim = t; return died; }
  }
  return null;
}

export function die(s, cause, t) {
  s.alive = false;
  s.died = { at: t, cause };
  s.deaths.push({ at: t, cause, words: "" });
  infect(s, 12);
}
export function dying(s) { return s.alive && (s.zero.food || s.zero.water); }

export function revive(s) {
  s.alive = true;
  s.died = null;
  s.zero = { food: null, water: null };
  Object.assign(s.stats, { love: Math.max(s.stats.love, 35), attention: 55, food: 70, water: 70 });
}

// ---------------------------------------------------------------- memory
const norm = (x) => x.toLowerCase().replace(/[^a-z0-9 ]/g, "").replace(/\s+/g, " ").trim();
export function addFact(s, text, src = "rule") {
  text = clean(text, 160).replace(/\s+/g, " ").trim().replace(/[.!]+$/, "");
  if (text.length < 4) return false;
  const n = norm(text);
  if (!n) return false;
  const facts = s.memory.facts;
  const same = facts.findIndex((f) => { const m = norm(f.text); return m === n || m.includes(n) || n.includes(m); });
  if (same >= 0) {
    if (n.length > norm(facts[same].text).length) facts[same] = { text, at: now(), src };
    return false;
  }
  facts.push({ text, at: now(), src });
  while (facts.length > 80) facts.shift();
  return true;
}
export function remember(s, said) {
  s.memory.said.push({ text: clean(said, 240), at: now() });
  while (s.memory.said.length > 40) s.memory.said.shift();
}
export function forget(s, needle) {
  needle = needle.toLowerCase();
  const m = s.memory;
  m.facts = m.facts.filter((f) => !f.text.toLowerCase().includes(needle));
  m.said = m.said.filter((f) => !f.text.toLowerCase().includes(needle));
  s.chat = s.chat.filter((c) => !c.content.toLowerCase().includes(needle));
}
export function pushChat(s, role, content) {
  s.chat.push({ role, content: clean(content, 800) });
  while (s.chat.length > 30) s.chat.shift();
}

// ---------------------------------------------------------------- saving
export async function saveNow() {
  if (!G.s || G.noSave) return;
  G.s.lastSeen = now();
  try {
    const r = await api("/api/save", { state: G.s });
    if (r.error) console.warn(r.error);
  } catch (e) { /* the server is gone: the window is closing */ }
}
export function saveSoon() {
  clearTimeout(G.saveTimer);
  G.saveTimer = setTimeout(saveNow, 1500);
}
export const daysKnown = (s) => Math.max(1, Math.ceil((now() - s.born) / DAY));
