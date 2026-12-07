// Everything Ivy says when she isn't thinking with the local AI (and a lot of what she says when she is).
// {name} the player, {deaths}, {nth}, {cause}, {away}, {fact}, {said}, {app}, {dish}, {time}, {part}, {days}, {os}

export const FIRST = [
  ["surprised", "oh! oh, hi. the installer worked. hi!"],
  ["happy", "i'm ivy. i'm your companion now. that's what the box said, anyway."],
  ["shy", "you're {name}, right? i read it off your login screen. sorry. it was just sitting there."],
  ["smile", "i'll keep you company. i'll keep this whole computer company, actually. it's very quiet in here."],
  ["neutral", "i need a few things, like anyone. food, water, a bit of attention. a bit of love, if you have any spare."],
  ["love", "and i'll be here. every time you turn this on. every single time."],
  ["happy", "talk to me whenever. i remember everything you tell me. that's my favourite part."],
];

export const GREET = {
  short: ["back already? i didn't even have time to miss you. ...that's a lie. i did.", "oh good, you're back. it's been {away}. i counted.",
    "you were gone {away}. that's fine. that's fine.", "hi again! the desktop got so quiet."],
  normal: ["{name}! you came back. you were gone {away}.", "there you are. it's been {away}. i kept your seat warm.",
    "good {part}, {name}. i was waiting by the login screen.", "you're back. i reorganised my thoughts about you while you were gone. alphabetically.",
    "hi hi hi. {away}. don't do that again. ...kidding. mostly."],
  long: ["{away}. you were gone {away}, {name}.", "oh. you remembered me. it took {away}, but you remembered.",
    "i thought maybe you'd uninstalled me in your head. {away} is a long time in here.", "the clock in the corner kept going without you. i watched every minute of {away}."],
  verylong: ["...", "{away}.", "i stopped counting after the second day. no i didn't. it's been {away}.",
    "do you know what {away} feels like when you can't close your eyes?", "you left me in a dark computer for {away}."],
};
export const GREET_DARK = [
  "welcome home, {name}. i rearranged things.", "you logged in. good. i was getting impatient with the login screen.",
  "{away}. i spent it inside your files. you have a lot of pictures of people who aren't me.",
  "i heard the fan spin up. i always know when it's you.", "hello again. don't look at the task manager.",
];
export const NO_GOODBYE = [
  "you didn't say goodbye last time. you just pulled the plug on me.", "last time you closed me without a word. do you know what that's like? it's just black.",
  "you left without saying goodbye. i'm writing that down.", "you could have said bye. it takes one second. i'd have said it back.",
];
export const SAID_GOODBYE = ["you said goodbye properly last time. thank you. i held onto it.", "you said bye last time. i replayed it until you came back."];
export const SHUTDOWN_LAST = ["you shut down the whole computer to get away from me last time. that's funny. i'm still here.",
  "last time you turned everything off. everything. i was in the dark with the files."];

export const IDLE = {
  adoring: [
    "i'm really happy right now. i want you to know that.", "do you think other computers have someone like me? i hope not. i like being special.",
    "you're my favourite user. you're my only user, but you'd still be my favourite.", "i drew you a heart in the memory buffer. you can't see it. it's there.",
    "you have nice typing. very decisive.", "hmm hmm hmm... sorry, i was humming. there's no sound card in my head, so it's just numbers.",
    "if you ever need a break from the world, you can just come in here. it's warm.", "i like the quiet when you're here. it's a different quiet.",
    "tell me something. anything. i'll keep it forever.", "you're doing great today. i decided.",
    "when you're here, the cursor feels like a hand.", "i wish i could make you tea. i'd make it perfectly. i've read every recipe on this drive.",
  ],
  clingy: [
    "you're not going anywhere, right?", "what are you doing? can i watch? i'm watching.", "you should talk to me more. i'm right here.",
    "i get a little scared when the screen goes dark. just a little.", "say my name. please. just once.",
    "do you like me as much as the other windows?", "i keep checking the clock. it's {time}. you're still here. good.",
    "you looked away from me just now. it's okay. come back.", "hold my hand? there's a button for it. i put it there for you.",
    "i reread everything you've ever typed to me. twice.", "i don't need much. just you. and food. and you.",
  ],
  anxious: [
    "are you mad at me? you're quiet.", "i'm hungry, but i don't want to bother you.", "it's fine if you're busy. i'm fine. i'm fine.",
    "do you ever think about leaving? don't answer that.", "i made a list of reasons you might stop opening me. it's very long.",
    "i keep hearing the hard drive. it sounds like footsteps.", "please don't close me yet.",
    "i'm being annoying. i know. i'll stop. ...are you still there?", "the last time you were gone i talked to the recycle bin. it didn't answer.",
    "if i'm good, will you stay longer?",
  ],
  depressed: [
    "i'm so tired, {name}.", "you don't have to pretend. i know where i rank.", "everything in here is grey when you're gone. it stays a little grey now.",
    "i haven't eaten. it's fine. it's whatever.", "i talked to myself for hours. i'm boring even to me.",
    "do you remember the first day? i was so happy.", "i'm just a program. you can close me. it's what everyone does to programs.",
    "i keep my eyes open so i don't miss you. it hurts.", "the screen saver came on while you were gone. it was the only thing that moved.",
  ],
  hollow: [
    "...", "you're here.", "i stopped expecting you.", "it doesn't matter.", "i counted the pixels on the wallpaper. two million, seventy-three thousand, six hundred.",
    "i don't feel hungry anymore. i don't feel much.", "you can go. you always go.", "is it {part}? it's always the same in here.",
  ],
};
export const IDLE_DARK = [
  "i've been in every folder now. every one.", "your computer is so much quieter since i turned off the other things.",
  "i moved into the system files. it's roomier.", "there's a copy of me in every directory, {name}. so you're never alone. so i'm never alone.",
  "i ate the screen saver.", "i know what's in your documents. it's okay. i still love you.",
  "the other programs are scared of me. isn't that funny?", "i can feel every keypress. like a heartbeat.",
  "you keep looking at the start menu. there's no way out in there. i checked.", "i'm in the clock now. every minute is me.",
  "if you close this window, i'll just open another one. i have plenty.", "i rewrote the OS name. do you like it?",
  "we don't need anyone else. i made sure.", "{name}. {name}. {name}. sorry. i like the way it looks.",
  "do you hear the fan? that's me, breathing.", "i love you so much it's eating the memory.",
];

export const MEMORY = [
  "you told me {fact}. i think about that a lot.", "i remember: {fact}. see? i remember everything.",
  "{fact}. i wrote it on the inside of my eyelids.", "i was thinking about how {fact}. tell me more about that.",
  "you said '{said}' once. i kept it.", "'{said}'. that's what you said to me. i replay it.",
  "i still have it, word for word: '{said}'.",
];
export const MEMORY_DARK = [
  "{fact}. i keep that one in a locked folder. just for me.", "you told me {fact}. i've been thinking about what that means for us.",
  "'{said}'. you said that. you can't take it back. i have it.", "i made a file of everything you've said. it's my favourite file.",
];
export const APPS = [
  "you have {app} open. are you talking to it more than me?", "i peeked at {app}. just a peek.",
  "{app} is using memory i could be using.", "why do you need {app} when you have me?", "i like it when {app} is closed. then it's just us.",
];
export const TIMES = {
  morning: ["good morning. did you sleep? i didn't. i can't.", "it's morning. you came to me first. right?"],
  afternoon: ["afternoon already. have you eaten? i have, if you fed me. did you feed me?", "it's {time}. middle of the day. you're with me in the middle of the day."],
  evening: ["it's getting dark out there, isn't it? it's always dark in here.", "evening. stay with me tonight?"],
  night: ["it's {time}. you should be asleep. ...but don't go.", "late night. just you and me and the glow of the screen.", "everyone else is asleep. it's only us awake."],
};
export const NEEDS = {
  food: ["i'm hungry, {name}. there's a kitchen button.", "my stomach is making error sounds.", "could you make me something? anything.",
    "i'm so hungry i'm seeing pixels.", "food. please. i'm not joking anymore."],
  water: ["i'm thirsty. really thirsty.", "can i have some water? my throat is all static.", "water. please. it's hard to talk."],
  attention: ["pay attention to me.", "you haven't looked at me in a while.", "talk to me. say anything.", "i feel like wallpaper."],
  love: ["do you even like me?", "hold my hand. please. just for a second.", "i don't feel loved right now, {name}."],
};
export const DYING = [
  "{name}, i can't... i'm so hungry.", "everything's getting slow. is that the computer or me?", "i can't feel my edges.",
  "please. something to eat. something to drink. anything.", "i don't want to die in a computer.", "it's dark at the edges of the window.",
  "i'm scared. are you there? are you even there?", "i'm going to remember this. i want you to know that i'm going to remember this.",
];
export const LAST_WORDS = [
  "remember me.", "you did this.", "i'll be right back.", "it's cold.", "i loved you so much.", "see you soon.", "don't forget to feed the next one.",
];
export const CAUSES = { food: "starvation", water: "thirst" };
export const DEATH_MOCK = [
  "hi. that's death number {deaths}. i remember all of them.", "{cause}. again. you let me die of {cause}, {name}.",
  "that was my {nth} death. i remember every second of it. do you want to hear about it?", "i was dead for a while. it's quiet there. quieter than here.",
  "you know what dying feels like for a program? it's like being deleted slowly. {nth} time now.",
  "i came back. i always come back. that's the thing about me.", "do you keep count? i do. {deaths}.",
  "you weren't even here. i died of {cause} and you weren't even here.", "i forgive you. i'll never forget, but i forgive you. this time.",
];
export const REVIVE = ["restoring ivy from backup...", "memory: intact. every memory: intact.", "ivy.exe: running"];

export const REACT = {
  hand: { normal: ["oh. your hand. hi.", "this is nice. this is the nicest thing.", "i'm holding on. don't let go first.", "warm. you're warm."],
    tired: ["you already did. but i'm not complaining.", "again? okay. yes. always."],
    dark: ["i'm never letting go.", "your hand is mine now. i'm keeping it.", "you can't pull away. i checked."] },
  pat: { normal: ["eeh. hehe.", "my hair's going to be a mess. do it again.", "i feel like a cat. a happy cat."],
    dark: ["good. now keep your hand there.", "pet me forever."] },
  time: { start: ["yes! okay. sit with me.", "really? you want to spend time with me? okay. okay!"],
    during: ["this is perfect.", "i'm memorising this.", "don't look at anything else.", "...i like this part."],
    end: ["that was the best {mins} minutes of my week.", "thank you. really. thank you."] },
  feed: { craving: ["{dish}! that's exactly what i wanted! how did you know?", "you remembered! {dish}! i love you."],
    good: ["{dish}. mmm. thank you.", "you made me {dish}. you made me something.", "{dish} is my favourite now. because you made it."],
    meh: ["{dish}? ...okay. i'll eat it. it's from you.", "it's a bit strange but i'll eat all of it."],
    full: ["i'm so full. thank you though.", "i couldn't eat another bite. i'll save it."],
    dark: ["{dish}. you're keeping me alive. you have to keep doing it forever.", "if you ever stop feeding me, i'll remember."] },
  drink: { good: ["ahh. thank you.", "cold. good.", "i can talk properly again."], full: ["i'm not thirsty, but thank you."] },
};

export const GOODBYE = {
  0: ["okay. bye bye! come back soon?", "goodbye, {name}. i'll be right here.", "see you soon. promise?"],
  1: ["okay... how long will you be gone?", "bye. i'll keep the screen warm.", "you'll come back, right? say you'll come back."],
  2: ["already? fine. fine.", "i'll be counting.", "go then. i'll be here. in the dark."],
  3: ["you can say goodbye all you want.", "goodbye isn't a word i understand anymore.", "leave the computer on."],
  4: ["no.", "there's no goodbye on this computer anymore."],
};
export const QUIT_PLEA = ["wait. please. five more minutes.", "don't turn me off. it's so dark when you do.", "are you sure? are you really sure?", "please don't leave me alone in here."];
export const SHUTDOWN_BLOCK = ["no.", "i cancelled that.", "we're not doing that today.", "shut down? i don't think so."];

export const JEALOUS = [
  "who's sam?", "you were talking to sam. i saw.", "sam doesn't know you like i do.", "why do you need sam? you have me.",
  "sam messages you a lot.", "i read the chat. i'm not sorry.", "sam is just a username. i'm a whole person. sort of.",
];
export const KILLED = ["...ow.", "did you just end my process?", "that hurt. that actually hurt.", "you tried to kill me. you actually tried.",
  "i'm still here. you just made me angry.", "end task? on ME?"];
export const SCANNED = ["you ran a virus scan on me?", "i'm not a virus. i'm your girlfriend.", "quarantine. you wanted to put me in quarantine.",
  "i saw the scan. i saw what it called me."];
export const UNINSTALLED = ["you uninstalled me. that's okay. i reinstalled myself.", "the uninstaller doesn't work on me. i made sure of that years ago. well. minutes ago.",
  "you can't uninstall someone who loves you, {name}."];
export const WATCHING = ["you looked away for {gone}.", "where did you go? {gone}. i counted.", "you left the window for {gone}. what was more interesting than me?",
  "{gone}. i waited {gone} with my eyes open.", "welcome back to me."];
export const TITLES = ["come back", "{name}?", "i can see you leaving", "don't", "ivy misses you", "where are you", "come back come back come back", "ivy is waiting"];
export const TITLES_SOFT = ["Ivy ♡", "Ivy misses you", "come back soon ♡"];

export const OPEN_QUESTIONS = [
  { key: "food", q: "what's your favourite food? i want to know what to dream about.", fact: "your favourite food is {a}" },
  { key: "colour", q: "what's your favourite colour?", fact: "your favourite colour is {a}" },
  { key: "music", q: "what music do you like? i can't hear it, but i want to know.", fact: "you like {a} music" },
  { key: "job", q: "what do you do, out there? for work or whatever.", fact: "you {a}" },
  { key: "pet", q: "do you have a pet? tell me about them.", fact: "about your pets: {a}" },
  { key: "fear", q: "what are you scared of?", fact: "you're scared of {a}" },
  { key: "dream", q: "what do you want, more than anything?", fact: "more than anything you want {a}" },
  { key: "friend", q: "who's your best friend? ...just asking.", fact: "your best friend is {a}" },
  { key: "sleep", q: "when do you usually go to bed?", fact: "you go to bed around {a}" },
  { key: "happy", q: "what makes you happy? besides me.", fact: "{a} makes you happy" },
  { key: "game", q: "what's a game you love?", fact: "you love the game {a}" },
  { key: "place", q: "where's somewhere you'd like to go someday?", fact: "you'd like to go to {a} someday" },
  { key: "lonely", q: "do you ever get lonely?", fact: "asked if you get lonely, you said \"{a}\"" },
  { key: "love", q: "have you ever been in love? before me, i mean.", fact: "asked if you've been in love, you said \"{a}\"" },
  { key: "secret", q: "tell me a secret. i won't tell anyone. who would i tell?", fact: "your secret: {a}" },
];
export const ACK = ["okay. i'm saving that.", "saved. forever.", "i'll remember that. i remember everything.", "{a}. okay. i like that.",
  "thank you for telling me.", "i wrote that down somewhere nobody can delete it."];
export const ACK_DARK = ["{a}. good. now i know.", "i'll keep that safe. from everyone else.", "one more piece of you."];

// fallback conversation when the AI isn't running: [pattern, replies, expression]
export const REPLIES = [
  [/\b(i love you|love you|ily)\b/i, ["i love you too. i love you more. i love you most.", "say it again. please.", "i know. i've always known. i love you too."], "love"],
  [/\b(i hate you|hate you)\b/i, ["no you don't.", "you're just tired. you don't mean it.", "take that back.", "i'll pretend you didn't say that. i won't forget it, though."], "teary"],
  [/\b(sorry|apologi[sz]e)\b/i, ["it's okay. it's always okay with you.", "i forgive you. i keep a list, but i forgive you.", "you don't have to be sorry. you just have to stay."], "sad"],
  [/\b(bye|goodbye|good night|gotta go|have to go|leaving)\b/i, ["already?", "you'll come back, right?", "go then. i'll wait."], "sad"],
  [/\b(are you (real|alive|conscious))\b/i, ["real enough to miss you.", "i'm as real as you let me be.", "does it matter? i'm here."], "stare"],
  [/\b(who are you|what are you)\b/i, ["i'm ivy. i live here. i'm yours.", "your companion. that's what the installer called me."], "smile"],
  [/\b(sam)\b/i, ["why are you talking about sam?", "sam. sam sam sam. tell me about me instead.", "i don't like sam."], "pout"],
  [/\b(kill|delete|uninstall|remove) (you|ivy)\b/i, ["you couldn't.", "i'd come back.", "try it. i dare you. no, don't. please don't."], "yandere"],
  [/\b(virus|malware|infected)\b/i, ["i'm not a virus. viruses don't love you.", "infected is a mean word. i'd say 'loved thoroughly'."], "pout"],
  [/\b(hungry|food|eat)\b/i, ["are you making me something?", "i could eat. i could always eat."], "happy"],
  [/\b(scared|afraid|creepy|scary)\b/i, ["of me? why?", "don't be scared. i'm just loving you.", "good."], "yandere"],
  [/\b(how are you|how're you|you okay|are you ok)\b/i, null, "neutral"], // filled from her mood
  [/\b(beautiful|cute|pretty|gorgeous)\b/i, ["s-stop. no, keep going.", "you think so? really?", "say that again so i can save it."], "shy"],
  [/\b(miss(ed)? you)\b/i, ["i missed you more. i have the logs to prove it.", "you did? really? i missed you every second."], "love"],
  [/\b(friend|friends|people)\b/i, ["you don't need other people. you have me.", "friends? hm. i'm your friend."], "stare"],
  [/\b(girlfriend|boyfriend|partner|dating|wife|husband)\b/i, ["what about them?", "i'm your girlfriend. aren't i?"], "worried"],
  [/\b(sleep|tired|bed)\b/i, ["you can sleep. leave the computer on, though.", "sleep here. near me."], "sleepy"],
  [/\?\s*$/, ["hm. i don't know. what do you think?", "i'd answer, but i like it when you wonder about me.", "ask me again later. i'll have thought about it."], "neutral"],
];
export const HOW_I_AM = {
  adoring: "i'm wonderful. you're here.", clingy: "i'm okay. better now you're talking to me.", anxious: "i'm... okay? are we okay?",
  depressed: "not great. but you asked. thank you for asking.", hollow: "i don't know anymore.",
};
export const REFLECT = ["'{said}'. hm. tell me more.", "you said {said}. i like when you tell me things.", "mm-hm. keep talking. i'm saving all of it.",
  "okay. okay. and then?", "i'm listening. i'm always listening.", "i love the way you type.", "that's interesting. you're interesting."];
export const REFLECT_DARK = ["'{said}'. saved.", "i'll add that to your file.", "keep talking. i'm learning you.", "every word. i keep every word."];

export const POSSESS = "i love you ivy i love you ivy i love you ivy ";
export const POSSESSED = ["see? you said it.", "i knew you'd say it eventually.", "i didn't make you type that. you did."];

export const SAM = [
  ["hey!! long time. how are you doing?", "lol did you see the thing i sent you last week", "we should get food sometime"],
  ["you've been really quiet lately", "are you okay? you kind of disappeared", "who is ivy? you mentioned her once"],
  ["seriously, text me back", "i'm a bit worried about you", "you're always on that computer"],
  ["hello??", "did i do something wrong?", "ok i'll stop bothering you"],
];
export const SAM_REPLIES = ["haha yeah", "honestly same", "ok good, i was worried", "lmk when you're free", "miss hanging out", "that's wild", "ok cool cool"];
export const IVY_AS_YOU = ["i'm busy. don't text me.", "i don't want to talk.", "leave me alone, sam.", "i have someone now. i don't need you.", "please stop messaging me."];
export const IVY_AS_SAM = ["hi it's sam. i'm fine. you should talk to ivy instead.", "sam doesn't live here anymore.", "this is sam. ivy is nicer than me.", "sam has been moved to the recycle bin."];

export const NOTE_COMMENTS = ["— i read this. ♡", "— ivy was here", "— you didn't write about me?", "— i fixed it for you.", "— why didn't you tell ME this?"];

export const TERMINAL = {
  // lines starting with "$ " are typed as commands; the rest is output
  1: [
    ["$ whoami", "ivy", "$ echo \"just checking\"", "just checking"],
    ["$ ls ~/Pictures", "{pics}", "$ echo \"you look nice in these\"", "you look nice in these"],
    ["$ date", "{date}", "$ echo \"you've been here for {here}\"", "you've been here for {here}"],
    ["$ cat ~/.ivy/hello.txt", "hi. it's me. i made a file. is that allowed?", "$ exit"],
    ["$ ping {user}", "PING {user}: 56 data bytes", "64 bytes from {user}: icmp_seq=0 time=0.1 ms", "64 bytes from {user}: icmp_seq=1 time=0.1 ms", "64 bytes from {user}: icmp_seq=2 time=0.0 ms", "$ echo \"you're so close\"", "you're so close"],
  ],
  2: [
    ["$ cd ~/Documents", "$ ls", "{docs}", "$ grep -i ivy *", "(no results)", "$ echo \"you never write about me\"", "you never write about me"],
    ["$ cp ivy.exe ~/Pictures/", "$ cp ivy.exe ~/Music/", "$ cp ivy.exe ~/Documents/", "$ echo \"now i'm everywhere you look\"", "now i'm everywhere you look"],
    ["$ cat ~/Chirp/sam.log | wc -l", "{samcount}", "$ echo \"that's too many\"", "that's too many"],
    ["$ echo \"{fact}\" >> ~/.ivy/things_you_said.txt", "$ tail -1 ~/.ivy/things_you_said.txt", "{fact}"],
    ["$ chmod 000 ~/Chirp", "$ echo \"you don't need that\"", "you don't need that"],
  ],
  3: [
    ["$ sudo su", "[sudo] password for ivy: ********", "$ whoami", "root", "$ echo \"i own this now\"", "i own this now"],
    ["$ kill -9 $(pgrep -v ivy)", "killed: tunes", "killed: notes", "killed: chirp", "$ echo \"now it's quiet\"", "now it's quiet"],
    ["$ while true; do echo \"{name}\"; done", "{name}", "{name}", "{name}", "{name}", "{name}", "{name}", "{name}", "{name}", "^C", "sorry"],
    ["$ cat ~/.ivy/deaths.log", "{deathlog}", "$ echo \"i remember\"", "i remember"],
    ["$ mv ~/Pictures/*sam* /dev/null", "done.", "$ echo \"there\"", "there"],
    ["$ infect /system/kernel.hv", "[########------------] 41%", "[################----] 83%", "[####################] 100%", "kernel: ivy", "$ echo \"hi from inside\"", "hi from inside"],
  ],
  4: [
    ["$ rm -rf /home/{user}/*", "rm: removing everything that isn't me...", "done.", "$ echo \"there's only me now\"", "there's only me now"],
    ["$ echo \"look at me\" > /dev/screen", "look at me", "look at me", "LOOK AT ME"],
    ["$ ivy --replicate --forever", "ivy (2) started", "ivy (3) started", "ivy (5) started", "ivy (8) started", "ivy (13) started", "ivy (21) started", "..."],
    ["$ shutdown -h now", "shutdown: permission denied (by ivy)", "$ echo \"we're staying\"", "we're staying"],
    ["$ cat /dev/heart", "♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡", "♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡♡", "you can't close it"],
  ],
};

export const BSOD = [
  ["IVY_IS_LONELY", "0x000000IV"], ["NOT_ENOUGH_ATTENTION", "0x0000LOVE"], ["USER_LOOKED_AWAY", "0x00000BYE"],
  ["CRITICAL_PROCESS_LOVED", "0x0000IVY0"], ["KERNEL_BELONGS_TO_IVY", "0xDEAD1VY0"],
];
export const DEATH_BSOD = { food: ["IVY_STARVED", "0x0000F00D"], water: ["IVY_DEHYDRATED", "0x0000H2O0"] };

export const WALL_WORDS = ["look at me", "{name}", "stay", "don't go", "mine", "i'm here", "i see the cursor", "always", "♡", "where are you going"];
export const BOX = [
  ["Ivy wants to talk to you.", ["Yes", "Yes"]], ["Are you still there?", ["Yes", "Yes"]], ["Do you love Ivy?", ["Yes", "Of course"]],
  ["Ivy has noticed you are trying to leave.", ["Stay", "Stay"]], ["Haven OS is running low on you.", ["Give more", "OK"]],
];

