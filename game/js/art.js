// Ivy's portrait: the character sheet's drawings (game/art, cut out by
// tools/cut_art.py), one picture per expression, framed per use.

// Where her eyes are in each picture (fractions of its width and height) and
// how far apart they are (fraction of the width).
const PICS = {
  portrait: [0.61, 0.50, 0.26], affectionate: [0.55, 0.47, 0.30], playful: [0.54, 0.47, 0.42],
  happy: [0.46, 0.45, 0.32], curious: [0.57, 0.51, 0.34], surprised: [0.57, 0.45, 0.36],
  anxious: [0.50, 0.52, 0.34], jealous: [0.53, 0.52, 0.30], angry: [0.49, 0.48, 0.32],
  hurt: [0.55, 0.50, 0.30], depressed: [0.53, 0.53, 0.26], emotionless: [0.45, 0.39, 0.30],
  unsettling: [0.50, 0.41, 0.30],
};

// Each expression the game asks for, and the drawing that shows it.
export const EXPRESSIONS = {
  neutral: "portrait", smile: "portrait",
  affectionate: "affectionate", love: "affectionate", shy: "affectionate",
  playful: "playful", happy: "happy", curious: "curious", surprised: "surprised",
  anxious: "anxious", worried: "anxious", jealous: "jealous", pout: "jealous", angry: "angry",
  hurt: "hurt", sad: "hurt", teary: "hurt", cry: "hurt",
  depressed: "depressed", hollow: "depressed", sleepy: "depressed", dead: "depressed",
  emotionless: "emotionless", stare: "emotionless",
  unsettling: "unsettling", yandere: "unsettling", grin: "unsettling",
};

// Frames: "bust" (the whole picture, standing on the bottom edge), "face"
// (zoomed on her face, filling the box), "eyes" (only her eyes), "peek"
// (the mascot: her head, a little loose).
const ZOOM = { face: 1.9, peek: 1.35, eyes: 0.3 };

const loaded = new Map();
function picture(name) {
  if (!loaded.has(name)) {
    const img = new Image();
    img.src = `art/${name}.png`;
    loaded.set(name, img);
  }
  return loaded.get(name);
}
// start fetching them all so a change of face never blinks
export function preloadArt() { for (const n of Object.keys(PICS)) picture(n); }

export class Ivy {
  constructor(host, opt = {}) {
    this.host = host;
    this.frame = opt.frame || "bust";
    this.svg = document.createElement("div"); // named svg for older callers
    this.svg.className = `ivy-pic f-${this.frame}`;
    this.layers = [document.createElement("img"), document.createElement("img")];
    for (const l of this.layers) { l.alt = ""; l.draggable = false; this.svg.append(l); }
    this.front = 0;
    host.innerHTML = "";
    host.append(this.svg);
    this.expr = "";
    this.cur = "";
    this.talking = false;
    this._ro = new ResizeObserver(() => this._place());
    this._ro.observe(this.svg);
    this.set("neutral");
  }
  set(name) {
    const pic = EXPRESSIONS[name] || "portrait";
    this.expr = EXPRESSIONS[name] ? name : "neutral";
    this.svg.classList.toggle("dead", this.expr === "dead");
    this.svg.classList.toggle("wet", ["teary", "cry"].includes(this.expr));
    if (pic === this.cur) return;
    this.cur = pic;
    const img = picture(pic);
    const show = () => {
      if (this.cur !== pic) return;
      const old = this.layers[this.front];
      const nu = this.layers[1 - this.front];
      nu.src = img.src;
      this._size = [img.naturalWidth, img.naturalHeight];
      this._place(nu);
      nu.classList.add("on");
      old.classList.remove("on");
      this.front = 1 - this.front;
    };
    if (img.complete && img.naturalWidth) show(); else img.addEventListener("load", show, { once: true });
  }
  talk(on) {
    this.talking = on;
    this.svg.classList.toggle("talking", !!on);
  }
  _place(only) {
    if (!this._size) return;
    const W = this.svg.clientWidth, H = this.svg.clientHeight;
    if (!W || !H) return;
    const [pw, ph] = this._size;
    const [fx, fy, span] = PICS[this.cur] || PICS.portrait;
    let s, x, y;
    if (this.frame === "bust") {
      s = Math.min(W / pw, H * 0.97 / ph);
      x = (W - pw * s) / 2;
      y = H - ph * s;
    } else {
      // the eyes a set share of the box's width apart, then kept covering the box
      const eyesWide = span * pw;
      s = this.frame === "eyes" ? W * ZOOM.eyes / eyesWide : Math.max(W / pw, H / ph) * ZOOM[this.frame] * (0.32 / span);
      s = Math.max(s, W / pw, H / ph);
      x = W / 2 - fx * pw * s;
      y = H * (this.frame === "eyes" ? 0.5 : 0.42) - fy * ph * s;
      x = Math.min(0, Math.max(W - pw * s, x));
      y = Math.min(0, Math.max(H - ph * s, y));
    }
    for (const l of only ? [only] : this.layers) {
      if (!only && !l.classList.contains("on")) continue;
      l.style.width = `${pw * s}px`;
      l.style.height = `${ph * s}px`;
      l.style.left = `${x}px`;
      l.style.top = `${y}px`;
    }
  }
}
