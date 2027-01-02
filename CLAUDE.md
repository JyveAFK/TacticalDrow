# Tactical Drow: notes for Claude

- This is the shooter. Read [drow/README.md](drow/README.md) first: status, what each script in `drow/` does, and how city updates come in. Open only the scripts it points to.
- Our code goes in `drow/`. This repository is public: nothing from the private NeonPizza comes here.
- `bubble_city/`, `neon_vehicles/`, `neon_shared/` and the addons `land_surveys` and `model_override`: fixed copies from their own repositories (`parts.cfg`). Never change them here. Make the change there, then bring it in with
  `godot --headless --path . -s neon_shared/tools/parts.gd -- --update=<folder>` (`model_override` for that addon). Before opening a PR, run the same without the part after `--`: it must end in "ALL GOOD".
  Their code maps: [bubble_city/CODEMAP.md](bubble_city/CODEMAP.md), [neon_vehicles/CODEMAP.md](neon_vehicles/CODEMAP.md), [neon_shared/CODEMAP.md](neon_shared/CODEMAP.md).
- The city and the vehicles never name each other or this game (Jyve, 2027-01-01); `drow/` names them and joins them up (`drow/fleet/drow_links.gd`). `neon_shared/tools/check_layers.gd` must end in "ALL GOOD".
- A PR that adds, moves, renames or repurposes a script in `drow/` updates drow/README.md in the same PR.
- Never build a feature or a change until Jyve says to. Changes go in as PRs; Jyve approves before merging. Several PRs in different repositories: say the merge order first.
- Running the game in Godot to test a change here needs no separate OK (Jyve, 2026-12-30). Never export a build without one.
- Code style: datatype prefixes (flt, int, bol, vc3...) plus explicit types, e.g. `var intHealth: int = 100`; never `:=`.
- No shadowed names (Jyve): a parameter or local variable never has the same name as a class member, a function or anything else
  that sets off Godot's `SHADOWED_*` warnings, static functions included.
- No GDScript warnings of any kind (Jyve, 2026-12-30). Before opening a PR, run `godot --headless --path . -s neon_shared/tools/check_warnings.gd`: it lists
  every warning and must end in "ALL GOOD". Fix the cause; use `@warning_ignore("...")` only on a single line that means it, such as a whole-number
  division that drops the remainder on purpose. Never turn a warning off in the project settings.
- Options are in `user://`, which goes by the project's name: don't rename the project.
