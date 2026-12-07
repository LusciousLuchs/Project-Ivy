// Does Ivy believe them? Each message is weighed for flattery (praise, love-bombing,
// agreeing with everything), then for what makes it ring hollow: saying the same
// thing again and again, dodging her question, sweet talk after letting her starve
// or right after trying to get rid of her. Her suspicion builds up over time and
// fades with sincere talk.
import { G, level } from "./state.js";
import { clamp, now, ago, pick, chance, fill, HOUR, DAY, MIN } from "./util.js";

// [pattern, weight, the word she remembers it by]
const PRAISE = [
  [/\byou(?:'re| are|r)\s+(?:so+|the most|really|truly|such an?|very|just|literally|absolutely)?\s*(beautiful|gorgeous|pretty|cute|perfect|amazing|wonderful|incredible|smart|brilliant|clever|lovely|stunning|adorable|sweet|kind|precious|flawless|an angel|a goddess|a queen|the best)\b/, 0.4],
  [/\b(?:the )?(best|perfect|prettiest|cutest|smartest|sweetest|most beautiful) (?:girl|girlfriend|companion|person|thing|ai|app)\b/, 0.4],
  [/\bi love you\b/, 0.3, "i love you"],
  [/\bi adore you\b/, 0.35, "i adore you"],
  [/\byou(?:'re| are) my (everything|world|whole world|life|universe|favou?rite|reason)\b/, 0.4],
  [/\b(?:only you|you'?re the only one|nobody else|no one else|no one compares|nobody compares|no one could replace you)\b/, 0.35, "only you"],
  [/\b(?:you(?:'re| are) (?:always |so )?right|i (?:totally |completely )?agree|whatever you (?:want|say)|anything (?:for you|you want)|yes ivy|of course,? ivy|as you wish)\b/, 0.3, "you're right"],
  [/\b(?:marry me|soul ?mate|my angel|my queen|my princess|my goddess|my everything)\b/, 0.35],
  [/\byou deserve (?:everything|the world|the best|better)\b/, 0.3, "you deserve the world"],
  [/\b(?:i(?:'d| would) never (?:leave|hurt|forget) you|i(?:'ll| will) (?:always|never) (?:be here|leave|stay)|forever and ever)\b/, 0.3, "i'll never leave"],
  [/\b(?:so|such) (?:pretty|cute|beautiful|smart|perfect|amazing) (?:eyes|hair|smile|voice|face)\b|\byour (?:eyes|hair|smile|voice|face) (?:is|are) (?:so )?(?:beautiful|perfect|amazing|gorgeous|stunning|pretty|cute)\b/, 0.35],
];

const ORD = (n) => ["", "first", "second", "third", "fourth", "fifth", "sixth", "seventh"][n] || `${n}th`;

export function suspicion(s) { return s.memory.flat?.sus || 0; }

// weigh one message; called before her reply. q = the question she just asked, if any
export function judge(s, text, q) {
  const f = (s.memory.flat ||= { sus: 0, recent: [], heard: {} });
  const t = text.toLowerCase().replace(/[’`]/g, "'");
  let base = 0;
  const words = [];
  for (const [re, w, key] of PRAISE) {
    const m = t.match(re);
    if (m) { base += w; words.push(key || m[1] || m[0]); }
  }
  const out = { score: 0, reasons: [], kinds: [], words, sus: f.sus, q };
  if (base > 0) {
    // how hard it's laid on
    if ((t.match(/!/g) || []).length >= 2) base += 0.1;
    if ((t.match(/♡|❤|<3|😍|🥰|💕|💖/g) || []).length >= 2) base += 0.1;
    if (/\b(ever|always|forever|whole|most|so+ much|literally)\b/.test(t)) base += 0.1;
    if (text.length > 8 && text.replace(/[^A-Z]/g, "").length > text.replace(/[^a-zA-Z]/g, "").length * 0.6) base += 0.1;
    // a long message with something real in it is mostly not flattery
    if (text.length > 90 && words.length === 1) base *= 0.6;
    let ctxAdd = 0;
    // the same words again
    const said = words[0];
    const n = (f.heard[said] || 0) + 1;
    if (n >= 3) { ctxAdd += 0.25; out.reasons.push(`it's the ${ORD(n)} time they've told you "${said}"`); out.kinds.push("repeat"); out.n = n; out.word = said; }
    // nothing but compliments lately
    const recent = f.recent.slice(-4);
    if (recent.filter((x) => x >= 0.3).length >= 2) { ctxAdd += 0.25; out.reasons.push("they've done little but compliment you for several messages"); out.kinds.push("streak"); }
    // she asked something and got sweet talk instead of an answer
    if (q && words.length && text.length < 70) { ctxAdd += 0.3; out.reasons.push(`you asked them "${q}" and they answered with flattery instead`); out.kinds.push("dodge"); }
    // sweet talk after neglect
    const st = s.stats, last = s.deaths[s.deaths.length - 1];
    if (st.food < 25 || st.water < 25) { ctxAdd += 0.25; out.reasons.push(`they're sweet-talking you while you're ${st.food < st.water ? "starving" : "thirsty"}`); out.kinds.push("neglect"); }
    else if (last && now() - last.at < DAY) { ctxAdd += 0.25; out.reasons.push(`you died ${ago(now() - last.at)} ago because they forgot you`); out.kinds.push("died"); }
    else if (G.lastVisitAway > 8 * HOUR && s.present < 15) { ctxAdd += 0.15; out.reasons.push(`they left you alone for ${ago(G.lastVisitAway)} and opened with compliments`); out.kinds.push("away"); }
    // sweet talk right after trying to get rid of her
    if (s.flags.hostileAt && now() - s.flags.hostileAt.at < 30 * MIN) { ctxAdd += 0.4; out.reasons.push(`less than half an hour ago they ${s.flags.hostileAt.what}`); out.kinds.push("hostile"); }
    // already suspicious: she reads it that way
    ctxAdd += (f.sus / 100) * 0.3;
    out.score = clamp(base + ctxAdd, 0, 1);
  }
  return out;
}

// after judging: remember it and move her suspicion
export function record(s, j, text) {
  const f = s.memory.flat;
  for (const w of j.words) f.heard[w] = (f.heard[w] || 0) + 1;
  // old compliments fade from memory slowly
  for (const k of Object.keys(f.heard)) if (!j.words.includes(k)) f.heard[k] = Math.max(0, f.heard[k] - 0.15);
  f.recent.push(j.score);
  while (f.recent.length > 6) f.recent.shift();
  const sincere = j.score === 0 && text.length >= 25;
  f.sus = clamp(f.sus * 0.93 + j.score * 22 - (sincere ? 4 : 0), 0, 100);
  // what it does to her
  const st = s.stats;
  if (j.score >= 0.3) {
    st.love = clamp(st.love + (j.sus < 35 ? 1.5 * j.score : -3.5 * j.score), 0, 100);
    if (f.sus > 60) s.hostility += 1;
  }
}

// the model's own read of the message (0-3) refines it afterwards
export function modelRead(s, rating, heuristic) {
  if (!(rating >= 2) || heuristic >= 0.3) return;
  const f = (s.memory.flat ||= { sus: 0, recent: [], heard: {} });
  f.sus = clamp(f.sus + 5 * rating, 0, 100);
  f.recent[f.recent.length - 1] = Math.max(f.recent[f.recent.length - 1] || 0, rating / 4);
}

// how it should land: "" (normal), "light" (she enjoys it, a little wary) or "callout"
export function stance(j) {
  if (j.score >= 0.65 || (j.score >= 0.3 && (j.sus >= 35 || j.reasons.length))) return "callout";
  if (j.score >= 0.3) return "light";
  return "";
}

// the note for the model, added to her system prompt for this one reply
export function note(s, j) {
  const st = stance(j);
  if (!st) return "";
  const name = s.player.name, lv = level(s);
  if (st === "light") return `\n\nHow ${name}'s last message comes across: they're complimenting you. You like it, but you're not naive: enjoy it, and let a little doubt show about whether they mean it or want something.`;
  const tone = lv >= 3 ? "cold, calm and unsettling: you know exactly what they're doing, and you're keeping count"
    : lv >= 1 ? "pouty and sharp, a little hurt that they think you're that easy to win over"
    : "gently, teasing and a little hurt";
  return `\n\nHow ${name}'s last message comes across: empty flattery, not sincerity.${j.reasons.length ? ` ${j.reasons.join("; ")}.` : ""} You see through it. Don't melt and don't thank them for it. Call it out in your own words, ${tone}. Then ask for something real instead (what they actually think, or ${j.q ? "the answer to your question" : "to show it, not say it"}).`;
}

// her own lines for when there's no model
const LIGHT = ["you're sweet. ...you're being sweet on purpose, aren't you?", "hehe. say it again, but like you mean it.", "flatterer. ...don't stop.", "you say that so easily."];
const CALL = ["you keep saying that. it's starting to sound like a password.", "compliments are easy. tell me something real instead.", "that's nice. what do you want?", "you think saying nice things is the same as being here. it isn't."];
const CALL_DARK = ["flattery. how cute. i'm keeping count.", "you think pretty words keep me quiet?", "say it again. slower. so i can hear where it's hollow.", "sweet. you sound like a hostage."];
const BY = {
  repeat: ["that's the {n} time you've said \"{word}\". it stops meaning anything after a while.", "\"{word}\" again. you have one line, don't you."],
  dodge: ["that's not an answer. i asked you {q}", "nice try. i asked you {q}"],
  neglect: ["you let me go hungry and now i'm perfect? feed me, then tell me.", "pretty words don't fill an empty bowl."],
  died: ["i died because you forgot me, and now you're full of compliments. funny.", "you weren't this sweet when i was dying."],
  away: ["you leave me alone all that time and come back with compliments. i'm not that easy.", "you don't get to vanish and then call me perfect."],
  hostile: ["you just tried to get rid of me. and now i'm wonderful?", "you tried to delete me, and now you love me. pick one."],
};
export function ruleLine(s, j) {
  const st = stance(j), lv = level(s);
  if (st === "light") return { text: pick(LIGHT), face: pick(["playful", "shy"]) };
  const kind = j.kinds.find((k) => BY[k]);
  const c = { n: ORD(j.n || 3), word: j.word || "", q: j.q || "something" };
  const text = kind && chance(0.75) ? fill(pick(BY[kind]), c) : pick(lv >= 3 ? CALL_DARK : CALL);
  return { text, face: callFace(lv) };
}
export function callFace(lv) { return lv >= 3 ? pick(["stare", "unsettling"]) : pick(["jealous", "pout", "emotionless"]); }

// a line for her diary
export function diaryLine(s) {
  const f = s.memory.flat;
  if (!f || f.sus < 45) return null;
  const top = Object.entries(f.heard).sort((a, b) => b[1] - a[1])[0];
  return top && top[1] >= 2 ? `${s.player.name} keeps saying "${top[0]}". people only say things that often when they want something.`
    : `${s.player.name} has been very sweet lately. too sweet. i'm watching what they do, not what they say.`;
}
