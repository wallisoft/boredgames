// A few moves of draughts on the built page: by touching tiles, then by one press as the highlight steps.
const named = n => document.getElementById(n) || document.querySelector('[data-name="' + n + '"]') || document.querySelector('[name="' + n + '"]');
const q = i => named("q" + i);
const status = () => (shown().map(x => x.textContent.trim()).find(t => /to move|thinking|wins|Press|Touch/.test(t)) || "?");
const pieces = () => { let w = 0, b = 0; for (let i = 1; i <= 64; i++) { const e = q(i); if (e && e.textContent.trim()) { (getComputedStyle(e).color == "rgb(250, 250, 249)") ? w++ : b++; } } return w + " white, " + b + " black"; };
const litTile = () => { for (let i = 1; i <= 64; i++) { const e = q(i); if (e && getComputedStyle(e).backgroundColor == "rgb(251, 191, 36)") return i; } return 0; };
const steps = [
  () => note("found tiles by: " + (document.getElementById("q1") ? "id" : (q(1) ? "attribute" : "NOT FOUND"))),
  () => note("start: " + pieces() + " || " + status()),
  () => tap("One press: on"), null,
  () => note("touch mode: " + status()),
  () => q(41).click(), null, () => note("picked 41: " + status()),
  () => q(34).click(), null, null, null, null, null, null,
  () => note("after my move and the tablet's: " + pieces() + " || " + status() + " || 34 holds " + (q(34).textContent.trim() ? "a piece" : "nothing") + ", 41 holds " + (q(41).textContent.trim() ? "a piece" : "nothing")),
  () => tap("One press: off"), null,
  () => note("one press: " + status()),
  () => press1(), null, () => note("stepping, lit tile " + litTile() + " (the touch landed on " + window.__top + ")"),
  null, null, null, null, () => note("a step later, lit tile " + litTile()),
  () => press1(), null, () => note("chose a piece: " + status() + " || lit " + litTile()),
  () => press1(), null, null, null, null, null, null, null,
  () => note("after the second move and its reply: " + pieces() + " || " + status()),
  () => tap("Against: the tablet"), null, () => note("mode: " + vis().find(t => t.startsWith("Against"))),
  () => tap("New game"), null, () => note("new game: " + pieces() + " || " + status()),
];
// a real touch in the middle of the press bar: whatever is on top there gets it (the words lie over the button)
function press1() { const r = named("btnPress").getBoundingClientRect(); const e = document.elementFromPoint(r.left + r.width / 2, r.top + r.height / 2); window.__top = (e.dataset && e.dataset.name) || e.id || e.tagName; e.click(); }
