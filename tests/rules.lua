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
print(ok .. " passed, " .. bad .. " failed")
os.exit(bad == 0 and 0 or 1)
