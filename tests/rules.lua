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
print(ok .. " passed, " .. bad .. " failed")
os.exit(bad == 0 and 0 or 1)
