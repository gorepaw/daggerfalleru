# Developer Workflow

## Golden rule
**Close RPG Maker VX Ace before any outside tool edits `Data/*.rvdata2`.**
The editor keeps the whole database in memory and overwrites the files on save.

## Where code lives
- `src/` — all custom and vendor Ruby, as plain UTF-8 `.rb` files.
- `src/_order.txt` — load order (paths relative to `src/`).
- Script Editor → Materials → **SrcLoader** — a small loader that evals the files
  listed in `_order.txt`. Its source is `tools/loader.rb`.
- Stock RGSS3 scripts stay untouched in the Script Editor.

To add a script: drop the `.rb` in `src/` (vendor code under `src/vendor/<author>/`),
add its path to `_order.txt`, and log it in `docs/credits.md` if it's third-party.
You do **not** need to open the editor for this.

## tools/rvscripts.py
Reads/writes `Data/Scripts.rvdata2` without the editor (editor must be closed).

```
python -X utf8 tools/rvscripts.py list
python -X utf8 tools/rvscripts.py extract <dir>        # dump all scripts as .rb
python -X utf8 tools/rvscripts.py show Main
python -X utf8 tools/rvscripts.py set SrcLoader tools/loader.rb
python -X utf8 tools/rvscripts.py roundtrip            # sanity check
```

## Logs (`logs/`, not committed)
- `logs/boot.log` — written every launch: loaded src files and detected Yanfly scripts.
- `logs/error.log` — written on any crash (load-time or runtime) with a backtrace.
  Paste this when reporting a bug.

## Automated battle smoke test
`src/dev/autotest.rb` does nothing unless `logs/autotest.flag` exists. With the flag,
`Game.exe test` skips the title, fights troop 1 on auto-battle, writes
`logs/autotest.log` and quits.

```
touch logs/autotest.flag && ./Game.exe test; cat logs/autotest.log; rm logs/autotest.flag
```
Or run `tools/autotest.sh`.

## Release (Phase 8)
Encrypted builds don't include `src/`. Before encrypting, the `src/` files must be
baked into the Script Editor (a `bake` command for rvscripts.py is planned), and the
`dev/` scripts removed from the load order.
