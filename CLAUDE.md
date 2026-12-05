# Daggerfalleru (RPG Maker VX Ace / RGSS3, Ruby 1.9)

- Plan: `ROADMAP.md`. Decisions: `docs/systems.md`. ID ranges: `docs/ids.md`. Workflow: `docs/dev.md`.
- Pending manual editor fixes: `docs/editor_todo.md`. Remind the user when they mention opening the editor.
- Custom Ruby lives in `src/` and loads via `src/_order.txt` (SrcLoader in the Script Editor, source `tools/loader.rb`). Don't put new code into the Script Editor directly.
- RPG Maker editor must be **closed** before editing `Data/*.rvdata2` (use `tools/rvscripts.py`). Ask the user if unsure.
- RGSS3 is Ruby 1.9.2: no `&.`, no keyword-arg defaults tricks, no `Array#sum`, no squiggly heredoc.
- Verify changes with `bash tools/autotest.sh` (auto battle smoke test) and check `logs/error.log`.
- Vendor scripts under `src/vendor/`; log edits to them in `docs/credits.md`.
