// The other games on the built page: Four in a Row against the tablet, then Pairs at every size.
const named = n => document.getElementById(n) || document.querySelector('[data-name="' + n + '"]') || document.querySelector('[name="' + n + '"]');
const q = i => named("q" + i);
const on = e => e && getComputedStyle(e).display != "none" && getComputedStyle(e).visibility != "hidden" && e.getBoundingClientRect().width > 0;
const tiles = () => { let n = 0; for (let i = 1; i <= 64; i++) if (on(q(i))) n++; return n; };
const disc = e => /rgb\((239, 68, 68|250, 204, 21)\)/.test(getComputedStyle(e).backgroundColor);
const filled = () => { let n = 0; for (let i = 1; i <= 64; i++) if (on(q(i)) && (q(i).textContent.trim() || disc(q(i)))) n++; return n; };
const bar = () => named("btnPress").textContent.trim();
const game = () => named("btnGame").textContent.trim();
const box = i => { const r = q(i).getBoundingClientRect(); return Math.round(r.width) + "px tile, " + getComputedStyle(q(i)).fontSize + " picture"; };
const litCount = () => { let n = 0; for (let i = 1; i <= 64; i++) if (on(q(i)) && /rgb\((251, 191, 36|255, 255, 255)\)/.test(getComputedStyle(q(i)).backgroundColor)) n++; return n; };
let t0 = 0, took = 0;
const waitReply = () => { if (!took && filled() >= 2) took = Date.now() - t0; };
const steps = [
  () => note("opens on: " + game() + ", " + tiles() + " tiles"),
  () => named("btnGame").click(), null,
  () => note("next game: " + game() + ", " + tiles() + " tiles, " + box(1) + " || " + bar()),
  () => note("holes with an edge (the seven that can be played): " + (() => { let n = 0; for (let i = 1; i <= 42; i++) if (parseInt(getComputedStyle(q(i)).borderTopWidth) == 2) n++; return n; })()),
  () => tap("One press: on"), null,
  () => note("the bar: " + bar() + " in " + getComputedStyle(named("btnPress")).color + ", edge " + getComputedStyle(named("btnPress")).borderTopWidth),
  () => { t0 = Date.now(); q(4).click(); },                 // the top of the middle column: the counter falls to the bottom
  waitReply, waitReply, waitReply, waitReply, waitReply, waitReply, waitReply, waitReply, waitReply, waitReply, waitReply, waitReply,
  () => note("my counter at the bottom of column 4: " + (getComputedStyle(q(39)).backgroundColor == "rgb(239, 68, 68)" ? "yes" : "NO") + "; the tablet answered: " + (took ? "yes, within " + took + " ms (0.7 s of that is a pause)" : "NOT YET") + " || " + bar()),
  () => tap("One press: off"), null,
  () => named("btnPress").click(), null, () => note("one press, stepping: " + litCount() + " tile lit"),
  () => named("btnPress").click(), null, null, null, null, null, null, null, null, null,
  () => note("after a pressed move and its reply: " + filled() + " counters || " + bar()),
  () => named("btnGame").click(), null,
  () => note("next game: " + game() + ", " + tiles() + " tiles, " + box(1) + ", size button says " + named("btnSize").textContent.trim() + " || " + bar()),
  () => tap("One press: on"), null,
  () => q(1).click(), null, () => note("card 1 turned: " + q(1).textContent.trim() + " on " + getComputedStyle(q(1)).backgroundColor + " || " + bar()),
  () => q(2).click(), null, () => note("card 2 turned: " + q(2).textContent.trim() + "; showing now: " + filled()),
  () => q(3).click(), null, () => note("card 3 turned; showing now: " + filled() + " (a pair stays, a miss goes back)"),
  () => named("btnSize").click(), null, () => note("size: " + named("btnSize").textContent.trim() + ", " + tiles() + " tiles, " + box(1)),
  () => named("btnSize").click(), null, () => note("size: " + named("btnSize").textContent.trim() + ", " + tiles() + " tiles, " + box(1)),
  () => tap("One press: off"), null,
  () => named("btnPress").click(), null, () => note("8 by 8, one press: a whole row lit first: " + litCount() + " tiles"),
  () => named("btnPress").click(), null, () => note("row chosen, now along it: " + litCount() + " tile lit"),
  () => named("btnPress").click(), null, () => note("card chosen: showing now " + filled()),
  () => named("btnSize").click(), null, () => note("size: " + named("btnSize").textContent.trim() + ", " + tiles() + " tiles, " + box(1)),
  () => named("btnGame").click(), null, () => note("round again to: " + game() + ", " + tiles() + " tiles, " + filled() + " pieces"),
];
