# The balance ledger

`ledger.jsonl`: one line for every row of games anyone benches, kept for good, so that later we can ask how the factions stood
under the conditions of the game at the time. Append-only. Schema version **1**.

- **Who writes it:** `tools/balance/check.py`, by itself, on every run (a line a map, a line a duel pairing). A lane with its own
  recorder: `python3 tools/balance/ledger.py add ROWS.jsonl --map highnoon --rules "ASCENDANT_UPKEEP=on" --note "what this was"`.
- **Who reads it:** `python3 tools/balance/ledger_report.py --by map` (or `day`, `players`, `branch`, `pace`, `officers`,
  `ASCENDANT_UPKEEP`, any condition or switch; `--where key=value` to narrow; `csv` for a spreadsheet).
- **Commit it with your change.** The file merges by union (`.gitattributes`): on a merge both sides' lines are kept.
- **Never edit or delete a line.** A wrong line is corrected by adding the same games again with a note that starts with
  "corrects": the reader then uses that line for those games.
- `BALANCE_LEDGER=off` keeps a run out of it (a tool's own tests); `BALANCE_LEDGER=/path` writes elsewhere.

## A line

JSON, one object a line, keys sorted. `"unknown"` means it was not recorded and was not guessed; `null` in the results means the
recorder did not write what that number needs.

| field | what |
|---|---|
| `v` | schema version (1) |
| `when` | when the games were run, UTC. Backfilled lines: when the file was last committed (`origin.when_is` says so) |
| `source`, `backfilled` | `check` (check.py), `lane` (ledger.py add), `backfill` (rows from before the ledger; `backfilled: true`) |
| `commit`, `branch` | the checked-out commit and branch |
| `code` | hash of the committed `rules/`, `ai/`, `data/`, `tools/autoplay/`: the same code gives the same value on any branch |
| `data_version` | the commit-tree of `data/` alone: it changes when a price, a map or a table changes |
| `dirty` | true when those folders had uncommitted changes: the line is then of code no commit holds |
| `tier`, `label` | smoke / check / full / lane; a duel line's label is its pairing |
| `map`, `seeds`, `seat_rotation` | the map id (`isle` for duels; a generated land's id carries its size and seed), the seeds played, how many seat orders occur |
| `env` | every `ASCENDANT_` switch that was set, name to value. `{}`: none. `"unknown"`: not recorded |
| `conditions` | the game's own flags and modes, read from the game's saved state by `pace_trace.gd`: `pace`, `land_win`, `sieges`, `magic`, `fog`, `independents`, and whatever a lane's rule saves (`officers`, `defense`, `neutrals`, `upkeep`, `healing`, ...). A game saves a flag only when it is set, so a flag missing from a recorded line was off. Also every key the game rows carry that is the same in all of them |
| `games_hash` | identifies the set of games (seeds, seats, winners, lengths): the reader counts a set once however often it was filed |
| `played_now` | how many of the games were played in this run (the rest came from `balance-cache/`) |
| `stopped_early`, `note` | a row check.py stopped because a faction was clearly out of band; free text |
| `origin` | backfilled lines: the branch and file the rows came from. The lane's log explains that folder |
| `results` | below |

`results`: `games`, `players`, `wins` and `played` by faction, `wins_by_seat`, `faction_seat` (for each faction and seat:
[wins, games sat there]), `decisive`, `draws`, `unfinished`, `by_land`, `median_turns`, `decided` (median turn from which the
winner was never behind on land), `rival_battles` (median a game), `quiet_last_third` (% of late turns with no battle),
`out_first` (how often each faction was the first to fall), `leader12` (games reaching turn 12, and how many the land leader of
turn 12 won), `at10` and `at20` (mean land and income by faction at those turns, and how many games reached them), `problems`.

Duels are lines like any other (`players` 2, `label` the pairing, `faction_seat` the split by seat). A line with
`from_report: true` was read from a filed duel report, not from the games: its wins are whole numbers only where the report's
rounded share fits exactly one count (else null, with `share_reported`), it has `median_decisive_turns` instead of
`median_turns`, and everything a report does not hold is null.

## What the conditions do and do not cover

- **Covered by itself:** anything that is a switch of the bench (`env`) or a flag of the game (`conditions`), present or future.
- **Covered by the code hash only:** a number changed in a table (a price, a research cost). `data_version` says that it changed;
  the commit says what. There is no separate "prices version".
- **Not recorded:** the computer's level (always Normal in check.py) and which builds were rolled (they are in the game rows in
  `balance-cache/`, by seed).

## The backfill of 12-23

`tools/balance/ledger_backfill.py` read every `.jsonl` / `.jsonl.gz` under `docs/bench-1222/` and `balance-cache/` on the pace,
play, harvest, commanders, provdef, techtree and neutrals branches, each file once. For those lines only what is certain is a
condition: what the rows themselves say, and for `balance-cache/` files the code key and the switches their folder is named
after. The rest is `"unknown"`, and `origin.path` names the folder (`provdef/trace/strong`, `commanders/stage2-off`, ...) whose
meaning is in that lane's log. Files that are not rows of games with a seat list and a winner (reports, `pairs.gd`'s `.json`,
the harvest lane's battle traces) were skipped.
