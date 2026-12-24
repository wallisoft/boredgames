-- BoredGames: the engine. One board of sixty-four tiles, played on by whatever game file is loaded (GAME: start,
-- moves, play, over, and how to draw and say things). The engine draws the board, offers only the moves that can be
-- made, takes a choice by a touch on a tile or by one press as a highlight steps through them, says each move aloud,
-- plays the other side when asked to, and keeps the game for next time. It knows nothing of any game's rules.
BG = BG or {}
local json = require("dkjson")
local function set(n, p, v) Vml("SetProperty", n, p, v) end
local function keep(k, v) Vml("SetSetting", "bg." .. k, v) end
local function kept(k, d) local v = Vml("GetSetting", "bg." .. k) or "" if v == "" then return d end return v end

BG.STEP, BG.LAPS = 1500, 2                               -- the highlight: how long on each, and how many times round
BG.COL = { light = "#D6D3D1", dark = "#57534E", lit = "#FBBF24", chosen = "#22C55E", can = "#0F766E", to = "#14B8A6", last = "#78716C" }
BG.MARK = { "#FAFAF9", "#1C1917" }                       -- player 1's pieces and player 2's
BG.shown = {}

function BG.Status(text) set("btnPress", "Content", text) end   -- (the bar under the board: what to do, and the press itself)
function BG.Say(text) if BG.voice then Vml("Speak", text) end end

-- ---- drawing: only the tiles that have changed
function BG.Draw()
  local s, lit, froms, tos = BG.state, BG.Lit(), {}, {}
  if BG.phase == "piece" then for _, i in ipairs(BG.cands) do froms[i] = true end end
  if BG.phase == "to" then for _, i in ipairs(BG.cands) do tos[i] = true end end
  for i = 1, 64 do
    local mark, whose = GAME.piece(s, i)
    local bg = GAME.dark(i) and BG.COL.dark or BG.COL.light
    if s.last and (s.last[1] == i or s.last[2] == i) then bg = BG.COL.last end
    if BG.mine and froms[i] then bg = BG.COL.can end
    if tos[i] then bg = BG.COL.to end
    if BG.from == i then bg = BG.COL.chosen end
    if lit == i then bg = BG.COL.lit end
    local key = (mark or "") .. (whose or 0) .. bg
    if BG.shown[i] ~= key then
      BG.shown[i] = key
      set("q" .. i, "Content", mark or "")
      set("q" .. i, "Foreground", BG.MARK[whose or 1])
      set("q" .. i, "Background", bg)
    end
  end
end

-- ---- whose turn, and what they may do
function BG.Turn()
  local s = BG.state
  keep("state", json.encode({ game = GAME.id, s = s, mode = BG.mode }))
  BG.moves = GAME.moves(s)
  BG.from, BG.phase, BG.cands, BG.step = nil, "piece", {}, nil
  local over = GAME.over(s, BG.moves)
  if over then
    BG.phase, BG.mine = "over", false
    BG.Draw()
    local text = GAME.players[over.winner] .. " wins: " .. over.why .. "."
    BG.Status(text .. "  New game?")
    BG.Say(text)
    return
  end
  BG.mine = not (BG.mode == "tablet" and s.turn == 2)     -- (the tablet plays the second side)
  local seen = {}
  for _, m in ipairs(BG.moves) do if not seen[m.from] then seen[m.from] = true; BG.cands[#BG.cands + 1] = m.from end end
  table.sort(BG.cands)
  BG.Draw()
  if BG.mine then
    BG.Status(GAME.players[s.turn] .. " to move. " .. (BG.scan and "Press to choose a piece." or "Touch a piece."))
  else
    BG.Status(GAME.players[s.turn] .. " is thinking...")
    BG.think = 700                                         -- (a moment, so the last move can be seen first)
    BG.Clock()
  end
end

function BG.Play(m)
  local before = BG.state
  BG.state = GAME.play(before, m)
  BG.Say(GAME.say(before, m, BG.state))
  BG.Turn()
end

function BG.New()
  BG.state = GAME.start()
  BG.shown = {}
  BG.Turn()
  BG.Say("New game. " .. GAME.players[BG.state.turn] .. " to move.")
end

-- ---- choosing: a piece, then where it goes
function BG.Pick(i)                                      -- this piece (one of those that can move)
  BG.from, BG.phase, BG.cands, BG.step = i, "to", {}, nil
  local seen = {}
  for _, m in ipairs(BG.moves) do
    if m.from == i and not seen[m.to] then seen[m.to] = true; BG.cands[#BG.cands + 1] = m.to end
  end
  table.sort(BG.cands)
  BG.Draw()
  BG.Status(BG.scan and "Press to choose where it goes." or "Touch where it goes (or the piece, to put it back).")
end
function BG.Unpick()
  local s = BG.state
  BG.from, BG.phase, BG.cands, BG.step = nil, "piece", {}, nil
  local seen = {}
  for _, m in ipairs(BG.moves) do if not seen[m.from] then seen[m.from] = true; BG.cands[#BG.cands + 1] = m.from end end
  table.sort(BG.cands)
  BG.Draw()
  BG.Status(GAME.players[s.turn] .. " to move. " .. (BG.scan and "Press to choose a piece." or "Touch a piece."))
end
function BG.Go(to)                                       -- the chosen piece, to there (of several ways, the one that takes most)
  local best
  for _, m in ipairs(BG.moves) do
    if m.from == BG.from and m.to == to and (not best or #m.takes > #best.takes) then best = m end
  end
  if best then BG.Play(best) end
end
local function has(list, i) for _, v in ipairs(list) do if v == i then return true end end return false end

-- A touch on a tile, when tiles are being touched directly.
function BG.Touch(i)
  if BG.phase == "over" or not BG.mine then return end
  if BG.phase == "piece" then
    if has(BG.cands, i) then BG.Pick(i)
    elseif GAME.piece(BG.state, i) then BG.Status(#BG.moves > 0 and #BG.moves[1].takes > 0 and "A piece must be taken: choose one that can." or "That one can't move. Choose a lit one.") end
  elseif i == BG.from then BG.Unpick()
  elseif has(BG.cands, i) then BG.Go(i)
  else
    local froms = {}
    for _, m in ipairs(BG.moves) do froms[m.from] = true end
    if froms[i] then BG.Pick(i) end
  end
end

-- ---- one press: a highlight steps through what can be chosen; a press takes the one it is on
function BG.Lit()
  if not BG.step then return nil end
  if BG.phase == "to" and BG.step.at > #BG.cands then return BG.from end   -- (last in the round: put it back)
  return BG.cands[BG.step.at]
end
function BG.Round() return #BG.cands + (BG.phase == "to" and 1 or 0) end
function BG.Press()
  if BG.phase == "over" then return BG.New() end
  if not BG.mine then return end
  if not BG.step then                                    -- at rest: start stepping
    BG.step = { at = 1, left = BG.STEP, laps = 0 }
    BG.Draw()
    BG.Clock()
    return
  end
  local lit = BG.Lit()
  BG.step = nil
  if BG.phase == "piece" then
    BG.Pick(lit)
    if #BG.cands == 1 then return BG.Go(BG.cands[1]) end   -- (only one place it can go: no need to ask)
    BG.step = { at = 1, left = BG.STEP, laps = 0 }
    BG.Draw()
    BG.Clock()
  elseif lit == BG.from then BG.Unpick()
  else BG.Go(lit) end
end

-- ---- the clock: ten times a second while a highlight is moving or the tablet is thinking
function BG.Clock() set("tmr", "IsEnabled", (BG.step or BG.think) and "true" or "false") end
function BG.Tick()
  if BG.think then
    BG.think = BG.think - 100
    if BG.think <= 0 then
      BG.think = nil
      BG.Clock()
      local m = BG.Best(BG.state, BG.level)
      if m then BG.Play(m) end
    end
    return
  end
  local st = BG.step
  if not st then return BG.Clock() end
  st.left = st.left - 100
  if st.left > 0 then return end
  st.left, st.at = BG.STEP, st.at + 1
  if st.at > BG.Round() then
    st.at, st.laps = 1, st.laps + 1
    if st.laps >= BG.LAPS then                           -- nobody pressed: back to rest
      BG.step = nil
      BG.Draw()
      BG.Clock()
      return
    end
  end
  BG.Draw()
end

-- ---- the tablet's own play: any game that can say how good a board is (GAME.score) can be played against
local function search(s, depth, a, b, me)
  local moves = GAME.moves(s)
  if #moves == 0 then return s.turn == me and -100000 - depth or 100000 + depth end
  if depth == 0 then return GAME.score(s, me) end
  if s.turn == me then
    local best = -1e9
    for _, m in ipairs(moves) do
      best = math.max(best, search(GAME.play(s, m), depth - 1, a, b, me))
      a = math.max(a, best)
      if a >= b then break end
    end
    return best
  end
  local best = 1e9
  for _, m in ipairs(moves) do
    best = math.min(best, search(GAME.play(s, m), depth - 1, a, b, me))
    b = math.min(b, best)
    if a >= b then break end
  end
  return best
end
-- The move it likes best, looking `level` moves ahead; of equals, any (so no two games are alike).
function BG.Best(s, level)
  local moves, best, pick = GAME.moves(s), -1e9, {}
  for _, m in ipairs(moves) do
    local v = (level or 2) <= 0 and 0 or search(GAME.play(s, m), (level or 2) - 1, -1e9, 1e9, s.turn)
    if v > best then best, pick = v, { m } elseif v == best then pick[#pick + 1] = m end
  end
  return pick[math.random(#pick)]
end

-- ---- the buttons under the board
function BG.Labels()
  set("btnMode", "Content", BG.mode == "tablet" and "Against: the tablet" or "Against: a friend here")
  set("btnScan", "Content", BG.scan and "One press: on" or "One press: off")
  set("btnVoice", "Content", BG.voice and "Say moves: on" or "Say moves: off")
end
function BG.Open()
  BG.mode = kept("mode", "tablet")
  BG.scan = kept("scan", "on") == "on"
  BG.voice = kept("voice", "on") == "on"
  BG.level = tonumber(kept("level", "2")) or 2
  math.randomseed(os.time())
  BG.Labels()
  local saved = json.decode(kept("state", "")) or {}
  if saved.game == GAME.id and type(saved.s) == "table" and type(saved.s.b) == "table" and #saved.s.b == 64 then
    BG.state, BG.shown = saved.s, {}
    BG.Turn()
  else
    BG.New()
  end
end
