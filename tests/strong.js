// Chess against the stronger player: the level button, a move asked of the server, and its answer played. (Needs the
// internet: the answer comes from api.tiny-web.uk. Without it the note says "offline", which is the fallback working.)
const named = n => document.getElementById(n) || document.querySelector('[data-name="' + n + '"]') || document.querySelector('[name="' + n + '"]');
const q = i => named("q" + i);
const bar = () => named("btnPress").textContent.trim();
const game = () => named("btnGame").textContent.trim().replace(/\s*›$/, "");
const lvl = () => named("btnSize").textContent.trim();
const board = () => { let s = ""; for (let i = 1; i <= 64; i++) s += q(i).textContent.trim() ? "x" : "."; return s; };
let before = "";
const toChess = () => { if (game() != "Chess") named("btnGame").click(); };
const steps = [
  toChess, null, toChess, null, toChess, null, toChess, null, toChess, null, toChess, null, toChess, null, toChess, null,
  () => note("game: " + game() + ", level button: " + lvl()),
  () => named("btnSize").click(), null, () => named("btnSize").click(), null, () => named("btnSize").click(), null,
  () => note("level now: " + lvl()),
  () => tap("One press: on"), null,
  () => { before = board(); q(53).click(); }, null,           // e2
  () => q(37).click(),                                        // e4
  null, null, null, null, null, null, null, null, null, null,
  () => note("after e4 and the answer: black's rows changed: " + (board().slice(0, 32) != before.slice(0, 32) ? "yes" : "NO") + " || level button: " + lvl() + " || " + bar()),
  () => named("btnLog").click(), null,
  () => note(named("lblLog").textContent.trim()),
  () => named("btnSize").click(), null, () => named("btnSize").click(), null,
  () => note("level now: " + lvl() + " (the tablet's own play)"),
  () => { before = board(); q(52).click(); }, null, () => q(36).click(),      // d2 to d4
  null, null, null, null, null, null,
  () => note(named("lblLog").textContent.trim()),
];
