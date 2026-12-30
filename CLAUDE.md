# Tactical Drow: notes for Claude

- This is the shooter, not BubbleCity. Read [drow/README.md](drow/README.md) first: status, what each script in `drow/` does, and how city updates come in.
- Our code goes in `drow/`. Everything else is BubbleCity's, merged in from its own repo: change it only when there is no other way, and list the change
  in drow/README.md, "Changed outside drow/".
- A PR that adds, moves, renames or repurposes a script in `drow/` updates drow/README.md in the same PR (not CODEMAP.md, which is the city's).
- Running the game in Godot to test a change here needs no separate OK (Jyve, 2026-12-30). That is for this repo only, not for BubbleCity.
- BubbleCity's other rules below hold here too.

# BubbleCity: notes for Claude

- Read [CODEMAP.md](CODEMAP.md) first: what each script does and how they connect. Open only the scripts it points to.
- Read [handover.md](handover.md) for status, rules and open items (never run a build without Jyve's OK, PRs only, explicit types, no `:=`).
- No shadowed names (Jyve): a parameter or local variable never has the same name as a class member, a function or anything else
  that sets off Godot's `SHADOWED_*` warnings, static functions included.
- No GDScript warnings of any kind (Jyve, 2026-12-30). Before opening a PR, run `godot --headless --path . -s tools/check_warnings.gd`: it lists
  every warning and must end in "ALL GOOD". Fix the cause; use `@warning_ignore("...")` only on a single line that means it, such as a whole-number
  division that drops the remainder on purpose. Never turn a warning off in the project settings.
- Design: [docs/DESIGN.md](docs/DESIGN.md).
- A PR that adds, moves, renames or repurposes a script must update CODEMAP.md in the same PR.
