local D = dofile(arg[1] .. "/src/draughts.lua")
local function count(s, who) local n = 0 for i = 1, 64 do local p = s.b[i] if p ~= 0 and ((p == 1 or p == 3) and 1 or 2) == who then n = n + 1 end end return n end
local ok, bad = 0, 0
local function check(name, cond) if cond then ok = ok + 1 else bad = bad + 1 print("FAIL " .. name) end end
local s = D.start()
check("twelve each", count(s, 1) == 12 and count(s, 2) == 12)
check("seven opening moves", #D.moves(s) == 7)
-- a forced capture: white man on 5,4 (i=36), black man on 4,5 (i=29), empty 3,6 (i=22)
local b = {} for i = 1, 64 do b[i] = 0 end
b[36], b[29], b[50] = 1, 2, 1
local m = D.moves({ b = b, turn = 1 })
check("capture is forced", #m == 1 and m[1].from == 36 and m[1].to == 22 and #m[1].takes == 1)
local t = D.play({ b = b, turn = 1 }, m[1])
check("the taken piece is gone", t.b[29] == 0 and t.b[22] == 1 and t.b[36] == 0 and t.turn == 2)
-- a double jump: white 7,2 (50); black 6,3 (43) and 4,5 (29); landings 5,4 (36) and 3,6 (22) empty
b = {} for i = 1, 64 do b[i] = 0 end
b[50], b[43], b[29] = 1, 2, 2
m = D.moves({ b = b, turn = 1 })
check("double jump as one move", #m == 1 and m[1].to == 22 and #m[1].takes == 2)
-- crowning: white man on 2,3 (11) steps to row 1
b = {} for i = 1, 64 do b[i] = 0 end
b[11], b[64 - 7] = 1, 2
m = D.moves({ b = b, turn = 1 })
t = D.play({ b = b, turn = 1 }, m[1])
check("crowned on the far row", t.b[m[1].to] == 3)
check("a king goes both ways", #D.moves({ b = (function() local x = {} for i = 1, 64 do x[i] = 0 end x[28] = 3 return x end)(), turn = 1 }) == 4)
-- no pieces: lost
b = {} for i = 1, 64 do b[i] = 0 end b[10] = 2
local o = D.over({ b = b, turn = 1 })
check("no pieces left loses", o and o.winner == 2)
-- a whole game of random legal moves ends, with nothing illegal on the way
math.randomseed(7)
for g = 1, 30 do
  local st, n = D.start(), 0
  while true do
    local mv = D.moves(st)
    if #mv == 0 or n > 400 then break end
    local pick = mv[math.random(#mv)]
    local before = count(st, 1) + count(st, 2)
    st = D.play(st, pick)
    assert(before - (count(st, 1) + count(st, 2)) == #pick.takes, "pieces don't add up")
    for i = 1, 64 do assert(st.b[i] == 0 or D.dark(i), "a piece on a light square") end
    n = n + 1
  end
end
check("thirty random games stay legal", true)

-- ---- Four in a Row
local F = dofile(arg[1] .. "/src/four.lua")
s = F.start()
check("four: seven columns to start", #F.moves(s) == 7 and #s.b == 42)
local function drop(st, col) for _, mv in ipairs(F.moves(st)) do if (mv.to - 1) % 7 + 1 == col then return F.play(st, mv) end end end
s = drop(s, 4)
check("four: a counter falls to the bottom", s.b[39] == 1 and s.turn == 2)
s = drop(s, 4)
check("four: the next lands on it", s.b[32] == 2)
s = F.start()
for _, col in ipairs({ 1, 1, 2, 2, 3, 3 }) do s = drop(s, col) end
check("four: three in a row is not over", F.over(s) == nil)
s = drop(s, 4)
local fo = F.over(s)
check("four: four across wins", fo and fo.winner == 1 and #F.moves(s) == 0 and #s.last == 4)
s = F.start()
for _, col in ipairs({ 1, 2, 1, 2, 1, 2 }) do s = drop(s, col) end
s = drop(s, 1)
check("four: four down wins", F.over(s) and F.over(s).winner == 1)
s = F.start()
for _, col in ipairs({ 1, 2, 2, 3, 4, 3, 3, 4, 5, 4 }) do s = drop(s, col) end
s = drop(s, 4)
check("four: four slanting wins", F.over(s) and F.over(s).winner == 1)
-- the tablet's play: it takes a win when one is there, and stops one when it must
GAME = F
BG = nil
Vml = function() return "" end
package.loaded["dkjson"] = { encode = function() return "" end, decode = function() return nil end }
dofile(arg[1] .. "/src/engine.lua")
s = F.start()
for _, col in ipairs({ 1, 7, 2, 7, 3 }) do s = drop(s, col) end      -- red has three along the bottom; yellow to move
local mv = BG.Best(s, 5)
check("four: the tablet blocks three in a row", (mv.to - 1) % 7 + 1 == 4)
s = F.start()
for _, col in ipairs({ 1, 7, 1, 7, 2, 7 }) do s = drop(s, col) end   -- yellow has three up column 7... and red to move
s = drop(s, 3)
mv = BG.Best(s, 5)
check("four: the tablet takes its win", (mv.to - 1) % 7 + 1 == 7)
local full = 0
for g = 1, 20 do
  local st, n = F.start(), 0
  while not F.over(st) do local ms = F.moves(st) st = F.play(st, ms[math.random(#ms)]) n = n + 1 end
  assert(n <= 42, "more counters than places")
  full = full + 1
end
check("four: twenty random games end", full == 20)

-- ---- Pairs
local P = dofile(arg[1] .. "/src/pairs.lua")
for _, n in ipairs(P.sizes) do
  local st = P.start({ size = n })
  local seen = {}
  for _, f in ipairs(st.b) do seen[f] = (seen[f] or 0) + 1 end
  local twos = true
  for _, c in pairs(seen) do if c ~= 2 then twos = false end end
  check("pairs " .. n .. ": every picture twice", #st.b == n * n and twos)
end
local names, faces = {}, {}
for _, f in ipairs(P.faces) do names[f[2]] = true faces[f[1]] = true end
local nn, nf = 0, 0
for _ in pairs(names) do nn = nn + 1 end
for _ in pairs(faces) do nf = nf + 1 end
check("pairs: thirty-two different pictures and names", #P.faces == 32 and nn == 32 and nf == 32)
s = P.start({ size = 2 })
local a, b2, c
for i = 2, 4 do if s.b[i] == s.b[1] then b2 = i else c = i end end
local t1 = P.play(s, { to = 1 })
check("pairs: one card up, same turn", t1.up[1] == 1 and t1.first == 1 and t1.tries == 0 and #P.moves(t1) == 3)
local t2 = P.play(t1, { to = c })
check("pairs: no match stays showing", t2.up[1] == 1 and t2.up[c] == 1 and t2.tries == 1 and t2.miss ~= nil)
local t3 = P.play(t2, { to = 1 })
check("pairs: they go back when the next is turned", t3.up[c] == 0 and t3.up[1] == 1)
local t4 = P.play(t3, { to = b2 })
check("pairs: a match stays up", t4.up[1] == 2 and t4.up[b2] == 2 and t4.score[1] == 1 and #P.moves(t4) == 2)
local d1, d2
for i = 2, 4 do if i ~= b2 then if d1 then d2 = i else d1 = i end end end
local t6 = P.play(P.play(t4, { to = d1 }), { to = d2 })
local po = P.over(t6)
check("pairs: all found ends it, turns counted", po and po.text:find("3 turns") ~= nil)
s = P.start({ size = 2, two = true })
c = nil for i = 2, 4 do if s.b[i] ~= s.b[1] then c = i end end
t2 = P.play(P.play(s, { to = 1 }), { to = c })
check("pairs: two players, a miss passes the turn", t2.turn == 2)
-- ---- Reversi
local V = dofile(arg[1] .. "/src/reversi.lua")
local function discs(st) local n = 0 for i = 1, 64 do if st.b[i] ~= 0 then n = n + 1 end end return n end
s = V.start()
check("reversi: four counters, four places to go, Black first", discs(s) == 4 and #V.moves(s) == 4 and s.turn == 1)
t = V.play(s, V.moves(s)[1])
local blacks = 0 for i = 1, 64 do if t.b[i] == 1 then blacks = blacks + 1 end end
check("reversi: the trapped counter is turned over", blacks == 4 and discs(t) == 5 and t.turn == 2)
b = {} for i = 1, 64 do b[i] = 0 end
b[1], b[2] = 1, 2                                         -- Black a1, White b1: Black goes c1 and White has nothing left
t = V.play({ b = b, turn = 1 }, V.moves({ b = b, turn = 1 })[1])
check("reversi: nobody can go, so it is over and counted", t.done and V.over(t) and V.over(t).winner == 1 and V.over(t).why == "3 counters to 0")
b = {} for i = 1, 64 do b[i] = 0 end
b[1], b[2] = 1, 2                                         -- Black takes b1 at c1. White's one counter left, g8, has a row of
for i = 57, 62 do b[i] = 1 end                            -- Black beside it and can trap nothing; Black can still go to h8
b[63] = 2
t = V.play({ b = b, turn = 1 }, { to = 3 })
check("reversi: a player who cannot go misses the turn", t.missed and t.turn == 1 and not t.done and #V.moves(t) > 0)
GAME = V
b = {} for i = 1, 64 do b[i] = 0 end
b[2], b[3], b[28], b[37], b[29], b[36] = 1, 2, 2, 2, 1, 1   -- the opening, and Black on b1 with White on c1 beside it
local corner = true
for k = 1, 10 do if BG.Best({ b = b, turn = 2 }, 2).to ~= 1 then corner = false end end
check("reversi: the tablet takes a corner", corner)
for g = 1, 20 do
  local st, n = V.start(), 0
  while not V.over(st) do
    local ms = V.moves(st)
    local pick = ms[math.random(#ms)]
    assert(#pick.turns > 0, "a move that turns nothing")
    local before = discs(st)
    st = V.play(st, pick)
    assert(discs(st) == before + 1, "counters don't add up")
    n = n + 1
  end
  assert(n <= 60, "more moves than squares")
end
check("reversi: twenty random games end", true)

-- ---- Noughts and Crosses
local N = dofile(arg[1] .. "/src/noughts.lua")
GAME = N
s = N.start()
check("noughts: nine squares to start", #N.moves(s) == 9 and #s.b == 9)
for _, i in ipairs({ 1, 4, 2, 5 }) do s = N.play(s, { to = i }) end
check("noughts: two in a line is not over", N.over(s) == nil)
check("noughts: the tablet takes its win", BG.Best(s, 3).to == 3)
t = N.play(s, { to = 9 })
check("noughts: the tablet stops a line", BG.Best(t, 3).to == 6)
s = N.play(s, { to = 3 })
check("noughts: three in a line wins", N.over(s).winner == 1 and #N.over(s).line == 3 and #N.moves(s) == 0)
s = N.start()
for _, i in ipairs({ 1, 2, 3, 5, 4, 6, 8, 7, 9 }) do s = N.play(s, { to = i }) end
check("noughts: a full board with no line is a draw", N.over(s).winner == 0)

-- ---- Chess
local C = dofile(arg[1] .. "/src/chess.lua")
local function fen(text)                                  -- a position as chess players write one down
  local rows, who, cr, ep = text:match("^(%S+) (%a) (%S+) (%S+)")
  local bb, i = {}, 1
  for ch in rows:gmatch(".") do
    local at = ("PNBRQKpnbrqk"):find(ch, 1, true)
    if at then bb[i] = at; i = i + 1 elseif ch ~= "/" then for _ = 1, tonumber(ch) do bb[i] = 0; i = i + 1 end end
  end
  local e = 0
  if ep ~= "-" then e = (8 - tonumber(ep:sub(2, 2))) * 8 + ep:byte(1) - 96 end
  return { b = bb, turn = who == "w" and 1 or 2, cr = cr == "-" and "" or cr, ep = e, half = 0 }
end
local function tree(st, depth)                            -- how many games of this many moves there are from here
  local ms = C.moves(st)
  if depth == 1 then return #ms end
  local n = 0
  for _, m in ipairs(ms) do n = n + tree(C.play(st, m), depth - 1) end
  return n
end
s = C.start()
check("chess: twenty opening moves", #C.moves(s) == 20)
check("chess: the right number of games three moves deep", tree(s, 3) == 8902)
local busy = fen("r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq -")
check("chess: castling, pins and checks all counted right", #C.moves(busy) == 48 and tree(busy, 2) == 2039)
local ending = fen("8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w - -")
check("chess: taking in passing counted right", #C.moves(ending) == 14 and tree(ending, 3) == 2812)
local function go(st, from, to) for _, m in ipairs(C.moves(st)) do if m.from == from and m.to == to then return C.play(st, m), m end end end
s = go(go(go(go(C.start(), 54, 46), 13, 29), 55, 39), 4, 40)   -- f3 e5 g4 Qh4
local co = C.over(s)
check("chess: the quickest checkmate there is", co and co.winner == 2 and co.why == "checkmate")
s = go(busy, 61, 63)
check("chess: castling moves the rook too", s.b[63] == 6 and s.b[62] == 4 and s.b[64] == 0 and not s.cr:find("[KQ]") and s.cr == "kq")
s = fen("4k3/8/8/8/3p4/8/4P3/4K3 w - -")
s = go(s, 53, 37)                                         -- e2-e4, past the black pawn on d4
local s2, em = go(s, 36, 45)
check("chess: a pawn taken in passing is gone", s.ep == 45 and em and em.ep == 37 and s2.b[37] == 0 and s2.b[45] == 7)
s = go(fen("4k3/P7/8/8/8/8/8/4K3 w - -"), 9, 1)
check("chess: a pawn on the far row is a queen", s.b[1] == 5)
co = C.over(fen("7k/5Q2/6K1/8/8/8/8/8 b - -"))
check("chess: stalemate is a draw", co and co.winner == 0)
co = C.over(fen("7k/8/6K1/8/8/8/8/5B2 b - -"))
check("chess: a king and a bishop cannot win", co and co.winner == 0 and co.why:find("not enough"))
local chk = fen("4k3/8/8/8/8/8/3PPP2/q3K3 w - -")          -- a queen checks along the back row: no pawn can help
local pawns = 0
for _, m in ipairs(C.moves(chk)) do if m.from ~= 61 then pawns = pawns + 1 end end
check("chess: in check, only moves that end it, and the bar says so", C.alert(chk) == "Check!" and pawns == 0 and C.alert(C.start()) == nil)
GAME = C
mv = BG.Best(fen("4k3/8/8/3q4/8/8/8/3RK3 w - -"), 2)
check("chess: the tablet takes a queen left hanging", mv.from == 60 and mv.to == 28)
mv = BG.Best(fen("6k1/5ppp/8/8/8/8/8/R3K3 w - -"), 2)
check("chess: the tablet gives checkmate when it can", mv.from == 57 and mv.to == 1)
for g = 1, 5 do
  local st, n = C.start(), 0
  while not C.over(st) and n < 300 do
    local ms = C.moves(st)
    st = C.play(st, ms[math.random(#ms)])
    local kings = 0
    for i = 1, 64 do if st.b[i] == 6 or st.b[i] == 12 then kings = kings + 1 end end
    assert(kings == 2, "a king has gone")
    assert(not C.check(st, 3 - st.turn), "a king left in check")
    n = n + 1
  end
end
check("chess: five random games stay legal", true)

-- ---- Battleships
local W = dofile(arg[1] .. "/src/battleships.lua")
local good = true
for g = 1, 20 do
  local st = W.start()
  local per = {}
  for i = 1, 64 do if st.b[i] ~= 0 then per[st.b[i]] = (per[st.b[i]] or 0) + 1 end end
  for k, len in ipairs(W.fleet) do if per[k] ~= len then good = false end end
end
check("battleships: five ships, each its full length, none on another", good)
s = W.start({ two = true })
local ship, sea
for i = 1, 64 do if s.b[i] == 4 and not ship then ship = i end if s.b[i] == 0 and not sea then sea = i end end
t = W.play(s, { to = ship })
check("battleships: a hit scores and earns another go", t.hit and t.score[1] == 1 and t.turn == 1 and #W.moves(t) == 63)
for i = 1, 64 do if s.b[i] == 4 and i ~= ship then t = W.play(t, { to = i }) end end
check("battleships: every square of a ship hit sinks it", t.sunk == 2 and t.down[4] == 1 and W.tile(t, ship) ~= W.tile(W.play(s, { to = ship }), ship))
t = W.play(t, { to = sea })
check("battleships: a miss passes the turn", not t.hit and t.turn == 2 and W.piece(t, sea) == "•")
s = W.start()
local shots = 0
for i = 1, 64 do if not W.over(s) then s = W.play(s, { to = i }); shots = shots + 1 end end
check("battleships: all sunk ends it, shots counted", W.over(s) and W.over(s).text:find(shots .. " shots") ~= nil and #W.moves(s) == 0)

-- ---- Solitaire
local S = dofile(arg[1] .. "/src/solitaire.lua")
s = S.start()
check("solitaire: thirty-two pegs, the middle empty, four first jumps", S.left(s) == 32 and s.b[25] == 0 and #S.moves(s) == 4 and #s.b == 49)
t = S.play(s, S.moves(s)[1])
check("solitaire: a jump takes one peg off", S.left(t) == 31)
for g = 1, 20 do
  local st = S.start()
  while not S.over(st) do local ms = S.moves(st) st = S.play(st, ms[math.random(#ms)]) end
  assert(S.left(st) >= 1 and S.over(st).text, "a game that did not end properly")
  for i = 1, 49 do assert((st.b[i] == -1) == (s.b[i] == -1), "a peg off the board") end
end
check("solitaire: twenty random games end", true)

-- ---- Sliding puzzle
local L = dofile(arg[1] .. "/src/slide.lua")
for _, n in ipairs(L.sizes) do
  local st = L.start({ size = n })
  local seen, all = {}, true
  for _, v in ipairs(st.b) do seen[v] = true end
  for v = 0, n * n - 1 do if not seen[v] then all = false end end
  check("slide " .. n .. ": every tile once, mixed up, something to slide", #st.b == n * n and all and not L.over(st) and #L.moves(st) >= 2)
end
s = { b = { 1, 2, 3, 4, 5, 6, 7, 0, 8 }, n = 3, turn = 1, count = 0 }
check("slide: only tiles beside the gap can go", #L.moves(s) == 3)
t = L.play(s, { to = 9 })
check("slide: in order ends it, moves counted", t.b[8] == 8 and t.b[9] == 0 and L.over(t) and L.over(t).text == "Solved, in 1 move." and #L.moves(t) == 0)

-- ---- Oops: a move taken back, with the tablet's answer to it
GAMES = { N, P }
BG.mode, BG.voice, BG.scan = "tablet", false, false
BG.Use("noughts")
BG.Play({ to = 5 })
check("oops: the tablet is about to answer", BG.think ~= nil and BG.state.turn == 2 and #BG.hist == 1)
for k = 1, 8 do BG.Tick() end
local marks = 0 for i = 1, 9 do if BG.state.b[i] ~= 0 then marks = marks + 1 end end
check("oops: it has answered", marks == 2 and BG.state.turn == 1 and #BG.hist == 2)
BG.Oops()
marks = 0 for i = 1, 9 do if BG.state.b[i] ~= 0 then marks = marks + 1 end end
check("oops: both moves are taken back, and it is the player's turn", marks == 0 and BG.state.turn == 1 and #BG.hist == 0 and BG.mine and #BG.past == 0)
BG.Play({ to = 1 })
BG.Oops()
check("oops: taken back while the tablet was still thinking", BG.think == nil and BG.state.b[1] == 0 and BG.state.turn == 1)
BG.mode = "friend"
BG.Play({ to = 1 }) BG.Play({ to = 2 })
BG.Oops()
check("oops: with a friend, one move at a time", BG.state.b[1] == 1 and BG.state.b[2] == 0 and BG.state.turn == 2 and #BG.hist == 1)
for _, i in ipairs({ 5, 3, 9, 7, 2 }) do BG.Play({ to = i }) end     -- crosses on 1 3 7, noughts on 5 9 2: crosses win down the left
BG.Play({ to = 4 })
check("oops: a game that has ended", BG.phase == "over")
BG.Oops()
check("oops: ... can be taken back too", BG.phase ~= "over" and BG.state.b[4] == 0 and N.over(BG.state) == nil)
GAME = P
BG.Use("pairs")
BG.Play({ to = 1 })
BG.Oops()
check("oops: not where something is hidden", BG.state.up[1] == 1)

-- ---- Chess, as the server's chess program is asked about it
do
  local C = dofile(arg[1] .. "/src/chess.lua")
  local s0 = C.start()
  check("chess fen: the start", C.fen(s0) == "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")
  local e4
  for _, m in ipairs(C.moves(s0)) do if m.from == 53 and m.to == 37 then e4 = m end end
  local s1 = C.play(s0, e4)
  check("chess fen: after e4, with the square skipped", C.fen(s1) == "rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1")
  local url = C.remote(s1, { skill = 9 })
  check("chess: the address asked", url:find("skill=9", 1, true) and url:find("fen=rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR%20b%20KQkq%20e3%200%201", 1, true) and not url:find(" "))
  check("chess: its own levels ask nobody", C.remote(s1, { own = 2 }) == nil)
  local m = C.answer(s1, '{"fen":"' .. C.fen(s1) .. '","move":"e7e5","skill":9}')
  check("chess: an answer becomes a move", m and m.from == 13 and m.to == 29)
  local n, why = C.answer(s1, '{"fen":"' .. C.fen(s0) .. '","move":"e2e4"}')
  check("chess: an answer about another position is set aside", n == nil and why == "other")
  check("chess: a move that cannot be made is no answer", C.answer(s1, '{"fen":"' .. C.fen(s1) .. '","move":"e7e2"}') == nil)
  check("chess: busy is no answer", C.answer(s1, '{"error":"busy"}') == nil)
end
print(ok .. " passed, " .. bad .. " failed")
os.exit(bad == 0 and 0 or 1)
