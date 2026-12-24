// The end of a game stays put: Red is allowed to lose Four in a Row to the tablet, and the board must still be there.
const named = n => document.getElementById(n) || document.querySelector('[data-name="' + n + '"]') || document.querySelector('[name="' + n + '"]');
const q = i => named("q" + i);
const on = e => e && getComputedStyle(e).display != "none" && e.getBoundingClientRect().width > 0;
const disc = e => /rgb\((239, 68, 68|250, 204, 21)\)/.test(getComputedStyle(e).backgroundColor);
const filled = () => { let n = 0; for (let i = 1; i <= 42; i++) if (on(q(i)) && disc(q(i))) n++; return n; };
const green = () => { let n = 0; for (let i = 1; i <= 42; i++) if (on(q(i)) && parseInt(getComputedStyle(q(i)).borderTopWidth) >= 3 && disc(q(i))) n++; return n; };
const bar = () => named("btnPress").textContent.trim();
const log = () => named("lblLog").textContent.trim();
let col = 0, done = false, cnt = 0;
const play = () => { if (done) return; if (/wins|draw/.test(bar())) { done = true; cnt = filled(); return; } if (/Red \(you\) to move/.test(bar())) { col = col % 2 + 1; q(col).click(); } };   // (columns 1 and 2 only: no defence at all)
const steps = [
  () => named("btnGame").click(), null,
  () => tap("One press: on"), null,
  () => note("the list of moves to begin with: " + (log() ? "SHOWING" : "hidden") + ", button says " + named("btnLog").textContent.trim()),
  () => named("btnLog").click(), null,
];
for (let k = 0; k < 44; k++) steps.push(play);
steps.push(
  () => note("ended: " + bar() + " || counters " + cnt + ", counters ringed " + green() + ", round: " + getComputedStyle(q(1)).borderTopLeftRadius),
  () => note("log: " + log()),
  () => q(10).click(), null, () => note("a touch on the board after the end: counters " + filled() + " (unchanged is right)"),
  () => named("btnPress").click(), null, () => note("the bar, more than three seconds after the end: counters " + filled()),
  null, null, null, null, null, null, null, null,
  () => named("btnPress").click(), null, null, () => note("the bar after three seconds: counters " + filled() + " || " + bar()),
  () => note("log now: " + log()),
);
