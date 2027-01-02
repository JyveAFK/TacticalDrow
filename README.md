# Tactical Drow

A Godot 4.8 first-person shooter: a dark elf tactical team, dropped into trouble spots in an endless neon city. In progress; status, keys and what is where: [drow/README.md](drow/README.md).

The game is in `drow/`, with `addons/noise_tunes/` (its music), `addons/web_gas/` and `addons/web_shared/` (smoke and gas). The rest are fixed copies, which a pull request updates
(`parts.cfg` says which version each is):

| Folder | From |
| --- | --- |
| `bubble_city/`, `addons/land_surveys/` | [BubbleCity](https://github.com/JyveAFK/BubbleCity): the city |
| `neon_vehicles/` | [NeonVehicles](https://github.com/JyveAFK/NeonVehicles): the cars and craft, and walking |
| `neon_shared/` | [NeonShared](https://github.com/JyveAFK/NeonShared): what both use |
| `addons/model_override/` | [ModelOverride](https://github.com/JyveAFK/ModelOverride): your own models, with the Characters tab |

## Updating from before 2027-01-02

Until then this was a full copy of BubbleCity with the pizza game in it.

1. Close Godot and copy the whole folder somewhere safe. Then pull. Settings you changed in `game/` without committing them can stop the pull: undo those first (your copy has them).
2. `user_models/` (your characters, sheet and models) and your options stay as they are.
3. Folders named `game`, `tools` and `docs` may be left at the top, with only `.uid` and `.import` files in them: delete them. If there are vehicles of your own in `game/kit/vehicles/`, move those to `own_vehicles/` first.
4. The first start in the editor takes longer, as Godot reads everything in again.
