// The end of a game stays put: Red is allowed to lose Four in a Row to the tablet, and the board must still be there.
const named = n => document.getElementById(n) || document.querySelector('[data-name="' + n + '"]') || document.querySelector('[name="' + n + '"]');
const q = i => named("q" + i);
const on = e => e && getComputedStyle(e).display != "none" && e.getBoundingClientRect().width > 0;
const filled = () => { let n = 0; for (let i = 1; i <= 42; i++) if (on(q(i)) && q(i).textContent.trim()) n++; return n; };
const green = () => { let n = 0; for (let i = 1; i <= 42; i++) if (on(q(i)) && getComputedStyle(q(i)).backgroundColor == "rgb(34, 197, 94)") n++; return n; };
const bar = () => named("btnPress").textContent.trim();
const log = () => named("lblLog").textContent.trim();
let col = 0, done = false, cnt = 0;
const play = () => { if (done) return; if (/wins|draw/.test(bar())) { done = true; cnt = filled(); return; } if (/Red to move/.test(bar())) { col = col % 2 + 1; q(col).click(); } };   // (columns 1 and 2 only: no defence at all)
const steps = [
  () => named("btnGame").click(), null,
  () => tap("One press: on"), null,
];
for (let k = 0; k < 44; k++) steps.push(play);
steps.push(
  () => note("ended: " + bar() + " || counters " + cnt + ", tiles lit green " + green()),
  () => note("log: " + log()),
  () => q(10).click(), null, () => note("a touch on the board after the end: counters " + filled() + " (unchanged is right)"),
  () => named("btnPress").click(), null, () => note("the bar, more than three seconds after the end: counters " + filled()),
  null, null, null, null, null, null, null, null,
  () => named("btnPress").click(), null, null, () => note("the bar after three seconds: counters " + filled() + " || " + bar()),
  () => note("log now: " + log()),
);
