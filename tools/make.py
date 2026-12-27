#!/usr/bin/env python3
"""Write BoredGames.vml from its parts: the sixty-four tiles (drawn here, not by hand), the engine (src/engine.lua)
and the games (a file of rules each in src/: GAMES below). The parts are plain Lua files so that the rules can be tested on their own
(tests/rules.lua). Run it after changing either:   python3 tools/make.py"""
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent
VERSION = "0.6.0"
GAMES = ["draughts", "four", "pairs", "reversi", "noughts", "chess", "battleships", "solitaire", "slide"]
# (src/<name>.lua each: the first is the one a new tablet opens on)
TILE, GAP, LEFT, TOP = 42, 2, 5, 52


def ctl(kind, name, **p):
    return "\n".join([f"@{kind} {name}", "Parent=c"] + [f"{k.replace('_', '.')}={v}" for k, v in p.items()]) + "\n"


def script(name, body):
    return f"@Script {name}\nInterpreter=lua\n<<LUA\n{body.strip()}\nLUA\n"


parts = [f"""# BoredGames: board games played with one press, a touch, or a key. This file is written by tools/make.py from
# src/engine.lua (the board, the choosing, the tablet's own play) and a file of rules for each game (src/draughts.lua,
# four.lua, chess.lua and the rest): change those, not this.

@Window BoredGames
Title=BoredGames
Version={VERSION}
Icon=boredgames.png
Width=360
Height=640
OnOpened=Start
OnKeyDown=Key

@Canvas c
Parent=BoredGames
Background=#1C1917
""",
         ctl("Button", "btnGame", Canvas_Left=5, Canvas_Top=6, Width=232, Height=40, FontSize=20, FontWeight="Bold", CornerRadius=10,
             Background="#292524", Foreground="#99F6E4", Content="Draughts   ›", ToolTip="Another game", OnClick="Game"),
         ctl("Button", "btnSize", Canvas_Left=243, Canvas_Top=6, Width=112, Height=40, FontSize=15, CornerRadius=10,
             Background="#292524", Foreground="#E7E5E4", Content="4 by 4", IsVisible="false", ToolTip="Bigger or smaller", OnClick="Size")]
for i in range(64):
    r, c = divmod(i, 8)
    parts.append(ctl("Button", f"q{i + 1}", Canvas_Left=LEFT + c * (TILE + GAP), Canvas_Top=TOP + r * (TILE + GAP), Width=TILE, Height=TILE,
                     FontSize=26, CornerRadius=6, Background="#57534E" if (r + c) % 2 else "#D6D3D1", Foreground="#FAFAF9",
                     Content="", OnClick="Tile"))
below = TOP + 8 * (TILE + GAP) + 6
parts += [
    ctl("Button", "btnPress", Canvas_Left=5, Canvas_Top=below, Width=350, Height=58, FontSize=15, CornerRadius=10, Background="#292524",
        Foreground="#E7E5E4", Content="", OnClick="Press"),
    ctl("Button", "btnNew", Canvas_Left=5, Canvas_Top=below + 68, Width=100, Height=44, FontSize=14, CornerRadius=10, Background="#0F766E",
        Foreground="#FFFFFF", Content="New game", OnClick="New"),
    ctl("Button", "btnOops", Canvas_Left=109, Canvas_Top=below + 68, Width=68, Height=44, FontSize=15, CornerRadius=10, Background="#B45309",
        Foreground="#FFFFFF", Content="Oops", ToolTip="Take the last move back", OnClick="Oops"),
    ctl("Button", "btnMode", Canvas_Left=183, Canvas_Top=below + 68, Width=172, Height=44, FontSize=15, CornerRadius=10, Background="#292524",
        Foreground="#E7E5E4", Content="Against: the tablet", OnClick="Mode"),
    ctl("Button", "btnScan", Canvas_Left=5, Canvas_Top=below + 118, Width=172, Height=44, FontSize=15, CornerRadius=10, Background="#292524",
        Foreground="#E7E5E4", Content="One press: on", OnClick="Scan"),
    ctl("Button", "btnVoice", Canvas_Left=183, Canvas_Top=below + 118, Width=172, Height=44, FontSize=15, CornerRadius=10, Background="#292524",
        Foreground="#E7E5E4", Content="Say moves: on", OnClick="Voice"),
    ctl("TextBlock", "lblLog", Canvas_Left=8, Canvas_Top=below + 166, Width=344, Height=36, FontSize=11, Foreground="#A8A29E",
        TextWrapping="Wrap", Text=""),
    ctl("Button", "btnLog", Canvas_Left=243, Canvas_Top=608, Width=112, Height=26, FontSize=11, CornerRadius=8, Background="#292524",
        Foreground="#A8A29E", Content="List moves: off", OnClick="LogOn"),
    ctl("TextBlock", "lblFoot", Canvas_Left=10, Canvas_Top=614, Width=228, Height=18, FontSize=11, Foreground="#78716C",
        Text=f"BoredGames {VERSION}  ·  made with Visualised"),
    ctl("Timer", "tmr", Interval=100, IsEnabled="false", OnTick="Tick"),
]
games = "\n".join(f"GAMES[#GAMES + 1] = (function()\n{(HERE / 'src' / (g + '.lua')).read_text(encoding='utf-8')}\nend)()" for g in GAMES)
engine = (HERE / "src/engine.lua").read_text(encoding="utf-8")
parts += [
    script("Start", f"-- the games: each its rules, and nothing else\nGAMES = {{}}\n{games}\n\n{engine}\nBG.Open()"),
    script("Tile", """-- a tile touched: with one press on, any touch is the press; otherwise it is that tile
local i = tonumber(((Vml("GetSetting", "event_control") or ""):match("^q(%d+)$")) or "")
if BG.phase == "over" then return end                    -- (a finished board is for looking at: the bar starts the next game)
if BG.scan then BG.Press() elseif i then BG.Touch(i) end"""),
    script("Press", "BG.Press()"),
    script("Tick", "BG.Tick()"),
    script("New", "BG.New()"),
    script("Oops", "BG.Oops()"),
    script("Game", "BG.Next()"),
    script("LogOn", """BG.showlog = not BG.showlog
Vml("SetSetting", "bg.log", BG.showlog and "on" or "off")
BG.Labels()
BG.Log()"""),
    script("Size", "BG.Size()"),
    script("Remote", "BG.Remote(args[1], args[2])"),        # (the answer to a move asked of the server: Fetch runs this)
    script("Mode", """BG.mode = BG.mode == "tablet" and "friend" or "tablet"
Vml("SetSetting", "bg.mode", BG.mode)
BG.Labels()
if GAME.alone then BG.New() else BG.Turn() end           -- (one player or two is part of the game itself: a new one)"""),
    script("Scan", """BG.scan = not BG.scan
Vml("SetSetting", "bg.scan", BG.scan and "on" or "off")
BG.Labels()
BG.Turn()"""),
    script("Voice", """BG.voice = not BG.voice
Vml("SetSetting", "bg.voice", BG.voice and "on" or "off")
BG.Labels()
if BG.voice then Vml("Speak", "Moves will be said aloud.") end"""),
    script("Key", """-- a key is a press (a switch plugged in through a switch interface types Space or Enter); held down, still one
if (Vml("GetSetting", "event_repeat") or "") == "true" then return end
local key = Vml("GetSetting", "event_key") or ""
if key == " " or key == "Space" or key == "Enter" or key == "Return" then BG.Press() end"""),
]
(HERE / "BoredGames.vml").write_text("\n".join(parts), encoding="utf-8")
print(f"BoredGames.vml: {VERSION}, {sum(p.startswith('@Button q') for p in parts)} tiles")
