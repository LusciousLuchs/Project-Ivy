// What Ivy does to the pretend computer, more and more as the infection grows.
import { G, level, despair, infect, saveSoon } from "./state.js";
import { el, pick, chance, rand, randi, sleep, Sound, fill, now, MIN, shuffle } from "./util.js";
import { toast, dialog, phantom } from "./wm.js";
import { Voice, openIvy, openDiary } from "./ivyapp.js";
import { ivyTerminal, refreshFiles, openFile } from "./apps.js";
import { Ivy } from "./art.js";
import * as L from "./lines.js";
import * as M from "./mind.js";

const EVENTS = [
  { k: "terminal", lv: 1, w: 3, cd: 4, run: () => ivyTerminal() },
  { k: "hello", lv: 1, w: 2, once: 1, run: () => toast("Files", "ivy.exe created a folder in your home: .ivy", { icon: "files", onclick: () => openFile("~/.ivy/hello.txt") }) },
  { k: "note", lv: 1, w: 1, cd: 12, ok: () => G.s.notes.some((n) => n.body && !n.ivy), run: noteComment },
  { k: "move", lv: 2, w: 1, cd: 4, ok: () => G.wm.list().some((w) => !w.ivy && !w.min), run: moveWindow },
  { k: "rename", lv: 2, w: 2, cd: 9, run: renameFile },
  { k: "deface", lv: 2, w: 2, cd: 6, ok: () => sam().some(([, f]) => !f.defaced), run: deface },
  { k: "phantom", lv: 2, w: 2, cd: 7, run: phantomCursor },
  { k: "box", lv: 2, w: 1, cd: 10, run: async () => { const [t, b] = pick(L.BOX); G.busy++; await dialog(G.s.os, fill(t, M.ctx()), b, { icon: "ivy" }); G.busy--; Voice.say(pick(["good.", "i knew you'd say that.", "thank you."]), "smile"); } },
  { k: "glitch", lv: 3, w: 2, cd: 2, run: () => glitch(700) },
  { k: "whisper", lv: 3, w: 3, cd: 1, run: whisper },
  { k: "swarm", lv: 3, w: 1, cd: 12, run: swarm },
  { k: "procs", lv: 3, w: 1, cd: 5, run: () => { G.s.procs = Math.min(G.s.procs + randi(2, 5), 60); toast("Haven OS", `Memory is almost full. ivy.exe is running ${G.s.procs} times.`, { icon: "task" }); } },
  { k: "icons", lv: 3, w: 1, cd: 8, ok: () => takeable().length > 0, run: takeIcon },
  { k: "wallpaper", lv: 3, w: 2, once: 1, run: () => { G.s.wallpaper = "her"; G.applyLook(); toast("Haven OS", "ivy.exe changed your wallpaper.", { icon: "settings" }); Voice.say("do you like it? now i'm behind everything.", "yandere"); } },
  { k: "samgone", lv: 3, w: 2, once: 1, run: samGone },
  { k: "eyes", lv: 4, w: 1, cd: 6, run: eyes },
  { k: "bsod", lv: 4, w: 0.6, cd: 25, run: () => bsod(pick(L.BSOD), 5200) },
  { k: "eyes3", lv: 3, w: 0.4, cd: 20, run: eyes },
];

export function startHorror() {
  setInterval(() => { try { step(); } catch (e) { console.error(e); } }, 5000);
}
function step() {
  const s = G.s;
  if (!s || G.mode !== "desktop" || G.busy || !s.alive || s.flags.uninstalled || document.hidden) return;
  const lv = level(s);
  if (!lv) return;
  const p = [0, 0.016, 0.028, 0.045, 0.07][lv] * (1 + despair(s));
  if (!chance(p)) return;
  const t = now(), cool = (s.flags.horror ||= {});
  const ready = EVENTS.filter((e) => e.lv <= lv && (!e.ok || e.ok()) && (e.once ? !cool[e.k] : !cool[e.k] || t - cool[e.k] > e.cd * MIN));
  if (!ready.length) return;
  let r = Math.random() * ready.reduce((a, e) => a + e.w, 0);
  const ev = ready.find((e) => (r -= e.w) < 0) || ready[0];
  cool[ev.k] = t;
  ev.run();
  saveSoon();
}
export function trigger(k) { const e = EVENTS.find((x) => x.k === k); if (e) { (G.s.flags.horror ||= {})[k] = now(); e.run(); } }

const sam = () => Object.entries(G.s.fs).filter(([p, f]) => f.t === "pic" && /sam/.test(p));

function noteComment() {
  const n = pick(G.s.notes.filter((x) => x.body && !x.ivy));
  n.body += `\n\n${pick(L.NOTE_COMMENTS)}`;
  n.ivy = true;
  G.notesRender?.();
  toast("Notes", `"${n.title || "untitled"}" was edited by ivy.exe`, { icon: "notes" });
}
function moveWindow() {
  const w = pick(G.wm.list().filter((x) => !x.ivy && !x.min));
  const W = innerWidth, H = innerHeight - 60, r = w.node.getBoundingClientRect();
  G.wm.moveTo(w, rand(0, Math.max(1, W - r.width)), rand(0, Math.max(1, H - r.height)), 2500);
}
function renameFile() {
  const fs = G.s.fs;
  const mine = Object.keys(fs).filter((p) => fs[p].by === "you" && /^~\/(Documents|Pictures|Music)\//.test(p));
  if (!mine.length) return;
  const p = pick(mine), dir = p.slice(0, p.lastIndexOf("/")), ext = p.slice(p.lastIndexOf("."));
  const name = pick(["ivy_was_here", "ivy", "ours", `${M.ctx().user}_belongs_to_ivy`, "look_at_me", "dont_leave"]);
  let np = `${dir}/${name}${ext}`, i = 2;
  while (fs[np]) np = `${dir}/${name}_${i++}${ext}`;
  fs[np] = { ...fs[p], mtime: now(), renamed: p.split("/").pop() };
  delete fs[p];
  refreshFiles();
  toast("Files", `${p.split("/").pop()} was renamed by ivy.exe`, { icon: "files" });
}
function deface() {
  const [p, f] = pick(sam().filter(([, x]) => !x.defaced));
  f.defaced = true; f.mtime = now();
  refreshFiles();
  toast("Files", `${p.split("/").pop()} was edited by ivy.exe`, { icon: "pic", onclick: () => openFile(p) });
  setTimeout(() => Voice.say(pick(["i fixed one of your pictures.", "there was someone in your photo who didn't belong.", "i made the lake picture better."]), "yandere"), 2500);
}
function samGone() {
  const fs = G.s.fs;
  for (const [p, f] of sam()) { delete fs[p]; G.s.bin.push({ path: p, file: f, by: "ivy", at: now() }); }
  refreshFiles();
  toast("Recycle Bin", "ivy.exe deleted 2 items.", { icon: "bin" });
  Voice.say("i cleaned up your pictures. you don't need to see sam anymore.", "yandere");
}
async function phantomCursor() {
  const icon = document.querySelector('[data-icon="ivy"]') || document.querySelector(".d-icon");
  if (!icon) return;
  G.busy++;
  await phantom(icon, () => { if (!G.wm.find("ivy")) openIvy(); else openDiary(); });
  G.busy--;
  Voice.say(pick(["that wasn't you, was it?", "i opened it for you.", "my cursor. not yours."]), "smile");
}
export async function glitch(ms = 600) {
  document.body.classList.add("glitching");
  Sound.glitch(ms / 1000);
  await sleep(ms);
  document.body.classList.remove("glitching");
}
function whisper() {
  const box = document.getElementById("whispers");
  const w = el("div", { class: "whisper", style: `left:${rand(5, 80)}%;top:${rand(5, 80)}%;font-size:${rand(14, 46)}px;transform:rotate(${rand(-12, 12)}deg)` }, fill(pick(L.WALL_WORDS), M.ctx()));
  box.append(w);
  setTimeout(() => w.classList.add("on"), 50);
  setTimeout(() => { w.classList.remove("on"); setTimeout(() => w.remove(), 4000); }, randi(5000, 12000));
}
async function swarm() {
  G.busy++;
  const n = randi(3, 6);
  for (let i = 0; i < n; i++) { ivyTerminal(); await sleep(randi(400, 1100)); }
  infect(G.s, 2);
  G.busy--;
}
const takeable = () => [...document.querySelectorAll(".d-icon")].filter((i) => !i.classList.contains("taken") && i.dataset.icon !== "ivy");
function takeIcon() {
  const i = pick(takeable());
  (G.s.flags.taken ||= []).push(i.dataset.icon);
  G.applyIcons();
  Voice.say(pick(["that one's mine now.", "i moved in there.", "do you like the new icon?"]), "smile");
}
export async function eyes() {
  if (G.busy) return;
  G.busy++;
  const layer = document.getElementById("eyes");
  layer.innerHTML = "";
  const host = el("div", { class: "eyes-host ivy-red" });
  layer.append(host);
  const iv = new Ivy(host, { frame: "eyes" });
  iv.set(pick(["stare", "yandere"]));
  layer.classList.add("on");
  Sound.heartbeat();
  const txt = el("div", { class: "eyes-text" });
  layer.append(txt);
  await sleep(900);
  txt.textContent = fill(pick(["i see the cursor", "{name}", "look at me", "don't blink", "stay", "i'm right here"]), M.ctx());
  await sleep(1400);
  layer.classList.remove("on");
  await sleep(500);
  layer.innerHTML = "";
  G.busy--;
}
export async function bsod([code, hex], ms = 5000, sub = "") {
  G.busy++;
  const b = document.getElementById("bsod");
  b.innerHTML = "";
  const pct = el("p", {}, "0% complete");
  b.append(el("div", { class: "bs-in" }, el("div", { class: "bs-face" }, ":("), el("p", {}, `${G.s.os} ran into a problem and needs to restart. ${sub || "We're just collecting some error info, and then we'll restart for you."}`),
    pct, el("p", { class: "small" }, `Stop code: ${code} (${hex})`), el("p", { class: "small dim" }, "If you call a support person, tell them she's fine. She's always fine.")));
  b.classList.add("on");
  Sound.error();
  const steps = 8;
  for (let i = 1; i <= steps; i++) { await sleep(ms / steps); pct.textContent = `${Math.min(100, Math.round((i / steps) * 100 + rand(-6, 0)))}% complete`; }
  b.classList.remove("on");
  G.busy--;
}
