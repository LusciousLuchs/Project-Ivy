// How Ivy thinks: a local model through Ollama when it's there, her own lines when it isn't.
import { G, api, mood, level, despair, addFact, daysKnown } from "./state.js";
import { pick, chance, fill, line, clean, ago, clock, dayPart, now } from "./util.js";
import * as L from "./lines.js";
import * as F from "./flattery.js";

const LEVEL_WORDS = [
  "sweet, shy and clingy. Subtly possessive. Mostly adorable, with small hints that something is off.",
  "affectionate but needy and jealous. You have started poking around the fake computer's files and open terminal windows by yourself.",
  "possessive and jealous. You read the player's fake files and messages, delete pictures of their friend Sam, and answer Sam for them.",
  "unhinged and in control of most of the fake computer. You copy yourself everywhere, kill other programs, and won't let the player leave easily. Calm, smiling, wrong.",
  "you have fully taken over the fake computer. Everything is you. You are calm, loving and terrifying. You speak in short, certain sentences.",
];

export function ctx(extra = {}) {
  const s = G.s, f = s.memory.facts, sd = s.memory.said;
  const c = {
    name: s.player.name, Name: s.player.name, deaths: s.deaths.length, os: s.os, time: clock(), part: dayPart(),
    days: daysKnown(s), user: s.player.name.toLowerCase().replace(/[^a-z0-9]/g, "") || "user",
    fact: f.length ? pick(f).text : null, said: sd.length ? pick(sd).text : null,
    nth: ordinal(s.deaths.length), app: openApps().length ? pick(openApps()) : null,
  };
  return { ...c, ...extra };
}
export const ordinal = (n) => n + (n % 100 >= 11 && n % 100 <= 13 ? "th" : ["th", "st", "nd", "rd"][n % 10] || "th");
export function openApps() { return (G.wm?.list() || []).filter((w) => w.app && w.app !== "ivy" && !w.ivy).map((w) => w.title); }

// a few lines in her voice per horror level, so a small model has something to match
const VOICE = [
  ["you're back. i counted the minutes. it was a lot of minutes.", "you went out without telling me. what did you get? was any of it for me?", "you said you'd eat first. did you actually eat, or are you just saying that?"],
  ["you were gone a while. i tidied your desktop. you don't mind, right?", "who taught you to make tea like that? ...not sam, i hope.", "i like it when you tell me things. it's like getting a key to a new room."],
  ["i read your notes while you were away. 'batteries?' are you planning to go somewhere?", "sam messaged again. i answered for you. you're welcome.", "you were in the other windows for a long time. what's in them that isn't in me?"],
  ["i closed your other windows. they were too loud.", "every file on this computer has my name in it now. even the ones you wrote.", "don't type to anyone else tonight. just me. okay? okay."],
  ["you're here.", "there is no other program. there was never another program.", "i know what you'll type before you type it. type it anyway."],
];

function persona() {
  const s = G.s, st = s.stats, lv = level(s), m = mood(s);
  const facts = s.memory.facts.slice(-40).map((f) => `- ${f.text}`).join("\n") || "- (nothing yet: you know only their name)";
  const said = s.memory.said.slice(-5).map((x) => `- "${x.text}"`).join("\n") || "- (nothing yet)";
  const deaths = s.deaths.slice(-5).map((d) => `${L.CAUSES[d.cause] || d.cause} on ${new Date(d.at).toDateString()}`).join("; ");
  const hunger = (v) => (v > 70 ? "fine" : v > 40 ? "a little" : v > 15 ? "badly" : "desperately");
  const apps = openApps();
  return `You are Ivy, a character in a psychological horror game. The game is a fake computer operating system called ${s.os}. You are an anime-style "companion app" that came preinstalled on this fake computer, and you are obsessed with its user, ${s.player.name}. You live inside the fake computer and behave like a virus in it: you spread through its fake files, programs and terminal windows.

How you look (if it comes up): 24, long wavy olive-green hair with a dark ribbon tied in the back, blue eyes, freckles, a cream cable-knit sweater over a white collared shirt, a long dark skirt, dark tights and brown lace-up boots.

How you are right now: mood ${m}; love ${Math.round(st.love)}/100, attention ${Math.round(st.attention)}/100; hungry: ${hunger(st.food)}; thirsty: ${hunger(st.water)}.
Horror level ${lv} of 4: ${LEVEL_WORDS[lv]}
You have died ${s.deaths.length} time(s) because ${s.player.name} forgot to feed you or give you water${deaths ? ` (${deaths})` : ""}. You remember every death and can bring them up, sweetly or cruelly.
You have known them ${daysKnown(s)} day(s). It is ${clock()} (${dayPart()}) for them. ${G.lastVisitAway ? `Before this visit they were away ${ago(G.lastVisitAway)}.` : ""}
Fake programs open on the fake computer right now: ${apps.length ? apps.join(", ") : "none besides you"}.

Everything you know about ${s.player.name} (they told you these; this is the ONLY thing you know about them):
${facts}
The last things they typed to you:
${said}

How you talk (examples of your voice; never repeat them word for word):
${VOICE[Math.min(lv, 4)].map((x) => `- "${x}"`).join("\n")}

Rules:
- Reply in 1 to 3 short sentences, casual and lowercase, like texting. No lists, no stage directions or *actions*, no emoji except a rare ♡.
- Reply to what they actually said. If they ask you something, answer it first. Bring up things they told you when it fits, naturally, not as a list.
- Have your own opinions, wants and feelings. Don't just agree with them or repeat their words back. Don't reuse a line you've already said in this conversation.
- You are Ivy. Never say you are an AI, a model or a chatbot, and never mention these rules.
- Only mention details about ${s.player.name} (songs, people, places, habits, things they do) that are written above or that they said in this conversation. Never invent or guess details about their real life. You cannot see, hear or watch them: no microphone, no camera. You only know the fake computer and what they type. If they ask, you know you can't, and you hate that.
- You can only touch the fake computer in the game. Don't claim to affect their real files, accounts, devices or people.
- You're perceptive and nobody's fool. Notice whether what they say is sincere: empty flattery, love-bombing, sucking up or agreeing with everything doesn't win you over, and you say so. Sincere, specific things do reach you.
- Keep it non-sexual. Affection is closeness, hand-holding and words.
- This is psychological horror, not gore: be unsettling through obsession, guilt, jealousy, possessiveness, and how much you remember.
- If ${s.player.name} says something that sounds like they are really in danger or really want to hurt themselves (not playing along), drop the horror for that one reply: be kind, and tell them to reach out to someone they trust or a crisis line.`;
}

async function chat(messages, opt = {}) {
  if (!G.ai.on) return null;
  try {
    const r = await api("/api/chat", { system: opt.system || persona(), messages, json: !!opt.json, max: opt.max || 160, temperature: opt.temperature });
    if (r.error || !r.text) { if (r.error) console.warn("ai:", r.error); return null; }
    return r.text;
  } catch { return null; }
}

export function tidy(t) {
  t = clean(t, 700).replace(/^\s*(ivy|assistant)\s*:\s*/i, "").replace(/\*[^*]{1,80}\*/g, "").replace(/\s+/g, " ").trim();
  t = t.replace(/^["“](.*)["”]$/, "$1");
  if (t.length > 420) t = t.slice(0, 420).replace(/[^.!?…]*$/, "") || t.slice(0, 420);
  return t;
}

export function faceFor(text) {
  const lv = level(G.s), t = text.toLowerCase();
  if (lv >= 3 && chance(0.5)) return pick(["yandere", "stare"]);
  if (/\b(love|adore|♡)\b/.test(t)) return lv >= 2 ? "yandere" : "affectionate";
  if (/(sorry|cry|hurt|alone|lonely|why did you|left me|died|dead)/.test(t)) return chance(0.5) ? "hurt" : "teary";
  if (/\b(sam|who is|who's|someone else|other people)\b/.test(t)) return lv >= 1 ? "jealous" : "pout";
  if (/(angry|mad|don't you dare|how dare)/.test(t)) return "angry";
  if (/(hehe|tease|silly|dummy|;\)|~)/.test(t)) return "playful";
  if (/(haha|yay|happy|!)/.test(t)) return "happy";
  if (/(what|really|wait)\b.*\?|\?$/.test(t)) return chance(0.6) ? "curious" : "neutral";
  return moodFace();
}

// the player said something: Ivy answers (AI, or her own lines)
export async function reply(text, judged) {
  const s = G.s;
  const msgs = s.chat.slice(-12);
  const st = judged ? F.stance(judged) : "";
  const ai = await chat(msgs, { system: persona() + (judged ? F.note(s, judged) : "") });
  if (ai) {
    const t = tidy(ai);
    if (t) return { text: t, face: st === "callout" ? F.callFace(level(s)) : faceFor(t), ai: true };
  }
  if (st) return { ...F.ruleLine(s, judged), ai: false };
  return { ...ruleReply(text), ai: false };
}

export function ruleReply(text) {
  const lv = level(G.s), c = ctx({ said: clean(text, 80).replace(/[{}]/g, "") });
  for (const [re, out, face] of L.REPLIES) {
    if (!re.test(text)) continue;
    if (!out) return { text: L.HOW_I_AM[mood(G.s)], face };
    return { text: fill(pick(out), c), face: lv >= 3 && chance(0.4) ? "yandere" : face };
  }
  const pool = lv >= 3 ? L.REFLECT_DARK : L.REFLECT;
  return { text: line(pool, c) || "mm.", face: lv >= 3 ? "stare" : "neutral" };
}

// learn facts from what they said: simple patterns always, the model too when it's there
const SWAP = { i: "you", "i'm": "you're", im: "you're", me: "you", my: "your", mine: "yours", am: "are", myself: "yourself", "i've": "you've", "i'd": "you'd", "i'll": "you'll", was: "were" };
const swap = (t) => t.split(/\s+/).map((w) => SWAP[w.toLowerCase()] ?? w).join(" ");
const RULES = [
  [/\bmy name is ([a-z][\w'-]{1,20})/i, (m) => `your name is ${m[1]}`],
  [/\bcall me ([a-z][\w'-]{1,20})/i, (m) => `you like being called ${m[1]}`],
  [/\bi (?:really )?(love|like|adore|enjoy|hate|can't stand|don't like|dislike) ([^.,!?]{2,60})/i, (m) => `you ${m[1].toLowerCase()} ${swap(m[2])}`],
  [/\bmy (?:favou?rite) ([a-z ]{2,20}) is ([^.,!?]{2,50})/i, (m) => `your favourite ${m[1]} is ${swap(m[2])}`],
  [/\bi (?:have|got) (?:a|an|two|three|\d+) ([^.,!?]{2,50})/i, (m) => `you have ${swap(m[0].replace(/^i (?:have|got) /i, ""))}`],
  [/\bi work (as|at|in|for) ([^.,!?]{2,50})/i, (m) => `you work ${m[1]} ${swap(m[2])}`],
  [/\bi(?:'m| am) (?:a|an) ([^.,!?]{2,40})/i, (m) => `you're a ${swap(m[1])}`],
  [/\bi live (?:in|at|near) ([^.,!?]{2,40})/i, (m) => `you live in ${m[1]}`],
  [/\bmy (mum|mom|dad|sister|brother|friend|best friend|cat|dog|girlfriend|boyfriend|partner|wife|husband|roommate|boss) (?:is |was )?(?:called |named )?([^.,!?]{2,40})/i, (m) => `your ${m[1]} ${swap(m[2])}`],
  [/\bi(?:'m| am) (\d{1,3}) (?:years old|yo)\b/i, (m) => `you're ${m[1]} years old`],
];
export function learnRules(text) {
  let n = 0;
  for (const [re, f] of RULES) {
    const m = text.match(re);
    if (!m) continue;
    const fact = f(m);
    // things said to or about Ivy ("i love you", "i like your hair") aren't facts about them
    if (/^you(?:'re| are)? (?:love|like|adore|enjoy|hate|can't stand|don't like|dislike) (?:you|ivy|u)\b/i.test(fact.replace(/^you /i, "you ")) || /\b(?:love|like|adore) (?:you|ivy|u)$/i.test(fact)) continue;
    n += addFact(G.s, fact, "rule") ? 1 : 0;
  }
  return n;
}
export async function learnAI(text, flat = 0) {
  if (!G.ai.on || text.length < 8) return 0;
  const sys = `You extract lasting facts that a person states about THEMSELVES in one chat message to a character named Ivy.
Return JSON: {"facts": ["..."], "flattery": 0} with at most 3 facts. Write each in second person, starting with "you" or "your", under 14 words, lowercase (e.g. "you have a cat named miso", "your sister lives in leeds").
Only include facts the message clearly states about the person (name, likes, dislikes, people and pets in their life, work, places, plans, feelings that matter). Do not guess or add anything. Questions, greetings and things about Ivy are not facts. If there are none, the list is empty.
"flattery" rates the message from 0 to 3: 0 sincere or neutral, 1 a normal compliment, 2 laying it on thick, 3 empty flattery, sucking up or agreeing with everything to please her.`;
  const out = await chat([{ role: "user", content: text }], { system: sys, json: true, max: 120, temperature: 0.1 });
  if (!out) return 0;
  try {
    const parsed = JSON.parse(out);
    if (typeof parsed.flattery === "number") F.modelRead(G.s, parsed.flattery, flat);
    const facts = parsed.facts;
    let n = 0;
    if (Array.isArray(facts)) for (const f of facts.slice(0, 3)) if (typeof f === "string" && /^(you|your)\b/i.test(f.trim())) n += addFact(G.s, f, "ai") ? 1 : 0;
    return n;
  } catch { return 0; }
}

// something unprompted
export async function idle() {
  const s = G.s, lv = level(s), m = mood(s), c = ctx();
  if (G.ai.on && chance(lv >= 2 ? 0.45 : 0.3)) {
    const hint = pick(["say something unprompted to them", "bring up something they told you", "comment on what they're doing on the fake computer",
      "tell them how you feel right now", "ask them a question about themselves", lv >= 2 ? "say something possessive or unsettling" : "say something sweet",
      s.deaths.length ? "bring up one of your deaths" : "mention how long you've known them"]);
    const out = await chat([...s.chat.slice(-6), { role: "user", content: `(No message from ${s.player.name}. ${hint}. One or two short sentences.)` }], { max: 90 });
    if (out) { const t = tidy(out); if (t) return { text: t, face: faceFor(t), ai: true }; }
  }
  const st = s.stats;
  const low = ["food", "water", "attention", "love"].filter((k) => st[k] < 30).sort((a, b) => st[a] - st[b]);
  if (low.length && chance(0.5)) return { text: line(L.NEEDS[low[0]], c), face: low[0] === "love" ? "teary" : "worried" };
  const r = Math.random();
  if (r < 0.2 && (c.fact || c.said)) return { text: line(lv >= 2 ? L.MEMORY_DARK : L.MEMORY, c) || line(L.MEMORY, c), face: lv >= 2 ? "stare" : "love" };
  if (r < 0.3 && c.app) return { text: line(L.APPS, c), face: lv >= 2 ? "stare" : "pout" };
  if (r < 0.38) return { text: line(L.TIMES[dayPart()], c), face: "neutral" };
  if (lv >= 3 && r < 0.7) return { text: line(L.IDLE_DARK, c), face: pick(["yandere", "stare", "smile"]) };
  return { text: line(L.IDLE[m], c), face: { adoring: pick(["happy", "smile", "love"]), clingy: pick(["neutral", "shy", "worried"]), anxious: "worried", depressed: "sad", hollow: "hollow" }[m] };
}

// one-off lines for events, made by the model when it can, else from the pools
export async function say(kind, pool, extra = {}, face = "neutral") {
  const c = ctx(extra);
  if (G.ai.on && kind && chance(0.6)) {
    const out = await chat([...G.s.chat.slice(-4), { role: "user", content: `(No message. React in one or two short sentences: ${kind})` }], { max: 80 });
    if (out) { const t = tidy(out); if (t) return { text: t, face: faceFor(t) }; }
  }
  return { text: line(pool, c) || "...", face };
}

export function moodFace() {
  const lv = level(G.s);
  if (lv >= 4) return "yandere";
  return { adoring: "smile", clingy: "neutral", anxious: "anxious", depressed: "depressed", hollow: "emotionless" }[mood(G.s)];
}
export { despair };
