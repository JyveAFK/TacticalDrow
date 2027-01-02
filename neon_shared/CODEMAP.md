# The shared parts: code map

Everything in `neon_shared/`. It may name only itself and the addons.

## neon_shared/ (what the city and the vehicles both use)

- `rider.gd` (`Rider`): whoever is out in the city, as the city and the vehicles know them: where, on what, how fast, and what can be done to them. By itself nobody; `CityPlayer` extends it.
- `start_up.gd` (`StartUp`): runs the game's set-up before a scene of the city's or the vehicles' own.
- `view_options.gd` (`ViewOptions`): the options about the picture, steering prompts and touch; `CityOptions` and `GameSettings` add theirs.
- `city_controls.gd`: input actions. `ui.gd` (`Ui`): the shared look of the screens. `confirm_popup.gd`: "are you sure?".
- `shapes.gd` (`Shapes`), `own_meshes.gd` (`OwnMeshes`), `sheet_paint.gd` (`SheetPaint`), `board_sign.gd` (`BoardSign`): small helpers for meshes, your own models, the material sheet and lit signs.
- `car_look.gd` (`CarLook`) with `traffic.gdshader`, `traffic_pool.gdshader`: how a car is painted and lit, in the traffic and yours.
- `car_stripes.gd` (+ `car_stripes.gdshaderinc`): the factions' stripes on cars and vans: names, colours, and shapes. Who gets which is up to the game.
- `sheet_vehicles.gd` (`SheetVehicles`): paints the game's own vehicles from the sheet, on the ground and in the air: the cars' shader with the sheet in it, its values, parked cars, and the ones you ride that are made of boxes.
- `copies_hider.gd` (`CopiesHider`): hides the MultiMeshes of vehicles and craft with none out, which would cost draw calls all the same (traffic, air, airports, blimps, sky cranes).
- `flyer_roles.gd` (`FlyerRoles`): what each flying craft is for (taxi, police, blimp...), where it flies, its hulls, whether it may show weapons.
- `hits/`: how hard a hit is. `hit_feel.gd` (`HitFeel`): one choice of the Crashes option, two graphs (angle and speed) and what the hardest hit does; `forgiving.tres`, `normal.tres`, `tough.tres`. `hit_feels.gd` (`HitFeels`, + `hit_feels.tres`): the list of them, and which is picked. `vehicle_hit.gd` (`VehicleHit`): the report of one hit (angle, speeds, hardness, where), passed along in signals.
- `quality_settings.gd` with `light_quality.tres`: the lighter picture for web and phones (ring, fog, memory, lights). `ViewOptions.is_light()` says when it is used.
- `web_looks.gd` (`WebLooks`): on the web and phones only, keeps the number of shaders down: swaps ours for ones that do several jobs (`dicSwaps`; each part adds its own with `add_swaps`: `CityWebLooks` for the city, `JetskiWake` for the wake), turns particle and plain materials into the effects one, keeps one mix of lights, and leaves out the shaders Godot 4.8 prepares but never uses.
- `effects_web.gdshader`: the one effects shader `WebLooks` uses (smoke, spray, foam, steam, marks, posters), with `wake.gdshaderinc`, `steam.gdshaderinc` and `mark.gdshaderinc`, which the desktop's own shaders for those include too.
- `colour.gdshaderinc`: makes the shaders' colours come out the same in the web's renderer (Compatibility) as on desktop. Every shader of ours that sets ALBEDO or EMISSION from a linear colour goes through it.

## Tools

- `neon_shared/tools/parts.gd` with `parts.cfg` at the top of a project: the fixed copies of other repositories: checks that nobody changed them, and brings in newer ones.
- `neon_shared/tools/check_warnings.gd`: lists every warning and error Godot has about the scripts outside `addons/`, as the editor's Debugger panel does. Run before every PR (CLAUDE.md); about 10 seconds, no window needed.
- `neon_shared/tools/check_layers.gd`: checks that the city and the vehicles name neither each other nor the game. Run before every PR (CLAUDE.md); a second or two, no window needed.
- `addons/model_override/`: [ModelOverride](https://github.com/JyveAFK/ModelOverride), untouched, for models of your own. How to: [docs/OWN_MODELS.md](docs/OWN_MODELS.md).
