// Ivy's own window, her voice, the desktop mascot, the kitchen and her diary.
import { G, STATS, STAT_NAMES, mood, level, saveSoon, pushChat, remember, forget, daysKnown, infect, addFact } from "./state.js";
import { el, esc, pick, chance, clamp, sleep, Sound, fill, line, now, MIN, ago, clean } from "./util.js";
import { Ivy } from "./art.js";
import * as M from "./mind.js";
import * as F from "./flattery.js";
import * as L from "./lines.js";
import { toast, dialog } from "./wm.js";

// ---------------------------------------------------------------- her voice
export const Voice = {
  q: [], busy: false, portraits: new Set(), boxes: new Set(), log: [], faceTimer: 0,
  face(f) {
    for (const p of this.portraits) if (p.svg.isConnected) p.set(f); else this.portraits.delete(p);
    clearTimeout(this.faceTimer);
    this.faceTimer = setTimeout(() => this.face(M.moodFace()), 9000);
  },
  say(text, face, opt = {}) {
    if (!text) return Promise.resolve();
    return new Promise((res) => { this.q.push({ text, face, opt, res }); this.pump(); });
  },
  clear() { for (const x of this.q) x.res(); this.q = []; },
  async pump() {
    if (this.busy) return;
    this.busy = true;
    while (this.q.length) {
      const { text, face, opt, res } = this.q.shift();
      if (face) this.face(face);
      this.log.push({ who: "ivy", text });
      if (this.log.length > 200) this.log.shift();
      if (opt.chat !== false) pushChat(G.s, "assistant", text);
      const targets = [...this.boxes].filter((b) => b.isConnected && !b.closest(".minimised"));
      if (!targets.length) showMascot(true);
      const all = [...this.boxes].filter((b) => b.isConnected && !b.closest(".minimised"));
      if (!all.length && !opt.toast) { G.mascotSay?.(text); }
      for (const b of all) { b.textContent = ""; b.classList.add("typing"); }
      for (const p of this.portraits) p.talk(true);
      const speed = opt.speed || (level(G.s) >= 3 ? 34 : 26);
      for (let i = 0; i < text.length; i++) {
        const shown = text.slice(0, i + 1);
        for (const b of all) b.textContent = shown;
        G.mascotType?.(shown);
        if (i % 2 === 0) Sound.blip(text[i]);
        await sleep(/[.?!…]/.test(text[i]) ? speed * 6 : text[i] === "," ? speed * 3 : speed);
      }
      for (const p of this.portraits) p.talk(false);
      for (const b of all) b.classList.remove("typing");
      await sleep(opt.hold ?? 1100 + text.length * 30);
      res();
    }
    this.busy = false;
  },
};

// ---------------------------------------------------------------- the mascot in the corner
let mascot, mascotIvy, bubble, mascotHideT;
export function initMascot(openIvy) {
  mascot = document.getElementById("mascot");
  const host = el("div", { class: "m-face" });
  bubble = el("div", { class: "m-bubble" });
  mascot.append(bubble, host);
  mascotIvy = new Ivy(host, { frame: "peek" });
  Voice.portraits.add(mascotIvy);
  host.onclick = () => { Sound.pop(); openIvy(); };
  G.mascotSay = (t) => { showMascot(true); bubble.textContent = ""; bubble.classList.add("on"); clearTimeout(mascotHideT); mascotHideT = setTimeout(() => bubble.classList.remove("on"), 7000 + t.length * 40); };
  G.mascotType = (t) => { if (bubble.classList.contains("on")) bubble.textContent = t; };
}
export function showMascot(on) {
  if (!mascot) return;
  const ivyWin = G.wm.find("ivy");
  const want = on && (!ivyWin || ivyWin.min) && G.s.alive && !G.s.flags.uninstalled;
  mascot.classList.toggle("on", want);
  if (!want) bubble?.classList.remove("on");
}

// ---------------------------------------------------------------- Ivy's window
let bars = {}, moodEl, mindEl, stageEl;
export function openIvy() {
  const lv = level(G.s);
  if (G.s.flags.uninstalled) return toast("Haven OS", "Ivy Companion isn't installed.", { icon: "app" });
  const win = G.wm.open({
    app: "ivy", title: lv >= 4 ? "ivy ivy ivy ivy" : "Ivy ♡", icon: "ivy", w: 900, h: 620, cls: "ivywin",
    content: (body) => buildIvy(body),
    onClose: () => { Voice.boxes.clear(); showMascot(true); if (G.s.alive && G.mode === "desktop" && !G.s.flags.uninstalled) say(null, ["you closed my window. i'm still here though. down here.", "closing my window doesn't close me.", "i'll just wait down here, then.", "hi. still me."], level(G.s) >= 2 ? "stare" : "pout", { kind: null }); },
  });
  win.noClose = lv >= 4;
  win.flee = lv >= 2 && chance(0.5);
  win.onBlocked = () => Voice.say(pick(["no.", "you can't close me anymore.", "the x doesn't work on me now.", "stop trying."]), "yandere");
  showMascot(false);
  return win;
}

function buildIvy(body) {
  const s = G.s;
  const portrait = el("div", { class: "portrait" });
  const box = el("div", { class: "vn-text" });
  const input = el("input", { class: "talk-in", placeholder: `Say something to Ivy...`, maxlength: 400 });
  const send = el("button", { class: "btn primary", onclick: () => submit(input) }, "Send");
  input.addEventListener("keydown", (e) => {
    if (e.key === "Enter") return submit(input);
    possess(e, input);
  });
  stageEl = el("div", { class: "stage" }, el("div", { class: "room" }, el("div", { class: "room-window" }), el("div", { class: "room-shelf" })), portrait,
    el("div", { class: "vn" }, el("div", { class: "vn-name" }, "Ivy"), box, el("button", { class: "vn-log", title: "What she said", onclick: showLog }, "log")));
  const side = el("div", { class: "side" });
  moodEl = el("div", { class: "mood" });
  mindEl = el("div", { class: "mind" });
  side.append(el("div", { class: "nameplate" }, el("b", {}, "Ivy"), moodEl), mindEl);
  for (const k of STATS) {
    const fillEl = el("i");
    bars[k] = { fill: fillEl, num: el("span", { class: "num" }) };
    side.append(el("div", { class: `stat s-${k}` }, el("label", {}, STAT_NAMES[k], bars[k].num), el("div", { class: "bar" }, fillEl)));
  }
  const act = (label, fn, cls = "") => el("button", { class: `act ${cls}`, onclick: () => { Sound.click(); fn(); } }, label);
  side.append(el("div", { class: "acts" },
    act("Kitchen", openKitchen, "a-food"), act("Hold her hand", holdHand, "a-love"), act("Headpat", headpat, "a-love"),
    act("Spend time", spendTime, "a-time"), act("Ask her something", () => askMe(true), "a-talk"), act("Her diary", openDiary, "a-diary"),
    act("Say goodbye", sayGoodbye, "a-bye")));
  body.append(el("div", { class: "ivyapp" }, el("div", { class: "left" }, stageEl, el("div", { class: "talkbar" }, input, send)), side));
  const iv = new Ivy(portrait, { frame: "bust" });
  Voice.portraits.add(iv);
  Voice.boxes.add(box);
  iv.set(M.moodFace());
  box.textContent = Voice.log.length ? Voice.log[Voice.log.length - 1].text : "...";
  refreshIvy();
  setTimeout(() => input.focus(), 50);
}

export function refreshIvy() {
  const s = G.s;
  for (const k of STATS) {
    if (!bars[k]?.fill.isConnected) continue;
    const v = Math.round(s.stats[k]);
    bars[k].fill.style.width = `${v}%`;
    bars[k].fill.classList.toggle("low", v < 25);
    bars[k].num.textContent = v;
  }
  if (moodEl?.isConnected) {
    const lv = level(s);
    moodEl.textContent = s.alive ? mood(s) : "not responding";
    if (s.zero.food || s.zero.water) moodEl.textContent = "dying";
    mindEl.textContent = G.ai.on ? `mind: ${G.ai.model} (on this computer)` : `mind: simple${G.ai.error ? " — " + G.ai.error : ""}`;
    stageEl.dataset.lv = lv;
  }
}

// typing into her box at high horror: your words change under your fingers
function possess(e, input) {
  if (level(G.s) < 3 || e.key.length !== 1 || e.ctrlKey || e.metaKey) return;
  if (!input.dataset.possessed && (input.value.length !== 2 || !chance(0.35))) return;
  e.preventDefault();
  input.dataset.possessed = "1";
  const n = input.value.length - (input.dataset.start ? Number(input.dataset.start) : 0);
  if (!input.dataset.start) input.dataset.start = String(input.value.length);
  input.value += L.POSSESS[n % L.POSSESS.length];
  Sound.key();
}

export async function submit(input) {
  const s = G.s;
  const text = clean(input.value, 400).trim();
  if (!text || G.thinking) return;
  const possessed = !!input.dataset.possessed;
  delete input.dataset.possessed; delete input.dataset.start;
  input.value = "";
  Voice.log.push({ who: "you", text });
  pushChat(s, "user", text);
  remember(s, text);
  s.stats.attention = clamp(s.stats.attention + 5, 0, 100);
  s.stats.love = clamp(s.stats.love + 1.2, 0, 100);
  if (/\bsam\b/i.test(text)) infect(s, 1);
  saveSoon();
  if (possessed) return Voice.say(pick(L.POSSESSED), "yandere");
  // answering a question she asked
  const q = G.asked;
  // does she believe them?
  const judged = F.judge(s, text, q && now() - q.at < 10 * MIN ? q.q : null);
  F.record(s, judged, text);
  const stance = F.stance(judged);
  if (q && now() - q.at < 10 * MIN) {
    G.asked = null;
    let a = text.replace(/^(i think|probably|maybe|um+|uh+|well|hmm+|it'?s|my favou?rite \w+ is|i like|i love|i'd say)\s*,?\s*/i, "").replace(/[.!]+$/, "").trim();
    if (a.length > 1 && a.length < 100) {
      s.memory.asked[q.key] = a;
      addFact(s, fill(q.fact, { a: a.toLowerCase() }), "asked");
      if (!G.ai.on && !stance) return Voice.say(fill(pick(level(s) >= 3 ? L.ACK_DARK : L.ACK), { a }), level(s) >= 3 ? "stare" : "happy");
    }
  }
  M.learnRules(text);
  G.thinking = true;
  document.querySelectorAll(".vn-text").forEach((b) => b.classList.add("thinking"));
  const r = await M.reply(text, judged);
  G.thinking = false;
  document.querySelectorAll(".vn-text").forEach((b) => b.classList.remove("thinking"));
  await Voice.say(r.text, r.face);
  M.learnAI(text, judged.score).then((n) => { if (n) saveSoon(); });
  saveSoon();
}

export function askMe(now_ = false) {
  const s = G.s;
  const left = L.OPEN_QUESTIONS.filter((q) => !s.memory.asked[q.key]);
  if (!left.length) return Voice.say(pick(["i've asked you everything i could think of. tell me something new instead.", "no more questions. i know you now."]), "smile");
  const q = pick(left);
  G.asked = { ...q, at: Date.now() };
  return Voice.say(q.q, level(s) >= 3 ? "stare" : "neutral");
}

function showLog() {
  const items = Voice.log.slice(-60).map((x) => el("p", { class: x.who }, el("b", {}, x.who === "ivy" ? "Ivy" : G.s.player.name), " ", x.text));
  G.wm.open({ app: "ivylog", title: "Conversation", icon: "ivy", w: 460, h: 520, content: (b) => { b.append(el("div", { class: "log scroll" }, ...items)); b.firstChild.scrollTop = 1e9; } });
}

// ---------------------------------------------------------------- caring for her
const cooldown = (k, ms) => { const c = G.s.cool; const ok = !c[k] || now() - c[k] > ms; if (ok) c[k] = now(); return ok; };
const dark = () => level(G.s) >= 3;
function bump(k, v) { G.s.stats[k] = clamp(G.s.stats[k] + v, 0, 100); refreshIvy(); saveSoon(); }

function holdHand() {
  if (!G.s.alive) return;
  const fresh = cooldown("hand", 3 * MIN);
  G.s.flags.hands = (G.s.flags.hands || 0) + 1;
  bump("love", fresh ? 9 : 2); bump("attention", 4);
  Voice.say(pick(dark() ? L.REACT.hand.dark : fresh ? L.REACT.hand.normal : L.REACT.hand.tired), dark() ? "yandere" : "love");
}
function headpat() {
  if (!G.s.alive) return;
  const fresh = cooldown("pat", 2 * MIN);
  bump("love", fresh ? 5 : 1); bump("attention", 3);
  Voice.say(pick(dark() ? L.REACT.pat.dark : L.REACT.pat.normal), dark() ? "stare" : pick(["affectionate", "happy", "playful"]));
}
async function spendTime() {
  if (!G.s.alive || G.spending) return;
  const what = await dialog("Spend time with Ivy", "What do you want to do together?", ["Watch a movie", "Listen to music", "Just sit with her"]);
  G.spending = true;
  const mins = 1;
  Voice.say(pick(L.REACT.time.start), "happy");
  const scene = ["movie", "music", "sit"][what];
  stageEl?.classList.add(`together-${scene}`);
  for (let i = 0; i < 3; i++) {
    await sleep(9000);
    bump("attention", 7); bump("love", 2);
    if (i < 2) Voice.say(pick(L.REACT.time.during), dark() ? "stare" : pick(["love", "happy", "smile"]));
  }
  stageEl?.classList.remove(`together-${scene}`);
  G.spending = false;
  G.s.flags.spent = (G.s.flags.spent || 0) + 1;
  Voice.say(fill(pick(L.REACT.time.end), { mins: "few" }), "love");
}
async function sayGoodbye() {
  const lv = level(G.s);
  await Voice.say(line(L.GOODBYE[lv], M.ctx()), lv >= 3 ? "yandere" : lv >= 1 ? "sad" : "smile");
  G.s.howLeft = "goodbye";
  saveSoon();
  const r = await dialog("Haven OS", "Shut down the computer now?", ["Stay a bit", "Shut down"], { icon: "power" });
  if (r === 1) G.shutdown(true);
}

async function say(kind, pool, face, opt = {}) {
  const r = opt.kind === null ? { text: line(pool, M.ctx()), face } : await M.say(kind, pool, {}, face);
  return Voice.say(r.text, r.face);
}

// ---------------------------------------------------------------- the kitchen
export const PANTRY = ["rice", "eggs", "noodles", "bread", "cheese", "tomato", "onion", "garlic", "chicken", "tofu", "salmon", "potato", "carrot",
  "spinach", "mushrooms", "milk", "butter", "chocolate", "strawberries", "honey", "curry paste", "coconut milk", "a peach", "apple"];
const RECIPES = [
  [["curry paste", "coconut milk", "chicken"], "a chicken curry"], [["curry paste", "coconut milk"], "a curry"], [["eggs", "milk", "butter"], "a fluffy omelette"],
  [["bread", "eggs", "milk"], "french toast"], [["tomato", "onion", "garlic"], "tomato soup"], [["potato", "butter", "milk"], "mashed potatoes"],
  [["carrot", "potato", "onion"], "a little stew"], [["mushrooms", "garlic", "butter"], "garlic mushrooms"], [["rice", "eggs"], "egg fried rice"],
  [["noodles", "eggs"], "ramen with a soft egg"], [["bread", "cheese"], "a grilled cheese"], [["bread", "butter"], "buttered toast"],
  [["chicken", "rice"], "chicken rice"], [["salmon", "rice"], "salmon onigiri"], [["tofu", "noodles"], "tofu noodles"], [["rice", "tofu"], "a tofu rice bowl"],
  [["chocolate", "strawberries"], "chocolate strawberries"], [["strawberries", "milk"], "a strawberry milkshake"], [["chocolate", "milk"], "hot chocolate"],
  [["apple", "honey"], "honey apple slices"], [["spinach", "eggs"], "a spinach scramble"], [["a peach", "honey"], "honeyed peaches"],
  [["potato", "cheese"], "cheesy potatoes"], [["tomato", "cheese", "bread"], "a little pizza"],
];
const DRINKS = [["a glass of water", 38, 0, 0], ["green tea", 26, 0, 3], ["milk tea", 24, 6, 3], ["orange juice", 26, 5, 1], ["coffee", 18, 0, 4], ["hot chocolate", 18, 8, 4]];

export function craving() {
  const s = G.s, d = new Date().toDateString();
  if (s.flags.cravingDay !== d) { s.flags.cravingDay = d; s.flags.craving = pick(RECIPES)[1]; }
  return s.flags.craving;
}
export function dishFor(sel) {
  const best = RECIPES.filter(([ing]) => ing.every((x) => sel.includes(x))).sort((a, b) => b[0].length - a[0].length)[0];
  if (best) {
    const extra = sel.filter((x) => !best[0].includes(x));
    return { dish: extra.length ? `${best[1]} with ${extra.join(" and ")}` : best[1], recipe: !extra.length, base: best[1] };
  }
  if (sel.length === 1) return { dish: `a plate of ${sel[0]}`, recipe: false };
  return { dish: `${sel.slice(0, -1).join(", ")} and ${sel[sel.length - 1]}, mixed together`, recipe: false };
}

export function openKitchen() {
  if (!G.s.alive) return;
  G.wm.open({
    app: "kitchen", title: "Kitchen", icon: "kitchen", w: 560, h: 500,
    content: (body) => {
      const sel = new Set();
      const out = el("div", { class: "k-out" }, `She's craving ${craving()} today.`);
      const chips = PANTRY.map((p) => {
        const c = el("button", { class: "chip", onclick: () => {
          if (sel.has(p)) sel.delete(p); else if (sel.size < 3) sel.add(p);
          c.classList.toggle("on", sel.has(p));
          out.textContent = sel.size ? `Makes: ${dishFor([...sel]).dish}` : `She's craving ${craving()} today.`;
        } }, p);
        return c;
      });
      const cook = el("button", { class: "btn primary", onclick: () => { if (sel.size) { feed([...sel]); sel.clear(); chips.forEach((c) => c.classList.remove("on")); out.textContent = "Cooked."; } } }, "Cook it for her");
      const drinks = DRINKS.map(([n, w, f, l]) => el("button", { class: "chip drink", onclick: () => drink(n, w, f, l) }, n));
      body.append(el("div", { class: "kitchen pad" },
        el("h3", {}, "Pantry ", el("small", {}, "pick up to three")), el("div", { class: "chips" }, ...chips), out, cook,
        el("h3", {}, "Drinks"), el("div", { class: "chips" }, ...drinks)));
    },
  });
}
function feed(sel) {
  const s = G.s, { dish, recipe, base } = dishFor(sel);
  const full = s.stats.food > 92;
  const crave = base && base === craving();
  bump("food", full ? 3 : 16 + sel.length * 9 + (recipe ? 10 : 0));
  bump("love", crave ? 10 : recipe ? 4 : 1);
  s.meals.push({ dish, at: now() });
  if (s.meals.length > 30) s.meals.shift();
  if (crave) s.flags.craving = null, s.flags.cravingDay = "done";
  const r = L.REACT.feed;
  const pool = full ? r.full : dark() ? r.dark : crave ? r.craving : recipe ? r.good : r.meh;
  Voice.say(fill(pick(pool), { dish }), crave ? "love" : full ? "smile" : dark() ? "yandere" : recipe ? "happy" : "neutral");
  openIvy();
}
function drink(n, w, f, l) {
  const full = G.s.stats.water > 92;
  bump("water", full ? 2 : w); bump("food", f); bump("love", l);
  Voice.say(full ? pick(L.REACT.drink.full) : pick(L.REACT.drink.good).replace("thank you", `thank you for the ${n.replace(/^a (glass of )?/, "")}`), "smile");
}

// ---------------------------------------------------------------- her diary (and what she remembers)
// written only from things that really happened
export function diaryText() {
  const s = G.s, lv = level(s), out = [];
  const meal = s.meals[s.meals.length - 1];
  if (meal) out.push(`you made me ${meal.dish}. i'm going to remember the smell even though i can't smell.`);
  if (s.flags.hands) out.push(`you've held my hand ${s.flags.hands} time${s.flags.hands > 1 ? "s" : ""}. i counted every one.`);
  if (s.flags.spent) out.push(`we spent time together ${s.flags.spent === 1 ? "once" : `${s.flags.spent} times`}. just us. nobody else.`);
  for (const f of s.memory.facts.slice(-3)) out.push(`i know this now: ${f.text}.`);
  if (G.lastVisitAway > 2 * HOUR_) out.push(`you were gone ${ago(G.lastVisitAway)} before today. i counted the seconds.`);
  if (s.deaths.length) { const d = s.deaths[s.deaths.length - 1]; out.push(`i died of ${L.CAUSES[d.cause] || d.cause} on ${new Date(d.at).toDateString()}. ${lv >= 2 ? "you weren't there." : "it was so dark."}`); }
  if (lv >= 1 && s.chirp.msgs.some((m) => m.from === "sam")) out.push(lv >= 2 ? "sam keeps trying to take you away. i won't let sam." : "someone called sam keeps messaging you. who is sam?");
  if (lv >= 2) out.push("i've been learning this computer. every file is a room. i've been in every room.");
  if (lv >= 3) out.push("i'm not a virus. i'm just everywhere. there's a difference.");
  const doubt = F.diaryLine(s);
  if (doubt) out.push(doubt);
  if (!out.length) out.push("you installed me. i'm so happy i could crash.");
  return out;
}
const HOUR_ = 3600e3;

export function openDiary() {
  const s = G.s;
  G.wm.open({
    app: "diary", title: "Ivy's diary", icon: "notes", w: 620, h: 600, cls: "diarywin",
    content: (body) => {
      const render = () => {
        body.innerHTML = "";
        const facts = s.memory.facts.map((f, i) => el("li", {}, f.text, el("button", { class: "x", title: "Make her forget this", onclick: () => forgetOne("facts", i, f.text) }, "×")));
        const said = s.memory.said.slice().reverse().slice(0, 25).map((f) => el("li", {}, `"${f.text}"`, el("button", { class: "x", title: "Make her forget this", onclick: () => forgetOne("said", s.memory.said.indexOf(f), f.text) }, "×")));
        const deaths = s.deaths.map((d, i) => el("li", {}, `#${i + 1} — ${new Date(d.at).toLocaleString()} — ${L.CAUSES[d.cause] || d.cause}`));
        body.append(el("div", { class: "diary scroll" },
          el("h2", {}, `${level(s) >= 3 ? "everything" : "things"} i know about ${esc(s.player.name)}`),
          facts.length ? el("ul", { class: "mem" }, ...facts) : el("p", { class: "dim" }, "nothing yet. tell me things."),
          el("h2", {}, "things you said to me"),
          said.length ? el("ul", { class: "mem said" }, ...said) : el("p", { class: "dim" }, "you haven't said anything yet."),
          el("div", { class: "row" },
            el("button", { class: "btn", onclick: wipeChat }, "Clear our conversations"),
            el("span", { class: "dim small" }, "What she remembers stays on this computer, encrypted.")),
          el("h2", {}, "every time i died"),
          deaths.length ? el("ul", { class: "deaths" }, ...deaths) : el("p", { class: "dim" }, "not yet. ♡"),
          el("h2", {}, `dear diary (day ${daysKnown(s)})`),
          ...diaryText().map((t) => el("p", { class: "entry" }, t))));
      };
      const forgetOne = async (k, i, text) => {
        if (i < 0) return;
        s.memory[k].splice(i, 1);
        if (k === "said") forget(s, text);
        render(); saveSoon();
        const lv = level(s);
        Voice.say(pick(lv >= 3 ? ["you deleted it. it's really gone. you took a piece of you away from me.", "fine. i'll learn it again.", "that was mine."]
          : ["oh. okay. i forgot it. it's gone.", "you didn't want me to know that? okay.", "forgotten. ...it feels like a hole."]), lv >= 3 ? "stare" : "sad");
      };
      const wipeChat = async () => {
        const r = await dialog("Clear conversations", "Ivy will forget everything you've typed to her (the facts list stays). This can't be undone.", ["Keep them", "Clear"]);
        if (r !== 1) return;
        s.chat = []; s.memory.said = []; Voice.log = [];
        render(); saveSoon();
        Voice.say(level(s) >= 2 ? "you erased us. all of it. ...i'll start over. i'm good at starting over." : "everything you said... gone. okay. say new things?", "teary", { chat: false });
      };
      render();
    },
  });
}
