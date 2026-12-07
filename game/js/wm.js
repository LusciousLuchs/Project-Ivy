// Haven OS: windows, taskbar, start menu, notifications and dialogs.
import { el, clamp, rand, Sound, clock, sleep } from "./util.js";

export const ICONS = {
  ivy: `<svg viewBox="0 0 48 48"><defs><linearGradient id="gi" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ff9fc4"/><stop offset="1" stop-color="#e2558f"/></linearGradient></defs><rect x="4" y="4" width="40" height="40" rx="12" fill="url(#gi)"/><path d="M24 36 C10 27 12 15 19 15 C22 15 24 18 24 18 C24 18 26 15 29 15 C36 15 38 27 24 36Z" fill="#fff"/><path d="M30 10 c3 -4 8 -4 9 -1 c-3 2 -7 3 -9 1z" fill="#5fd39a"/></svg>`,
  files: `<svg viewBox="0 0 48 48"><path d="M5 12 h14 l4 4 h20 v22 a4 4 0 0 1 -4 4 h-30 a4 4 0 0 1 -4 -4z" fill="#f7c35f"/><path d="M5 18 h38 v20 a4 4 0 0 1 -4 4 h-30 a4 4 0 0 1 -4 -4z" fill="#ffd77f"/></svg>`,
  notes: `<svg viewBox="0 0 48 48"><rect x="9" y="5" width="30" height="38" rx="5" fill="#fff6a8" stroke="#e3cf5a" stroke-width="2"/><path d="M15 16h18M15 23h18M15 30h12" stroke="#c4a93b" stroke-width="2.5" stroke-linecap="round"/></svg>`,
  chirp: `<svg viewBox="0 0 48 48"><rect x="4" y="4" width="40" height="40" rx="12" fill="#6cc4ff"/><path d="M13 15 h22 a4 4 0 0 1 4 4 v9 a4 4 0 0 1 -4 4 h-12 l-7 6 v-6 h-3 a4 4 0 0 1 -4 -4 v-9 a4 4 0 0 1 4 -4z" fill="#fff"/></svg>`,
  term: `<svg viewBox="0 0 48 48"><rect x="4" y="7" width="40" height="34" rx="7" fill="#2a2438"/><path d="M12 18 l7 6 -7 6" fill="none" stroke="#9cf5c0" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/><path d="M23 31 h12" stroke="#9cf5c0" stroke-width="3" stroke-linecap="round"/></svg>`,
  task: `<svg viewBox="0 0 48 48"><rect x="4" y="6" width="40" height="36" rx="8" fill="#b6a4f2"/><path d="M10 30 l7 -8 6 5 8 -11 7 6" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/></svg>`,
  settings: `<svg viewBox="0 0 48 48"><circle cx="24" cy="24" r="17" fill="#9fb3c8"/><circle cx="24" cy="24" r="7" fill="#fff"/><g stroke="#9fb3c8" stroke-width="7" stroke-linecap="round"><path d="M24 3v6M24 39v6M3 24h6M39 24h6M9 9l4 4M35 35l4 4M39 9l-4 4M13 35l-4 4"/></g></svg>`,
  bin: `<svg viewBox="0 0 48 48"><path d="M11 14 h26 l-2 26 a3 3 0 0 1 -3 3 h-16 a3 3 0 0 1 -3 -3z" fill="#cfe3f2" stroke="#8fb3cf" stroke-width="2"/><rect x="8" y="9" width="32" height="5" rx="2" fill="#8fb3cf"/><path d="M19 20v17M24 20v17M29 20v17" stroke="#8fb3cf" stroke-width="2"/></svg>`,
  kitchen: `<svg viewBox="0 0 48 48"><circle cx="24" cy="27" r="16" fill="#fff" stroke="#f0a3b5" stroke-width="3"/><circle cx="24" cy="27" r="9" fill="#ffe1a8"/><path d="M10 8 v12 M14 8 v12 M18 8 v12 M14 20 v6" stroke="#b9a2d8" stroke-width="2.5" stroke-linecap="round"/></svg>`,
  file: `<svg viewBox="0 0 48 48"><path d="M11 4 h18 l10 10 v28 a2 2 0 0 1 -2 2 h-26 a2 2 0 0 1 -2 -2 v-36 a2 2 0 0 1 2 -2z" fill="#fff" stroke="#b7c3d6" stroke-width="2"/><path d="M29 4 v10 h10" fill="#e6ecf5" stroke="#b7c3d6" stroke-width="2"/></svg>`,
  pic: `<svg viewBox="0 0 48 48"><rect x="5" y="8" width="38" height="32" rx="5" fill="#bfe6ff" stroke="#7fb8de" stroke-width="2"/><circle cx="33" cy="17" r="4" fill="#ffd66b"/><path d="M7 36 l11 -12 8 8 5 -5 10 9" fill="#69c38f"/></svg>`,
  music: `<svg viewBox="0 0 48 48"><rect x="5" y="5" width="38" height="38" rx="9" fill="#ffb8d6"/><path d="M20 32 V14 l13 -3 v18" fill="none" stroke="#fff" stroke-width="3"/><circle cx="17" cy="32" r="4" fill="#fff"/><circle cx="30" cy="29" r="4" fill="#fff"/></svg>`,
  app: `<svg viewBox="0 0 48 48"><rect x="6" y="6" width="36" height="36" rx="8" fill="#ffd1e3"/><path d="M24 34 C14 27 15 18 20 18 C22 18 24 20 24 20 C24 20 26 18 28 18 C33 18 34 27 24 34Z" fill="#e2558f"/></svg>`,
  sys: `<svg viewBox="0 0 48 48"><rect x="8" y="6" width="32" height="36" rx="5" fill="#d9d9e8"/><path d="M14 16h20M14 22h20M14 28h20M14 34h10" stroke="#9b9bb4" stroke-width="2.5"/></svg>`,
  folder: null,
  power: `<svg viewBox="0 0 24 24"><path d="M12 3v8" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/><path d="M6.3 7a8 8 0 1 0 11.4 0" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/></svg>`,
  start: `<svg viewBox="0 0 24 24"><path d="M12 20 C3 14 4 6 8.5 6 C10.5 6 12 8 12 8 C12 8 13.5 6 15.5 6 C20 6 21 14 12 20Z" fill="currentColor"/></svg>`,
};
ICONS.folder = ICONS.files;

export class WM {
  constructor() {
    this.root = document.getElementById("windows");
    this.bar = document.getElementById("task-apps");
    this.wins = new Map();
    this.z = 10;
    this.seq = 0;
    this.locked = false; // dialogs block everything
  }
  list() { return [...this.wins.values()]; }
  find(app) { return this.list().find((w) => w.app === app); }

  open(o) {
    if (o.single !== false && o.app) {
      const ex = this.find(o.app);
      if (ex) { this.restore(ex); this.focus(ex); return ex; }
    }
    const id = ++this.seq;
    const W = this.root.clientWidth, H = this.root.clientHeight;
    const w = Math.min(o.w || 640, W - 20), h = Math.min(o.h || 440, H - 20);
    const x = o.x ?? clamp((W - w) / 2 + rand(-80, 80), 6, W - w - 6);
    const y = o.y ?? clamp((H - h) / 2 + rand(-60, 40), 6, H - h - 6);
    const win = { id, app: o.app, title: o.title, ivy: !!o.ivy, onClose: o.onClose, noClose: !!o.noClose };
    const bClose = el("button", { class: "wb close", title: "Close" });
    const bMin = el("button", { class: "wb min", title: "Minimise" });
    const bMax = el("button", { class: "wb max", title: "Maximise" });
    const titleEl = el("span", { class: "wt" }, o.title);
    const bar = el("div", { class: "titlebar" }, el("span", { class: "wi", html: ICONS[o.icon || o.app] || ICONS.app }), titleEl, el("div", { class: "wbs" }, bMin, bMax, bClose));
    const body = el("div", { class: "wbody" });
    const node = el("div", { class: `win ${o.cls || ""}`, style: `left:${x}px;top:${y}px;width:${w}px;height:${h}px` }, bar, body);
    win.node = node; win.body = body; win.titleEl = titleEl; win.bClose = bClose;
    this.root.append(node);
    node.addEventListener("pointerdown", () => this.focus(win), true);
    bClose.onclick = (e) => { e.stopPropagation(); Sound.click(); this.tryClose(win); };
    bMin.onclick = (e) => { e.stopPropagation(); Sound.click(); this.minimise(win); };
    bMax.onclick = (e) => { e.stopPropagation(); Sound.click(); node.classList.toggle("maxed"); o.onResize?.(); };
    bar.addEventListener("dblclick", () => { node.classList.toggle("maxed"); o.onResize?.(); });
    bClose.addEventListener("pointerenter", () => { if (win.flee) this.flee(win); });
    this.drag(win, bar);
    if (o.resizable !== false) {
      const grip = el("div", { class: "grip" });
      node.append(grip);
      this.resizeGrip(win, grip, o.onResize);
    }
    win.task = el("button", { class: "task", onclick: () => { Sound.click(); if (win.min || this.top !== win) { this.restore(win); this.focus(win); } else this.minimise(win); } },
      el("span", { class: "wi", html: ICONS[o.icon || o.app] || ICONS.app }), el("span", {}, o.title));
    this.bar.append(win.task);
    this.wins.set(id, win);
    node.classList.add("opening");
    setTimeout(() => node.classList.remove("opening"), 260);
    this.focus(win);
    o.content?.(body, win);
    return win;
  }
  setTitle(win, t) { win.title = t; win.titleEl.textContent = t; win.task.lastChild.textContent = t; }
  focus(win) {
    if (!win || !this.wins.has(win.id)) return;
    win.node.style.zIndex = ++this.z;
    for (const w of this.wins.values()) { w.node.classList.toggle("focused", w === win); w.task.classList.toggle("active", w === win); }
    this.top = win;
  }
  async tryClose(win) {
    if (win.noClose) { this.shake(win); win.onBlocked?.(); return; }
    if (win.beforeClose && (await win.beforeClose()) === false) return;
    this.close(win);
  }
  close(win) {
    if (!this.wins.has(win.id)) return;
    this.wins.delete(win.id);
    win.node.classList.add("closing");
    win.task.remove();
    setTimeout(() => win.node.remove(), 180);
    win.onClose?.(win);
  }
  minimise(win) { win.min = true; win.node.classList.add("minimised"); win.task.classList.remove("active"); }
  restore(win) { win.min = false; win.node.classList.remove("minimised"); }
  shake(win) {
    win.node.classList.remove("shake"); void win.node.offsetWidth; win.node.classList.add("shake");
    setTimeout(() => win.node.classList.remove("shake"), 500);
  }
  moveTo(win, x, y, ms = 600) {
    win.node.style.transition = `left ${ms}ms cubic-bezier(.5,0,.2,1), top ${ms}ms cubic-bezier(.5,0,.2,1)`;
    win.node.style.left = `${x}px`; win.node.style.top = `${y}px`;
    setTimeout(() => (win.node.style.transition = ""), ms + 20);
  }
  flee(win) {
    const W = this.root.clientWidth, H = this.root.clientHeight, r = win.node.getBoundingClientRect();
    this.moveTo(win, clamp(rand(0, W - r.width), 0, W - r.width), clamp(rand(0, H - r.height), 0, H - r.height), 260);
    win.fled = (win.fled || 0) + 1;
    if (win.fled >= 4) win.flee = false;
  }
  drag(win, bar) {
    bar.addEventListener("pointerdown", (e) => {
      if (e.target.closest(".wbs") || win.node.classList.contains("maxed")) return;
      const sx = e.clientX, sy = e.clientY, ox = win.node.offsetLeft, oy = win.node.offsetTop;
      const W = this.root.clientWidth, H = this.root.clientHeight;
      const mv = (ev) => {
        win.node.style.left = `${clamp(ox + ev.clientX - sx, -win.node.offsetWidth + 80, W - 80)}px`;
        win.node.style.top = `${clamp(oy + ev.clientY - sy, 0, H - 30)}px`;
      };
      const up = () => { removeEventListener("pointermove", mv); removeEventListener("pointerup", up); };
      addEventListener("pointermove", mv); addEventListener("pointerup", up);
    });
  }
  resizeGrip(win, grip, cb) {
    grip.addEventListener("pointerdown", (e) => {
      e.stopPropagation();
      const sx = e.clientX, sy = e.clientY, ow = win.node.offsetWidth, oh = win.node.offsetHeight;
      const mv = (ev) => { win.node.style.width = `${Math.max(300, ow + ev.clientX - sx)}px`; win.node.style.height = `${Math.max(200, oh + ev.clientY - sy)}px`; cb?.(); };
      const up = () => { removeEventListener("pointermove", mv); removeEventListener("pointerup", up); };
      addEventListener("pointermove", mv); addEventListener("pointerup", up);
    });
  }
  closeAll() { for (const w of this.list()) this.close(w); }
}

// ---------------------------------------------------------------- notifications and dialogs
export function toast(title, text, opt = {}) {
  const box = document.getElementById("toasts");
  const t = el("div", { class: `toast ${opt.cls || ""}`, onclick: () => { opt.onclick?.(); t.remove(); } },
    el("span", { class: "ti", html: ICONS[opt.icon || "ivy"] }), el("div", {}, el("b", {}, title), el("p", {}, text)));
  box.append(t);
  opt.quiet || Sound.chime();
  setTimeout(() => { t.classList.add("out"); setTimeout(() => t.remove(), 400); }, opt.ms || 6500);
  while (box.children.length > 4) box.firstChild.remove();
  return t;
}

export function dialog(title, text, buttons = ["OK"], opt = {}) {
  return new Promise((res) => {
    const back = el("div", { class: `modal ${opt.cls || ""}` });
    const input = opt.input ? el("input", { class: "field", placeholder: opt.input, maxlength: opt.max || 60 }) : null;
    const box = el("div", { class: "dlg" },
      el("div", { class: "dlg-t" }, el("span", { class: "wi", html: ICONS[opt.icon || "ivy"] }), title),
      el("div", { class: "dlg-b" }, ...String(text).split("\n").map((p) => el("p", {}, p)), input),
      el("div", { class: "dlg-f" }, ...buttons.map((b, i) => el("button", { class: `btn ${i === buttons.length - 1 ? "primary" : ""}`, onclick: () => { Sound.click(); back.remove(); res(input ? { i, value: input.value } : i); } }, b))));
    back.append(box);
    document.getElementById("modals").append(back);
    (input || box.querySelector(".btn.primary"))?.focus();
    if (input) input.addEventListener("keydown", (e) => { if (e.key === "Enter") box.querySelector(".btn.primary").click(); });
  });
}

// a second cursor that isn't yours
export async function phantom(target, onArrive) {
  const c = document.getElementById("phantom");
  const r = target.getBoundingClientRect();
  c.style.transition = "none";
  c.style.left = `${rand(0, innerWidth)}px`; c.style.top = `${innerHeight + 20}px`;
  c.classList.add("on");
  await sleep(50);
  c.style.transition = "left 1.6s cubic-bezier(.4,0,.2,1), top 1.6s cubic-bezier(.4,0,.2,1)";
  c.style.left = `${r.left + r.width / 2}px`; c.style.top = `${r.top + r.height / 2}px`;
  await sleep(1800);
  c.classList.add("press"); Sound.click(); await sleep(120); c.classList.remove("press"); await sleep(120);
  c.classList.add("press"); Sound.click(); await sleep(120); c.classList.remove("press");
  onArrive?.();
  await sleep(700);
  c.style.top = `${innerHeight + 30}px`;
  await sleep(1600);
  c.classList.remove("on");
}

export function startClock(fn) {
  const tick = () => { document.getElementById("clock").textContent = clock(); fn?.(); };
  tick(); setInterval(tick, 10000);
}
