# Photo-real walls, buildings and ground (design)

Date: 2026-11-29. Status: approved by the user on 2026-11-29 (with the lighting rule below).
Chapter 1 done and approved on 2026-11-29 (plan `docs/superpowers/plans/2026-11-29-photoreal-surfaces-ch1.md`).
Chapter 2 done and approved on 2026-11-29 (plan `docs/superpowers/plans/2026-11-29-photoreal-surfaces-ch2.md`).
Chapter 3 done and approved on 2026-11-29 (plan `docs/superpowers/plans/2026-11-29-photoreal-surfaces-ch3.md`).
Chapter 4 and the ending done and approved on 2026-11-29 (plan `docs/superpowers/plans/2026-11-29-photoreal-surfaces-ch4.md`). All parts are done.

> **Changes during the build (Chapter 4 and the ending):** the Hall of Masks floor and the throne
> platform use `floor_tiles_02` (pale marble tiles, 2k), the hall's walls and columns
> `stone_tile_wall`, the city street `asphalt_04`, and the city's building fronts reuse the
> school's `concrete_wall_004`. The remix floors kept their old dark colours. The ending is
> screenshotted in a still mode (no player, its script off).

> **Changes during the build (Chapter 3):** the wallpapered rooms use `decrepit_wallpaper` (a real
> wallpaper texture; the painted rooms keep `painted_plaster_wall`), and the attic reuses
> `wood_planks` in its dark colours instead of a separate dark wood set. Nothing that moves
> (drifting decor, the stair jam, the front door) gets a photo surface: the texture would slide.

> **Changes during the build (Chapter 2):** Poly Haven has no ceiling-tile set, so the school
> ceilings use `painted_plaster_wall`. The shader gained a round-wall mode: a flat projection
> smears into stripes on cylinders centred on their own axis (it fixed the 1-boss parapet too).
> School floor tiles are 0.48 m (not 0.5 m), so every hallway texture repeat divides the 48 m loop.

> **Change during the build (Chapter 1):** the tint rule below was replaced. Each slot has
> `_color` (the old flat colour) and `_mean` (the texture's measured average) and the shader
> scales the photo by color / mean, so a surface keeps its old colour and brightness on
> average. The first tint rule (hue kept, brightness lifted to at least half) made the dark
> stone textures much darker than before (the clock tower and the 1-3 tower interior).

## Intent

The levels' walls, buildings and ground are flat colours, a placeholder grid or code-drawn patterns.
The user wants them replaced with real surface textures, made with Blender. After an in-game
comparison (now / stylized / photo-real, same views of 1-2, 3-2 and 4-2) the user picked
**photo-real**, built with **shared materials**.

## Goals

- Every structural surface in the story areas (ground, floors, walls, ceilings, building fronts,
  roofs, tower and hall stonework) uses a CC0 photo texture with colour, normal and roughness maps.
- Each area keeps its current colour identity (the purple town, Mara's blue room, the yellow
  kitchen, the dark void halls) through a tint per surface.
- One shared shader and a small set of material files, so a surface can be changed in one place.
- Work goes chapter by chapter. Each chapter ends with a before/after screenshot sheet, the user's
  OK and a commit.

## Non-goals

- Furniture, props, characters, bosses, NPCs, the sky and the starfield (props such as desks,
  couches and lanterns keep their current look; they can be a later pass).
- New level geometry. The boxes, collisions and enemy navigation stay exactly as they are.
- The debug test room keeps its placeholder grid (it is a debug space).
- Environment settings (sky, fog, ambient light) stay as they are unless the user agrees to a
  change. Dark spots are fixed with light sources instead (see "Lighting" below).

## Anti-goals (this would count as failure even if it works)

- Puzzles or gameplay get harder to read: dream errors, grade letters, lens text, light pools
  and exit signs must stay as clear as now.
- Areas turn muddy or too dark to see (seen in the test: 4-2 photo walls nearly black).
- The chapters lose their distinct colours and all look like the same grey stone.
- Any texture without a clear CC0 (or CC-BY with credit) licence, or any Tripo generation without
  the user's permission.

## Constraints

- The level `.tscn` files are the source of truth (CLAUDE.md); materials are edited there.
- Code-built pieces: `scenes/props/town_house.gd` (town buildings) and
  `scenes/props/hallway_module.gd` (school hallways) make their own materials; they must take the
  new ones too.
- Assets only from `assets/` or imported through the user's Blender (Poly Haven, Sketchfab,
  Poly Pizza), listed in `assets/ASSETS.md` with licence and author.
- All tests must pass before each commit (`load_all`, `phase2a` to `phase5b`, one at a time).
- The `dev` working tree already holds about 43 uncommitted files from the 2026-11-28 review
  (`docs/review_2026-11-28.md`). Several are the same level files this work edits
  (`area_3_1.tscn`, `area_3_3.tscn`, `area_3_boss.tscn`, `area_4_1.tscn`, `area_4_boss.tscn`).
  Those fixes must be committed first (with the user's yes), or the surface commits would sweep
  them in.

## Approaches considered

1. **Shared materials with one world-projected shader (picked).** One shader projects each texture
   in world space and picks the floor, wall or ceiling texture by the face's direction (one
   projection per face, so roofs and slopes stay sharp). One material file per surface kind.
   No geometry changes, so collisions, navigation and tests are untouched. This is the shader the
   comparison used.
2. Godot's built-in triplanar `StandardMaterial3D`. No custom shader and easy to tweak in the
   Inspector, but it blends three projections on every surface (smeared roofs and slopes) and
   reads about three times as many textures.
3. Rebuild the levels as Blender meshes with UVs. Most control (real bevels, trim), but every
   level's geometry, collisions and navigation would be redone: weeks of work and a high risk of
   breaking puzzles.

The user picked 1 on 2026-11-29.

## Decisions

- **Shader:** `scenes/props/materials/surface.gdshader`, grown from the comparison's shader:
  floor/wall/ceiling slots, each with albedo, normal and roughness textures, a size in metres and a
  tint. Faces whose normal points up more than about 45 degrees use the floor slot, down the
  ceiling slot, the rest the wall slot. Wall textures stay upright; roof textures run up the slope.
- **Checker floors (Ch. 2):** the school's black-and-white checker is part of its look, so the
  shader gets an optional checker mode: a photo tile texture multiplied by a light/dark checker.
- **Materials:** `scenes/props/materials/surfaces/<kind>.tres` (for example `town_ground.tres`,
  `house_plaster.tres`, `roof_tiles.tres`, `wood_floor.tres`). A level uses the shared file where
  its default tint fits, and a local material with the same shader and textures where it needs its
  own tint.
- **Tints:** keep the current colour's hue and brighten it so it can colour a photo texture (the
  comparison's rule: hue kept, brightness lifted to at least about half). Dark areas get lighter
  tints rather than darker textures.
- **Textures:** CC0 from Poly Haven via the Blender MCP, saved to
  `assets/textures/<polyhaven_id>/` as JPG: `_diff`, `_nor_gl` and `_rough`. 1k by default, 2k
  only for large ground seen up close (the town cobbles, the Hall of Masks floor). Normal maps are
  imported as normal maps. Each set gets a line in `assets/ASSETS.md` (author, URL, CC0).
- **Town buildings:** keep `town_house.gd`'s layouts and per-house colours. Its walls get plaster,
  roofs roof tiles, the timber frame and door wood, and the base stone, each tinted by the
  house's colour.
- **School hallways:** `hallway_module.gd` gets painted block walls, a ceiling-tile ceiling and
  the checker floor; lockers and doors stay as they are. Its `distortion` and `look_seed`
  behaviour must still work.
- **Chapter 4 remix floors** reuse the Chapter 1 to 3 surfaces with darker, colder tints (the
  descent remixes the earlier chapters).
- **1-1 fountain inlay:** the brass rings drawn by `town_masonry.gdshader` around the fountain
  are kept as thin flat ring meshes on the ground (my call), so the fountain still reads from
  the bench.
- **Old shaders:** `town_masonry.gdshader`, `placeholder_grid.gdshader` and
  `checker.gdshader` stay while something still uses them (the test room, props); any that end
  up unused are deleted.

## Lighting (the user's rule, 2026-11-29)

An area that is not meant to be dark must not turn too dark with the new textures. Fix it by
adding light sources that fit the area's look: wall torches, street lanterns, sconces, ceiling
lamps, candles, glowing crystals and so on. Each one is a prop with an emissive (glowing)
material plus a real light (`OmniLight3D` or `SpotLight3D`) so it lights the walls and floor
around it.

- Reuse what exists first (the town's street lanterns, the hallway's ceiling panels, the house's
  sconces and lamps); new light props get one scene each in `scenes/props/` (easy to swap later),
  modelled in Blender or built from primitives, and listed in `NEEDED.md` if they stay placeholders.
- These are decoration only: they must NOT carry a `LightZone` (that would change where Drowsers
  can go) and must not be `dawnbreak_target`s.
- Darkness that IS the gameplay stays dark: the 1-2 dark alley, the Lamplighter's dark phases,
  the 4-1 Floor of Dusk, the Somnarch's endless dusk (Phase 1), and any area whose story says the
  lights go out. If an area's intended darkness is unclear, ask the user.
- Keep the number of real lights per area small (shadows off on most of them) so the game stays
  smooth.

## Surface catalogue (first picks; the builder confirms each by preview)

Tested in the comparison: `cobblestone_floor_08`, `stone_wall_05`, `painted_plaster_wall`,
`roof_09`, `wood_planks`, `floor_tiles_04`, `stone_brick_wall_001`.

| Chapter / areas | Surfaces | Texture sets |
|---|---|---|
| Ch.1 1-1, 1-2 | ground, town walls, clock tower, alleys, houses (walls, roofs, timber, base) | cobblestone_floor_08, stone_wall_05, stone_brick_wall_001, painted_plaster_wall, roof_09, a dark wood |
| Ch.1 1-3, 1-boss | tower walls, floors, ledges, parapet, ground far below | stone_brick_wall_001, wood_planks, cobblestone_floor_08 |
| Ch.2 2-1 to 2-boss | hallway and classroom walls, checker floors, ceilings, stairwell, lecture hall tiers and benches | a painted concrete block wall, a floor tile (checker mode), ceiling tiles, wood planks |
| Ch.3 3-1 to 3-boss | lake bed, house siding, wallpaper walls, floorboards, brick fireplace and chimney, attic beams and boards, kitchen tiles, porch boards | sand, wood siding, painted_plaster_wall (tinted), wood_planks, a red brick, dark wood, small floor tiles |
| Ch.4 4-1, 4-2, 4-boss | tower stone, remix floors (dusk town, school, water), marble hall floor, dark hall walls and columns, throne platform | Ch.1-3 sets with dark tints, floor_tiles_04 or marble_01, stone_brick_wall_001 or a dark marble |
| Ending (4-end) | bedroom walls and floor, city street and buildings | painted_plaster_wall, wood_planks, asphalt, a concrete facade |

Expected size: about 18 texture sets, roughly 30 to 40 MB of JPG in the repository.

## Order and checks

1. Shader, material files and the Ch.1 textures; Ch.1 areas and `town_house.gd`.
2. Ch.2 and `hallway_module.gd`. 3. Ch.3. 4. Ch.4 and the ending.

For each chapter: before/after screenshots of every area (`tests/screenshots.gd` and the
comparison views), all tests passing one at a time, `ASSETS.md` and `NEEDED.md` updated, then the
user's OK and a commit with only this chapter's files.

## Left to the builder

- Exact texture picks within each row above (preview first, prefer CC0 Poly Haven).
- Texture sizes (metres per repeat) and tint values per surface, judged from in-game screenshots.
- Whether a surface is a shared `.tres` or a local material in the level.
- If a plain box looks wrong as a building even with textures, propose a Blender model to the
  user first; never generate one with Tripo without permission.
