// Small helpers shared by everything.
export const rand = (a, b) => a + Math.random() * (b - a);
export const randi = (a, b) => Math.floor(rand(a, b + 1));
export const pick = (a) => a[Math.floor(Math.random() * a.length)];
export const chance = (p) => Math.random() < p;
export const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
export const now = () => Date.now();
export const MIN = 60e3, HOUR = 3600e3, DAY = 86400e3;

// {word} placeholders, filled in one pass: nothing the player types is ever run as code.
export function fill(t, ctx) {
  return String(t).replace(/\{(\w+)\}/g, (m, k) => (ctx[k] != null && ctx[k] !== "" ? String(ctx[k]) : m));
}
export function usable(t, ctx) {
  for (const m of String(t).matchAll(/\{(\w+)\}/g)) if (ctx[m[1]] == null || ctx[m[1]] === "") return false;
  return true;
}
// pick a line whose placeholders can all be filled
export function line(pool, ctx) {
  const ok = pool.filter((t) => usable(t, ctx));
  return ok.length ? fill(pick(ok), ctx) : null;
}
export const cap = (s) => (s ? s[0].toUpperCase() + s.slice(1) : s);
export function esc(s) {
  return String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}
// strip control characters (and bidi tricks) from anything shown or stored
export function clean(s, n = 600) {
  return String(s ?? "").replace(/[\u0000-\u0008\u000b-\u001f\u007f-\u009f​-‏‪-‮⁦-⁩]/g, "").slice(0, n);
}
export function el(tag, attrs = {}, ...kids) {
  const e = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v == null || v === false) continue;
    if (k === "class") e.className = v;
    else if (k === "style") e.style.cssText = v;
    else if (k === "html") e.innerHTML = v;
    else if (k.startsWith("on")) e.addEventListener(k.slice(2), v);
    else e.setAttribute(k, v === true ? "" : v);
  }
  for (const k of kids.flat()) if (k != null && k !== false) e.append(k.nodeType ? k : document.createTextNode(k));
  return e;
}
export function ago(ms) {
  const m = Math.round(ms / MIN);
  if (m < 1) return "a few seconds";
  if (m < 60) return m === 1 ? "a minute" : `${m} minutes`;
  const h = Math.round(ms / HOUR);
  if (h < 24) return h === 1 ? "an hour" : `${h} hours`;
  const d = Math.round(ms / DAY);
  return d === 1 ? "a day" : `${d} days`;
}
export function clock(t = now()) {
  return new Date(t).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
}
export function dayPart(t = now()) {
  const h = new Date(t).getHours();
  return h < 5 ? "night" : h < 12 ? "morning" : h < 17 ? "afternoon" : h < 22 ? "evening" : "night";
}
export function shuffle(a) {
  a = a.slice();
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}

// ---------------------------------------------------------------- sound (all synthesised)
export const Sound = {
  ctx: null, on: true, drone: null, dark: 0,
  init() {
    if (this.ctx) return;
    try { this.ctx = new (window.AudioContext || window.webkitAudioContext)(); } catch { this.ctx = null; }
  },
  _tone(freq, dur, type = "square", vol = 0.04, slide = 0) {
    if (!this.on || !this.ctx) return;
    const c = this.ctx, t = c.currentTime;
    const o = c.createOscillator(), g = c.createGain();
    o.type = type; o.frequency.setValueAtTime(freq, t);
    if (slide) o.frequency.exponentialRampToValueAtTime(Math.max(30, freq + slide), t + dur);
    g.gain.setValueAtTime(vol, t); g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g).connect(c.destination); o.start(t); o.stop(t + dur + 0.02);
  },
  blip(ch) {
    if (!/[a-z0-9]/i.test(ch)) return;
    const d = this.dark;
    const base = 610 - d * 95 + (ch.toLowerCase().charCodeAt(0) % 7) * 18;
    this._tone(base * rand(0.96, 1.04), 0.045, d >= 3 ? "sawtooth" : "triangle", 0.05, d >= 3 ? -rand(50, 200) : 0);
  },
  click() { this._tone(900, 0.03, "square", 0.025); },
  pop() { this._tone(520, 0.08, "sine", 0.06, 340); },
  chime() { this._tone(880, 0.18, "sine", 0.05); setTimeout(() => this._tone(1320, 0.25, "sine", 0.04), 110); },
  error() { this._tone(180, 0.22, "square", 0.05); setTimeout(() => this._tone(140, 0.3, "square", 0.05), 160); },
  key() { this._tone(rand(1800, 2400), 0.012, "square", 0.012); },
  glitch(len = 0.35) {
    if (!this.on || !this.ctx) return;
    const c = this.ctx, n = Math.floor(c.sampleRate * len), b = c.createBuffer(1, n, c.sampleRate), d = b.getChannelData(0);
    let hold = 0, v = 0;
    for (let i = 0; i < n; i++) { if (hold-- <= 0) { v = Math.random() * 2 - 1; hold = randi(20, 400); } d[i] = v * (1 - i / n); }
    const s = c.createBufferSource(), g = c.createGain(); g.gain.value = 0.09;
    s.buffer = b; s.connect(g).connect(c.destination); s.start();
  },
  heartbeat() { this._tone(60, 0.18, "sine", 0.25, -20); setTimeout(() => this._tone(55, 0.2, "sine", 0.2, -20), 230); },
  setDrone(level) {
    if (!this.ctx) return;
    const want = this.on && level >= 3;
    if (!want && this.drone) { const d = this.drone; this.drone = null; d.g.gain.setTargetAtTime(0, this.ctx.currentTime, 0.8); setTimeout(() => d.os.forEach((o) => o.stop()), 4000); }
    if (want && !this.drone) {
      const c = this.ctx, g = c.createGain(); g.gain.value = 0; g.connect(c.destination);
      const os = [55, 55.7, 82.4].map((f) => { const o = c.createOscillator(); o.type = "sine"; o.frequency.value = f; o.connect(g); o.start(); return o; });
      g.gain.setTargetAtTime(level >= 4 ? 0.05 : 0.03, c.currentTime, 2);
      this.drone = { g, os };
    }
  },
};
