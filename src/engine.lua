-- BoredGames: the engine. Up to sixty-four tiles, laid out as whatever grid the game asks for, and played on by
-- whichever game file is loaded (GAME: start, moves, play, over, and how to draw and say things). The engine draws the
-- board, offers only the moves that can be made, takes a choice by a touch on a tile or by one press as a highlight
-- steps through them, says each move aloud, plays the other side when asked to, and keeps each game for next time.
-- It knows nothing of any game's rules.
--
-- A move is { to = tile } (drop a counter, turn a card) or { from = tile, to = tile } (move a piece: the piece is
-- chosen first, then where it goes). A game may also give: size(s) -> columns, rows; look = colours; tile(s, i) -> a
-- tile's own colour; aim(s, i) -> the move a touch on tile i means; score(s, me) for the tablet's play, and level (how
-- far it looks ahead); alone = true (no tablet opponent: one player, or two taking turns); hidden = true (something is kept from the players, so no move can be
-- taken back); solo = true (one player only:
-- the button that chooses who to play is put away); sizes = { ... } to choose from.
BG = BG or {}
local json = require("dkjson")
local function set(n, p, v) Vml("SetProperty", n, p, v) end
local function keep(k, v) Vml("SetSetting", "bg." .. k, v) end
local function kept(k, d) local v = Vml("GetSetting", "bg." .. k) or "" if v == "" then return d end return v end

BG.STEP, BG.LAPS = 1500, 2                               -- the highlight: how long on each, and how many times round
BG.ROWS_OVER = 8                                         -- more choices than this: the highlight steps by row first
BG.BOARD = { left = 5, top = 52, side = 350, gap = 2 }   -- where the tiles go (make.py draws the same square)
BG.COL0 = { light = "#D6D3D1", dark = "#57534E", lit = "#FBBF24", chosen = "#22C55E", can = "#0F766E", to = "#14B8A6", last = "#78716C",
            marks = { "#FAFAF9", "#1C1917" } }           -- (marks: player 1's pieces and player 2's)
BG.COL, BG.shown, BG.ringed, BG.tile, BG.cols, BG.rows, BG.n = BG.COL0, {}, {}, 42, 8, 8, 64

-- The bar under the board: what to do, and the press itself. In a game whose sides are colours (GAME.tint) its words
-- and its edge are the colour of whoever they are about, so "Red to move" is red: no remembering who is which.
function BG.Status(text, who)
  set("btnPress", "Content", text)
  local c = (GAME.tint and who and who > 0 and BG.COL.marks[who]) or "#E7E5E4"
  if BG.barcol ~= c then
    BG.barcol = c
    set("btnPress", "Foreground", c)
    set("btnPress", "BorderBrush", c)
    set("btnPress", "BorderThickness", c == "#E7E5E4" and "0" or "3")
  end
end
function BG.Say(text) if BG.voice and text and text ~= "" then Vml("Speak", text) end end
local function has(list, i) for _, v in ipairs(list) do if v == i then return true end end return false end
local function row(i) return math.floor((i - 1) / BG.cols) + 1 end

-- ---- the tiles: as many as the game's grid, as big as fits the square; the rest put away
function BG.Layout()
  local c, r = 8, 8
  if GAME.size then c, r = GAME.size(BG.state) end
  if c == BG.cols and r == BG.rows and BG.laid == GAME.id then return end
  BG.cols, BG.rows, BG.n, BG.laid, BG.shown, BG.ringed = c, r, c * r, GAME.id, {}, {}
  local B = BG.BOARD
  local t = math.floor((B.side + B.gap) / math.max(c, r)) - B.gap
  BG.tile = t
  local x0 = B.left + math.floor((B.side - (c * (t + B.gap) - B.gap)) / 2)
  local y0 = B.top + math.floor((B.side - (r * (t + B.gap) - B.gap)) / 2)
  for i = 1, 64 do
    local q = "q" .. i
    if i <= BG.n then
      local rr, cc = math.floor((i - 1) / c), (i - 1) % c
      set(q, "Canvas.Left", tostring(x0 + cc * (t + B.gap)))
      set(q, "Canvas.Top", tostring(y0 + rr * (t + B.gap)))
      set(q, "Width", tostring(t))
      set(q, "Height", tostring(t))
      set(q, "FontSize", tostring(math.floor(t * (GAME.scale or 0.6))))
      set(q, "CornerRadius", tostring(GAME.round and math.floor(t / 2) or 6))   -- (round: the tile itself is the counter)
      set(q, "BorderThickness", "0")
      set(q, "IsVisible", "true")
    else
      set(q, "IsVisible", "false")
    end
  end
end

-- ---- drawing: only the tiles that have changed
function BG.Draw()
  local s, lit, cands, C = BG.state, BG.Lit(), {}, BG.COL
  if BG.mine then for _, i in ipairs(BG.cands) do cands[i] = true end end
  for i = 1, BG.n do
    local mark, whose = GAME.piece(s, i)
    local own = GAME.tile and GAME.tile(s, i)              -- (a tile the game colours itself, a card showing, keeps its colour)
    local bg = own or (GAME.dark(i) and C.dark or C.light)
    if s.last and has(s.last, i) and not own then bg = C.last end
    if cands[i] and not own then bg = BG.phase == "piece" and C.can or C.to end
    if BG.from == i then bg = C.chosen end
    if lit[i] then bg = C.lit end
    -- An edge round a tile: white and thick round the line that won it (a tile with a colour of its own keeps that
    -- colour; any other turns green); thin, in the game's own colour (look.edge), round a place that can be played.
    local won = (BG.won and has(BG.won, i)) and true or false
    if won and not own then bg = C.chosen end
    local ring = (won and own) and "won" or ((cands[i] and not own and C.edge and not lit[i]) and "can" or "")
    if (BG.ringed[i] or "") ~= ring then
      BG.ringed[i] = ring
      set("q" .. i, "BorderBrush", ring == "can" and C.edge or "#FFFFFF")
      set("q" .. i, "BorderThickness", ring == "won" and tostring(math.max(3, math.floor(BG.tile / 9))) or (ring == "can" and "2" or "0"))
    end
    local key = (mark or "") .. (whose or 0) .. bg
    if BG.shown[i] ~= key then
      BG.shown[i] = key
      set("q" .. i, "Content", mark or "")
      set("q" .. i, "Foreground", C.marks[whose or 1])
      set("q" .. i, "Background", bg)
    end
  end
end

-- ---- whose turn, and what they may do
local function ask()
  local what = BG.phase == "piece" and (GAME.words and GAME.words.piece or "a piece") or (GAME.words and GAME.words.to or "where it goes")
  local you = (BG.mode == "tablet" and not GAME.alone) and " (you)" or ""
  local who = (GAME.alone and not BG.state.two) and "" or (GAME.players[BG.state.turn] .. you .. " to move. ")
  if BG.from then return BG.scan and "Press to choose where it goes." or "Touch where it goes (or the piece, to put it back)." end
  -- (a game may have something that must be said first, alert(s): in chess, that the player is in check, which is why
  --  only some pieces can move)
  local warn = GAME.alert and GAME.alert(BG.state)
  return (warn and (warn .. " ") or who) .. (BG.scan and "Press to choose " or "Touch ") .. what .. "."
end
local function choices()                                 -- what can be chosen now: pieces that can move, or places to go
  BG.from, BG.cands, BG.step = nil, {}, nil
  local two = BG.moves[1] and BG.moves[1].from
  BG.phase = two and "piece" or "to"
  local seen = {}
  for _, m in ipairs(BG.moves) do
    local i = two and m.from or m.to
    if not seen[i] then seen[i] = true; BG.cands[#BG.cands + 1] = i end
  end
  table.sort(BG.cands, GAME.sweep == "columns" and function(a, b)
    local ca, cb = (a - 1) % BG.cols, (b - 1) % BG.cols
    if ca ~= cb then return ca < cb end
    return a < b
  end or nil)
end

function BG.Turn()
  local s = BG.state
  keep("state." .. GAME.id, json.encode({ s = s, hist = BG.hist }))
  BG.Layout()
  BG.moves = GAME.moves(s)
  BG.won = nil
  BG.Log()
  local over = GAME.over(s, BG.moves)
  if over then
    -- The board stays as it ended, the winning line lit, until a new game is asked for on the bar or the New game
    -- button (never by a touch on the board, and not in the first moments: a press meant as a move must not wipe it).
    BG.phase, BG.mine, BG.from, BG.cands, BG.step = "over", false, nil, {}, nil
    BG.won, BG.overAt = over.line, os.time()
    BG.Draw()
    local text = over.text or ((over.winner or 0) == 0 and ("A draw: " .. over.why .. ".") or (GAME.players[over.winner] .. " wins: " .. over.why .. "."))
    BG.Status(text .. "  Again?", over.winner)             -- (short: the bar is one line)
    BG.Say(text)
    return
  end
  BG.mine = GAME.alone or not (BG.mode == "tablet" and s.turn == 2)     -- (the tablet plays the second side)
  choices()
  BG.Draw()
  if BG.mine then
    BG.Status(ask(), s.turn)
  else
    BG.Status(GAME.players[s.turn] .. " (the tablet) is thinking...", s.turn)
    BG.think = 700                                         -- (a moment, so the last move can be seen first)
    BG.Clock()
  end
end

function BG.Play(m)
  local before = BG.state
  BG.past[#BG.past + 1] = { s = before, n = #BG.hist }     -- (kept, so that it can be taken back: Oops)
  if #BG.past > 60 then table.remove(BG.past, 1) end
  BG.state = GAME.play(before, m)
  if GAME.note then BG.hist[#BG.hist + 1] = GAME.note(before, m, BG.state) end
  BG.Say(GAME.say and GAME.say(before, m, BG.state))
  BG.Turn()
end

function BG.New()
  if BG.hist and #BG.hist > 0 then keep("last." .. GAME.id, table.concat(BG.hist, " ")) end   -- (the game just ended can still be read)
  BG.state = GAME.start({ size = tonumber(kept("size." .. GAME.id, "")), two = BG.mode == "friend" })
  BG.shown, BG.hist, BG.past, BG.wait, BG.think = {}, {}, {}, nil, nil
  BG.Turn()
  BG.Say("New game of " .. GAME.name .. ".")
end

-- Oops: the last move taken back. Against the tablet that is the player's own last move and the tablet's answer to it,
-- so it is the player's turn again; with a friend, or alone, just the one move. As often as wanted, back to where this
-- sitting began, and after a game has ended too. Not in a game with something hidden (GAME.hidden): that would be peeping.
function BG.Oops()
  if GAME.hidden then return end
  if #BG.past == 0 then
    if BG.phase ~= "over" then BG.Status("Nothing to take back.") end
    return
  end
  local was
  repeat was = table.remove(BG.past)
  until #BG.past == 0 or GAME.alone or BG.mode ~= "tablet" or was.s.turn ~= 2
  while #BG.hist > was.n do table.remove(BG.hist) end
  BG.state, BG.step, BG.think, BG.from, BG.wait = was.s, nil, nil, nil, nil
  BG.Clock()
  BG.Turn()
  BG.Say("Taken back.")
end

-- ---- the moves so far, under the buttons (a game that gives note()); before the first move, the last game's
function BG.Log()
  local text = ""
  if GAME.note and BG.showlog then                       -- (only when asked for: it is a distraction otherwise)
    if #BG.hist > 0 then text = "Moves: " .. table.concat(BG.hist, " ")
    else
      local last = kept("last." .. GAME.id, "")
      if last ~= "" then text = "Last game: " .. last end
    end
  end
  if #text > 150 then text = "… " .. text:sub(-146) end
  set("lblLog", "Text", text)
end

-- ---- choosing: a piece, then where it goes (or, in a game with no pieces to pick up, just where)
function BG.Pick(i)                                      -- this piece (one of those that can move)
  BG.from, BG.phase, BG.cands, BG.step = i, "to", {}, nil
  local seen = {}
  for _, m in ipairs(BG.moves) do
    if m.from == i and not seen[m.to] then seen[m.to] = true; BG.cands[#BG.cands + 1] = m.to end
  end
  table.sort(BG.cands)
  BG.Draw()
  BG.Status(ask(), BG.state.turn)
end
function BG.Unpick()
  choices()
  BG.Draw()
  BG.Status(ask(), BG.state.turn)
end
function BG.Go(to)                                       -- to there (of several ways, the one that takes most)
  local best
  for _, m in ipairs(BG.moves) do
    if m.from == BG.from and m.to == to and (not best or #(m.takes or {}) > #(best.takes or {})) then best = m end
  end
  if best then BG.Play(best) end
end

-- A touch on a tile, when tiles are being touched directly.
function BG.Touch(i)
  if BG.phase == "over" or not BG.mine then return end
  if GAME.aim then i = GAME.aim(BG.state, i) or i end
  if BG.phase == "piece" then
    if has(BG.cands, i) then BG.Pick(i)
    elseif GAME.piece(BG.state, i) then BG.Status(#BG.moves > 0 and #(BG.moves[1].takes or {}) > 0 and "A piece must be taken: choose one that can." or ((GAME.alert and GAME.alert(BG.state) or "That one can't move.") .. " Choose a lit one.")) end
  elseif BG.from and i == BG.from then BG.Unpick()
  elseif has(BG.cands, i) then BG.Go(i)
  elseif BG.from then
    for _, m in ipairs(BG.moves) do if m.from == i then return BG.Pick(i) end end
  end
end

-- ---- one press: a highlight steps through what can be chosen; a press takes the one it is on. With many to choose
-- from it steps through the rows that hold one first, and then along the row chosen.
local function rows()
  if #BG.cands <= BG.ROWS_OVER then return nil end
  local list, seen = {}, {}
  for _, i in ipairs(BG.cands) do local r = row(i) if not seen[r] then seen[r] = true; list[#list + 1] = r end end
  table.sort(list)
  return list
end
local function along()                                   -- the choices being stepped through one at a time
  if not (BG.step and BG.step.row) then return BG.cands end
  local list = {}
  for _, i in ipairs(BG.cands) do if row(i) == BG.step.row then list[#list + 1] = i end end
  return list
end
function BG.Lit()                                        -- the tiles lit now, as a set
  local lit, st = {}, BG.step
  if not st then return lit end
  local rs = rows()
  if rs and not st.row then
    for _, i in ipairs(BG.cands) do if row(i) == rs[st.at] then lit[i] = true end end
    return lit
  end
  local list = along()
  local i = list[st.at] or BG.from                       -- (last in the round, with a piece in hand: put it back)
  if i then lit[i] = true end
  return lit
end
function BG.Round()
  local rs = rows()
  if rs and not BG.step.row then return #rs end
  return #along() + ((BG.phase == "to" and BG.from) and 1 or 0)
end
local function stepping(rowpick)
  BG.step = { at = 1, left = BG.STEP, laps = 0, row = rowpick }
  BG.Draw()
  BG.Clock()
end
function BG.Press()
  if BG.phase == "over" then
    if os.time() - (BG.overAt or 0) >= 3 then BG.New() end
    return
  end
  if not BG.mine then return end
  local st = BG.step
  if not st then return stepping() end                   -- at rest: start stepping
  local rs = rows()
  if rs and not st.row then                              -- a row chosen: now along it (or its only one, straight off)
    st = { row = rs[st.at], at = 1 }
    BG.step = st
    if #along() > 1 then return stepping(st.row) end
  end
  local i = along()[st.at] or BG.from
  BG.step = nil
  if BG.phase == "piece" then
    BG.Pick(i)
    if #BG.cands == 1 then return BG.Go(BG.cands[1]) end   -- (only one place it can go: no need to ask)
    stepping()
  elseif BG.from and i == BG.from then BG.Unpick()
  else BG.Go(i) end
end

-- ---- the clock: ten times a second while a highlight is moving or the tablet is thinking
function BG.Clock() set("tmr", "IsEnabled", (BG.step or BG.think or BG.wait) and "true" or "false") end
-- The level the tablet plays at, in a game that has levels (its second, unless another has been chosen).
function BG.Lv()
  if not GAME.levels then return nil end
  return GAME.levels[tonumber(kept("level." .. GAME.id, "")) or 2] or GAME.levels[2] or GAME.levels[1]
end
-- The stronger player's answer has come (or has not): its move, or failing that the tablet's own, so a game never
-- stops for want of a connection.
function BG.Remote(answer, problem)
  if not BG.wait then return end                         -- (nobody is waiting: taken back, or a new game)
  local m, why = nil, nil
  if (problem or "") == "" then m, why = GAME.answer(BG.state, answer) end
  if why == "other" then return end                      -- (about a position since left: the right answer is still coming)
  BG.wait = nil
  BG.Clock()
  BG.fell = not m                                        -- (no answer: the tablet's own move, and the level button says so)
  if not m then m = BG.Best(BG.state, GAME.level or 2) end
  BG.Labels()
  if m then BG.Play(m) end
end
function BG.Tick()
  if BG.think then
    BG.think = BG.think - 100
    if BG.think <= 0 then
      BG.think = nil
      BG.Clock()
      local lv = BG.Lv()
      local url = lv and GAME.remote and GAME.remote(BG.state, lv)
      if url then                                          -- a stronger player than the tablet: asked for its move,
        BG.wait = 80                                       -- and waited for up to eight seconds
        BG.Clock()
        Vml("Fetch", url, "", "Remote")
      else
        local m = BG.Best(BG.state, (lv and lv.own) or BG.level or GAME.level or 2)
        if m then BG.Play(m) end
      end
    end
    return
  end
  if BG.wait then
    BG.wait = BG.wait - 1
    if BG.wait <= 0 then BG.Remote("", "no answer in time") end
    return
  end
  local st = BG.step
  if not st then return BG.Clock() end
  st.left = st.left - 100
  if st.left > 0 then return end
  st.left, st.at = BG.STEP, st.at + 1
  if st.at > BG.Round() then
    st.at, st.laps = 1, st.laps + 1
    if st.laps >= BG.LAPS then
      if st.row then return stepping()                   -- nobody pressed along the row: back to the rows
      else                                               -- nobody pressed: back to rest
        BG.step = nil
        BG.Draw()
        BG.Clock()
        return
      end
    end
  end
  BG.Draw()
end

-- ---- the tablet's own play: any game that can say how good a board is (GAME.score) can be played against
local function search(s, depth, a, b, me)
  local moves = GAME.moves(s)
  local over = GAME.over(s, moves)
  if over then
    if (over.winner or 0) == 0 then return 0 end
    return over.winner == me and 100000 + depth or -100000 - depth   -- (sooner wins and later losses are better)
  end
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

-- ---- the buttons, and which game
function BG.Labels()
  set("btnGame", "Content", GAME.name .. "   ›")
  set("btnGame", "FontSize", #GAME.name > 16 and "17" or "20")     -- (a long name, a little smaller: it has to fit)
  if GAME.alone then set("btnMode", "Content", BG.mode == "tablet" and "Players: one" or "Players: two")
  else set("btnMode", "Content", BG.mode == "tablet" and "Against: the tablet" or "Against: a friend here") end
  set("btnMode", "IsVisible", GAME.solo and "false" or "true")
  set("btnOops", "IsVisible", GAME.hidden and "false" or "true")
  set("btnScan", "Content", BG.scan and "One press: on" or "One press: off")
  set("btnVoice", "Content", BG.voice and "Say moves: on" or "Say moves: off")
  set("btnLog", "Content", BG.showlog and "List moves: on" or "List moves: off")
  set("btnLog", "IsVisible", GAME.note and "true" or "false")
  set("btnSize", "IsVisible", (GAME.sizes or GAME.levels) and "true" or "false")
  if GAME.levels then set("btnSize", "Content", BG.Lv().name .. ((BG.fell and BG.Lv().skill) and ": offline" or "")) end
  if GAME.sizes then
    local n = tonumber(kept("size." .. GAME.id, "")) or GAME.sizes[2] or GAME.sizes[1]
    set("btnSize", "Content", n .. " by " .. n)
  end
end
function BG.Size()                                       -- the next size, and a new game at it; or the next level
  if GAME.levels then                                    -- (a level changes how the tablet plays from its next move on)
    local at = 1
    for k, v in ipairs(GAME.levels) do if v == BG.Lv() then at = k end end
    keep("level." .. GAME.id, tostring(at % #GAME.levels + 1))
    BG.fell = nil
    BG.Labels()
    BG.Say(BG.Lv().name)
    return
  end
  if not GAME.sizes then return end
  local n, at = tonumber(kept("size." .. GAME.id, "")) or GAME.sizes[2] or GAME.sizes[1], 1
  for k, v in ipairs(GAME.sizes) do if v == n then at = k end end
  keep("size." .. GAME.id, tostring(GAME.sizes[at % #GAME.sizes + 1]))
  BG.Labels()
  BG.New()
end
function BG.Use(id)                                      -- this game: where it was left, or a new one
  GAME = GAMES[1]
  for _, g in ipairs(GAMES) do if g.id == id then GAME = g end end
  keep("game", GAME.id)
  BG.COL = {}
  for k, v in pairs(BG.COL0) do BG.COL[k] = (GAME.look and GAME.look[k]) or v end
  BG.COL.edge = GAME.look and GAME.look.edge              -- (only a game that asks for it)
  BG.step, BG.think, BG.wait, BG.laid, BG.hist, BG.won, BG.barcol, BG.past = nil, nil, nil, nil, {}, nil, nil, {}
  BG.Labels()
  local saved = json.decode(kept("state." .. GAME.id, "")) or {}
  local s = saved.s
  local fits = type(s) == "table" and type(s.b) == "table"
  if fits then local c, r = 8, 8 if GAME.size then c, r = GAME.size(s) end fits = #s.b == c * r end
  if fits then
    BG.state, BG.shown, BG.hist = s, {}, type(saved.hist) == "table" and saved.hist or {}
    BG.Turn()
  else
    BG.New()
  end
end
function BG.Next()                                       -- the next game on the list
  local at = 1
  for k, g in ipairs(GAMES) do if g.id == GAME.id then at = k end end
  BG.Use(GAMES[at % #GAMES + 1].id)                        -- (which says its name, if it starts a new game)
end
function BG.Open()
  BG.mode = kept("mode", "tablet")
  BG.scan = kept("scan", "on") == "on"
  BG.voice = kept("voice", "on") == "on"
  BG.showlog = kept("log", "off") == "on"                 -- (the moves are kept either way: turning it on shows them)
  BG.level = tonumber(kept("level", ""))
  math.randomseed(os.time())
  BG.Use(kept("game", GAMES[1].id))
end
