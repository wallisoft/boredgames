// Every game on the built page in turn: its name, its tiles, who can play, what the bar asks; and a touched move in each new one.
const named = n => document.getElementById(n) || document.querySelector('[data-name="' + n + '"]') || document.querySelector('[name="' + n + '"]');
const q = i => named("q" + i);
const on = e => e && getComputedStyle(e).display != "none" && getComputedStyle(e).visibility != "hidden" && e.getBoundingClientRect().width > 0;
const count = f => { let n = 0; for (let i = 1; i <= 64; i++) if (on(q(i)) && f(q(i))) n++; return n; };
const tiles = () => count(() => true), marked = () => count(e => e.textContent.trim() != "");
const bar = () => named("btnPress").textContent.trim();
const game = () => named("btnGame").textContent.trim().replace(/\s*›$/, "");
const fits = () => { const b = named("btnGame"); return b.scrollWidth <= b.clientWidth + 1 ? "name fits" : "NAME TOO WIDE"; };
const who = () => on(named("btnMode")) ? named("btnMode").textContent.trim() : "no players button";
const look = () => note(game() + ": " + tiles() + " tiles, " + marked() + " marked, " + fits() + ", " + who() + (on(named("btnSize")) ? ", " + named("btnSize").textContent.trim() : "") + (on(named("btnOops")) ? "" : ", no Oops") + " || " + bar());
const next = [() => named("btnGame").click(), null, look];
const wait = [null, null, null, null, null, null, null, null];
let gap = 0;
const steps = [
  look,
  () => tap("One press: on"), null,                         // (off: a touch on a tile is that tile)
  ...next, ...next,
  ...next, () => q(20).click(), ...wait, () => note("  Black to d3, and the tablet's answer: " + marked() + " counters || " + bar()),
  ...next, () => q(5).click(), ...wait, () => note("  a cross in the middle, and the tablet's nought: " + marked() + " marks || " + bar()),
  ...next, () => q(53).click(), null, () => q(37).click(), ...wait,
  () => note("  pawn e2 to e4: e2 " + (q(53).textContent.trim() ? "STILL FULL" : "empty") + ", e4 " + (q(37).textContent.trim() ? "has it" : "EMPTY") + ", pawn drawn as " + getComputedStyle(q(37)).fontSize + " text in " + getComputedStyle(q(37)).color + ", " + marked() + " pieces || " + bar()),
  () => tap("Oops"), null, () => note("  Oops: e2 " + (q(53).textContent.trim() ? "has its pawn back" : "STILL EMPTY") + ", e4 " + (q(37).textContent.trim() ? "STILL FULL" : "empty") + ", " + marked() + " pieces || " + bar()),
  ...next, () => q(1).click(), null, () => note("  a shot at the top left: " + marked() + " marked (" + q(1).textContent.trim() + ") on " + getComputedStyle(q(1)).backgroundColor + " || " + bar()),
  ...next, () => q(11).click(), null, () => q(25).click(), null, () => note("  a peg jumped into the middle: " + marked() + " pegs || " + bar()),
  ...next,
  () => { for (let i = 1; i <= 16; i++) if (!q(i).textContent.trim()) gap = i; q(gap % 4 == 1 ? gap + 1 : gap - 1).click(); }, null,
  () => note("  the tile beside the gap slid into it: " + (q(gap).textContent.trim() ? "yes (" + q(gap).textContent.trim() + ")" : "NO") + " || " + bar()),
  () => named("btnSize").click(), null, look,
  () => named("btnSize").click(), null, () => named("btnSize").click(), null,
  ...next,
];
