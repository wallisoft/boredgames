<?php
// A chess move from Stockfish, for BoredGames' stronger levels (and anything else of ours that wants one):
//
//     GET stockfish.php?fen=<the position>&skill=<0 to 20>      ->  {"fen": "...", "move": "e7e5"}
//
// Stockfish is a separate program (GPLv3; the Ubuntu package, unmodified: `apt source stockfish` is its source) that
// this page starts, asks, and stops; nothing of it is built into our apps. The guardrails, since anyone can call this:
//   - the position is checked to be a real one before Stockfish sees it (a nonsense position can crash it)
//   - a fixed, short think (150 ms), one thread, 16 MB: no caller can ask for more
//   - 40 moves a minute from one address, and two thinking at once on the whole server; otherwise "busy" (the app then
//     plays its own move instead, so a busy answer costs nobody a game)
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Cache-Control: no-store');
const THINK_MS = 150;
const PER_MINUTE = 40;
const AT_ONCE = 2;
const ENGINE = '/usr/games/stockfish';

function out(int $code, array $a): void { http_response_code($code); echo json_encode($a, JSON_UNESCAPED_SLASHES); exit; }

$fen = trim((string)($_GET['fen'] ?? ''));
$skill = max(0, min(20, (int)($_GET['skill'] ?? 20)));
if (!preg_match('~^([pnbrqkPNBRQK1-8]{1,8}/){7}[pnbrqkPNBRQK1-8]{1,8} [wb] (-|K?Q?k?q?) (-|[a-h][36]) \d{1,3} \d{1,4}$~', $fen)) out(400, ['error' => 'not a position']);
[$board, $turn, $castle] = explode(' ', $fen);
foreach (explode('/', $board) as $rank) {
    $n = 0;
    foreach (str_split($rank) as $ch) $n += ctype_digit($ch) ? (int)$ch : 1;
    if ($n !== 8) out(400, ['error' => 'not a position']);
}
$ranks = explode('/', $board);
if (substr_count($board, 'K') !== 1 || substr_count($board, 'k') !== 1 || $castle === '' || preg_match('/[pP]/', $ranks[0] . $ranks[7])
    || strlen(preg_replace('/[^A-Z]/', '', $board)) > 16 || strlen(preg_replace('/[^a-z]/', '', $board)) > 16) out(400, ['error' => 'not a position']);

// who is asking, and how often
$dir = sys_get_temp_dir() . '/stockfish-api';
@mkdir($dir, 0700);
$who = $dir . '/ip-' . sha1($_SERVER['HTTP_CF_CONNECTING_IP'] ?? $_SERVER['REMOTE_ADDR'] ?? '');
$now = time();
$fh = fopen($who, 'c+');
flock($fh, LOCK_EX);
$times = array_filter(array_map('intval', explode(' ', (string)stream_get_contents($fh))), fn($t) => $t > $now - 60);
if (count($times) >= PER_MINUTE) { flock($fh, LOCK_UN); out(429, ['error' => 'busy', 'why' => 'too many moves in a minute']); }
$times[] = $now;
ftruncate($fh, 0); rewind($fh); fwrite($fh, implode(' ', $times)); flock($fh, LOCK_UN); fclose($fh);
if (random_int(1, 200) === 1) foreach (glob($dir . '/ip-*') as $f) if (filemtime($f) < $now - 3600) @unlink($f);   // (its own old notes, tidied)

// one of the few seats
$seat = null;
for ($i = 0; $i < AT_ONCE && !$seat; $i++) {
    $s = fopen("$dir/seat-$i", 'c');
    if (flock($s, LOCK_EX | LOCK_NB)) $seat = $s; else fclose($s);
}
if (!$seat) out(503, ['error' => 'busy', 'why' => 'the engine is busy']);

$p = proc_open(['nice', '-n', '10', ENGINE], [0 => ['pipe', 'r'], 1 => ['pipe', 'w'], 2 => ['file', '/dev/null', 'w']], $pipes);
if (!is_resource($p)) out(500, ['error' => 'no engine']);
fwrite($pipes[0], "setoption name Threads value 1\nsetoption name Hash value 16\nsetoption name Skill Level value $skill\nposition fen $fen\ngo movetime " . THINK_MS . "\n");
fflush($pipes[0]);
stream_set_blocking($pipes[1], false);
$move = '';
$buf = '';
$until = microtime(true) + THINK_MS / 1000 + 3;
while (microtime(true) < $until && $move === '') {
    $r = [$pipes[1]]; $w = $e = null;
    if (stream_select($r, $w, $e, 0, 100000)) {
        $got = fread($pipes[1], 8192);
        if ($got === '' && feof($pipes[1])) break;                // (it has gone: a position it could not take)
        $buf .= $got;
        if (preg_match('/^bestmove ([a-h][1-8][a-h][1-8][qrbn]?|\(none\))/m', $buf, $m)) $move = $m[1];
    }
}
@fwrite($pipes[0], "quit\n");
fclose($pipes[0]); fclose($pipes[1]);
$st = proc_get_status($p);
if ($st['running']) { usleep(100000); $st = proc_get_status($p); if ($st['running']) proc_terminate($p, 9); }
proc_close($p);
flock($seat, LOCK_UN);
if ($move === '' || $move === '(none)') out(422, ['error' => 'no move', 'fen' => $fen]);
out(200, ['fen' => $fen, 'move' => $move, 'skill' => $skill]);
