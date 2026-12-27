# BoredGames

Board games, card games and quizzes for people who can press one switch, make a sound, or point with their head.
Play alone, with someone in the next room, or with a lounge watching on the telly. Free, and nothing has a timer.

**Status: early, and playable.** Nine games on one engine. Against the tablet, or a friend at the same tablet: Draughts,
Four in a Row, Reversi, Noughts and Crosses and Chess. For one player, or two taking turns: Pairs (two by two up to eight by
eight) and Battleships. For one: Solitaire (the peg game) and the Sliding Puzzle (three sizes). Each by a touch, or by one
press as a highlight steps through what can be done; with many choices it steps by row first. Try it in a browser:
https://boredgames.vml.onl/play/ . Not yet: two tablets sharing a game, the quiz, cards. The site is https://boredgames.vml.onl

    python3 tools/make.py                 writes BoredGames.vml from src/engine.lua and a rules file per game
    lua tests/rules.lua .                 the rules of each game, and the tablet's play, on their own

## Chess, and a stronger player

Chess has five levels (the button beside its name). Gentle and Steady are the tablet's own play, and need nothing.
Club, Strong and Master ask Stockfish, a chess program on our server, for each move
(`server/stockfish.php`: a copy of what runs at https://stockfish.eur.im, which is open to anyone: its limits are written at the top). With no internet,
or the server busy, the tablet plays its own move instead and the button says "offline": a game never stops for it.
Stockfish is its own program under its own licence (GPLv3), started and asked by that page; none of it is in this app.

## The idea

Plenty of equipment helps someone ask for a drink or change the channel. Very little helps them have a game with a
friend. BoredGames is for that.

- **One press is enough.** The whole screen is the switch; a highlight moves and a press chooses. A touch, a sound,
  a blink or a head pointer all count. These come from [Buttons](https://github.com/wallisoft/buttons).
- **Row first, then square.** Sixty-four squares one at a time is a long walk, so the highlight chooses a row and
  then a square in it: any square in two presses.
- **Only the moves you can make.** The highlight visits the pieces that can move, then where each can go.
- **No clock, ever.** A game can be left overnight.
- **Oops.** A move can be taken back, as often as wanted (not where something is hidden: Pairs, Battleships).
- **Each move is spoken.**
- **Nothing to sign up for.** No accounts, no adverts, no chat. To begin with, players are in the same building.

## One engine, a small file per game

A board of tiles behaves the same whatever is played on it. A game is a small file that answers four questions and
knows nothing about screens, switches or networks:

| | |
|---|---|
| `start` | What is on the board when the game begins, and who goes first |
| `moves` | What this player may do now: which pieces, and where each can go |
| `play`  | The board after a move, and whose turn is next |
| `over`  | Whether it has finished, and who won (or that nobody needs to) |

The engine does the rest, once, for every game: draws the 8x8 tiles, steps the highlight through the moves on offer,
says the move aloud, sends it to the other player, and keeps the game for tomorrow. A new game is a new file, fetched
when it is wanted, with no new app to install.

The games are old ones that belong to nobody, under their plain names, with rules written here from scratch. The
tablet's own play is the engine's too: a game only has to say how good a board looks (`score`) and how far ahead to
look (`level`). It is meant as a gentle opponent, not a grandmaster.

## The order of building

1. Row-then-square stepping (in Buttons, where every large board gains from it)
2. The 8x8 board and the four-question game file
3. The same game on two tablets on one Wi-Fi
4. Games: the board games first (the nine above are done); then the quiz (four answers; rounds as plain files
   anyone can write), mosaic (a picture made together, not a contest), cards, bingo and dominoes
5. A television as the shared board, and the tablet as a gentle opponent

## Made with

[Visualised](https://visualised.io), by Wallisoft with Claude. MIT licence.
