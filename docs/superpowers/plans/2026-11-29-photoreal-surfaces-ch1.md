# Photo-real Surfaces, Part 1 (shared shader + Chapter 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give every structural surface of Chapter 1 (areas 1-1, 1-2, 1-3, 1-boss and the town houses) CC0 photo textures through one shared world-projected shader, without changing geometry or gameplay.

**Architecture:** `surface.gdshader` projects textures in world space and picks a floor, wall or ceiling texture set by face direction. Shared `ShaderMaterial` files in `scenes/props/materials/surfaces/` hold the texture sets; levels use them directly or as local copies with their own tint. `town_house.gd` builds its materials from the same files.

**Tech Stack:** Godot 4.7.2, GDScript, Blender 5.2 via the Blender MCP (Poly Haven import only).

**Spec:** `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md`

Later parts (Ch. 2, Ch. 3, Ch. 4 + ending) get their own plans after the user approves Chapter 1.

## Global Constraints

- Textures: CC0 from Poly Haven, imported through the user's Blender, saved as
  `assets/textures/<polyhaven_id>/<polyhaven_id>_diff.jpg`, `_nor_gl.jpg`, `_rough.jpg`.
  1k, except `cobblestone_floor_08` at 2k. Never Tripo or any generator.
- Every texture set gets a line in `assets/ASSETS.md` (author, Poly Haven URL, CC0).
- Tint rule (keep hue, lift brightness): `tint = c / m * clamp(m * 1.5, 0.5, 1.0)` where
  `m = max(c.r, c.g, c.b)`; black or near-black (`m <= 0.001`) gives white.
- No geometry, collision, navigation or gameplay changes. Environment (sky, fog, ambient) untouched.
- Decoration lights never carry a `LightZone` and are never in the group `dawnbreak_target`.
  No added lights in the 1-2 dark alley or anywhere in 1-boss (the Lamplighter's lantern lighting
  is gameplay).
- Tests run one at a time (`load_all`, then `phase2a` to `phase5b`, then `surfaces_test`); each must
  end clean. Commit messages have no AI attribution.
- After adding a `class_name`, run Godot once with `--headless --path . --import`.

## Review Focus

1. Normal maps imported as plain colour textures (wrong, shiny lighting): `surfaces_test` checks
   every `_nor_gl.jpg.import` has `compress/normal_map=1` (Task 1).
2. A shader compile error does not show in headless runs: Task 2's verification runs the windowed
   screenshot script and fails on any `SHADER ERROR` line.
3. An area that is meant to be lit gets darker: Task 4 measures mean brightness of before/after
   screenshots and flags drops below 85 %.
4. Textures stretched on tilted pieces (roof prisms, gable boards, 1-3 ramps, MultiMesh trim):
   Task 3 and Task 4 add close-up shots of a house gable and the 1-3 ramps to the screenshot list.
5. A texture file not credited in `ASSETS.md` (credits screen is built from it): `surfaces_test`
   checks every file under `assets/textures/` is named there (Task 1).

---

### Task 1: Surface shader, Chapter 1 texture sets, shared materials

**Files:**
- Create: `scenes/props/materials/surface.gdshader`
- Create: `assets/textures/<id>/` for `cobblestone_floor_08` (2k), `stone_wall_05`,
  `stone_brick_wall_001`, `painted_plaster_wall`, `roof_09`, `wood_planks`, `floor_tiles_04` (1k)
- Create: `scenes/props/materials/surfaces/` `cobble_ground.tres`, `stone_wall.tres`,
  `stone_brick.tres`, `wood_floor.tres`, `plaster.tres`, `roof_tiles.tres`, `stone_tiles.tres`,
  `timber.tres`
- Create: `scripts/systems/surface_tint.gd`
- Create: `tests/surfaces_test.gd`
- Modify: `assets/ASSETS.md`

**Interfaces:**
- Produces: shader uniforms, for each slot `S` in `floor`, `wall`, `ceil`:
  `S_albedo` (source_color), `S_normal` (hint_normal), `S_rough` (hint_default_white, red
  channel), `S_size` (float, metres per repeat), `S_tint` (source_color, default white).
  Slot choice: face normal y > 0.7 floor, < -0.7 ceiling, else wall.
- Produces: `class_name SurfaceTint`, `static func from_color(c: Color) -> Color` (the tint rule).
- Produces: the eight `.tres` files, slot contents:

  | file | floor | wall / ceil |
  |---|---|---|
  | cobble_ground | cobblestone_floor_08, 2.0 m | stone_wall_05, 2.055 m |
  | stone_wall | stone_wall_05, 2.055 m | same |
  | stone_brick | stone_brick_wall_001, 2.5 m | same |
  | wood_floor | wood_planks, 1.5 m | same |
  | plaster | painted_plaster_wall, 2.0 m | same |
  | roof_tiles | roof_09, 4.0 m | same |
  | stone_tiles | floor_tiles_04, 4.0 m | stone_brick_wall_001, 2.5 m |
  | timber | wood_planks, 1.5 m, tint (0.45, 0.33, 0.30) | same |

- [ ] **Step 1: Write `tests/surfaces_test.gd`** (style of `tests/load_all.gd`: `extends SceneTree`,
  run on the first frame, print `surfaces_test: N checks, F failures`, quit 1 on failure) with:
  - `check_textures_credited()`: every file under `res://assets/textures/` (not `.import`) has its
    file name or its folder name in `res://assets/ASSETS.md`.
  - `check_normal_maps()`: every `*_nor_gl.jpg.import` contains `compress/normal_map=1`.
  - `check_surface_materials()`: every `.tres` in `res://scenes/props/materials/surfaces/` is a
    `ShaderMaterial` whose shader path is `res://scenes/props/materials/surface.gdshader`, with
    all nine texture parameters non-null and all three sizes > 0.
  - `check_tint()`: `SurfaceTint.from_color(Color(0.6, 0.49, 0.49))` ≈ `Color(0.9, 0.735, 0.735)`;
    `from_color(Color(0.3, 0.26, 0.3))` ≈ `Color(0.5, 0.4333, 0.5)`; `from_color(Color.BLACK)` ==
    `Color.WHITE` (tolerance 0.001 per channel).
- [ ] **Step 2: Run it, expect failures** (no shader, no materials, no `SurfaceTint`):
  `Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tests/surfaces_test.gd`
- [ ] **Step 3: Import the seven texture sets** with `mcp__blender__import_asset`
  (`asset_type: textures`, sizes above), write each image's `packed_file.data` to the paths in
  Global Constraints, then run Godot `--headless --path . --import` and set
  `compress/normal_map=1` in each `_nor_gl.jpg.import` (re-import after).
- [ ] **Step 4: Write `surface.gdshader`** from the spike in the session scratchpad
  (`photo.gdshader`: tangent frame `t = normalize(cross(UP, n))`, `b = cross(n, t)`, fallback
  `t = +X`, `b = -Z` when `|n.y| > 0.99`; `uv = (dot(p, t), -dot(p, b)) / size`; `TANGENT` and
  `BINORMAL` set from `t` and `b` in view space), with a header comment explaining the slots.
- [ ] **Step 5: Write `surface_tint.gd`**, the eight `.tres` files, run `--import` once.
- [ ] **Step 6: Add the seven `ASSETS.md` lines** (`textures/<id>/*`, description, author from the
  import result, `https://polyhaven.com/a/<id>`, CC0).
- [ ] **Step 7: Run `surfaces_test`, expect `0 failures`; run `load_all`, expect `0 failures`.**

### Task 2: Chapter 1 level surfaces

**Files:**
- Modify: `scenes/chapters/ch1/area_1_1.tscn`, `area_1_2.tscn`, `area_1_3.tscn`, `area_1_boss.tscn`
- Modify: `tests/surfaces_test.gd`

**Interfaces:**
- Consumes: Task 1's `.tres` files and uniforms.

Start values (the old colour through the tint rule; adjust after Task 4's screenshots):

| area | material id | becomes | tints |
|---|---|---|---|
| 1-1, 1-2 | Mat_cobble | cobble_ground.tres | floor white, wall (0.90, 0.735, 0.735) |
| 1-1, 1-2 | Mat_wall | stone_wall.tres (local) | (0.90, 0.735, 0.735) |
| 1-1 | Mat_tower | stone_brick.tres (local) | (0.855, 0.735, 0.795) |
| 1-1 | Mat_wood (lamppost pole) | timber.tres | default |
| 1-2 | Mat_alley | stone_wall.tres (local) | (0.585, 0.555, 0.645) |
| 1-3 | Mat_stone | stone_brick.tres (local) | (0.51, 0.435, 0.51) |
| 1-3 | Mat_floor | wood_floor.tres (local) | (0.6, 0.45, 0.36) |
| 1-3 | Mat_ledge | wood_floor.tres (local) | (0.69, 0.51, 0.36) |
| 1-3 | Mat_dark (shaft bottom, stays dark) | stone_brick.tres (local) | (0.15, 0.12, 0.18) |
| 1-boss | Mat_floor (clock face) | stone_tiles.tres (local) | floor (1.0, 0.917, 0.778) |
| 1-boss | Mat_stone | stone_brick.tres (local) | (0.54, 0.45, 0.525) |
| 1-boss | Mat_ground | cobble_ground.tres (local) | (0.5, 0.433, 0.5) all slots |

- [ ] **Step 1: Add `check_level_surfaces(areas)` to `surfaces_test`** with `["1-1", "1-2", "1-3",
  "1-boss"]` (scene paths from `data/areas.json`): instantiate each scene; no `CSGPrimitive3D`
  in it may use `town_masonry.gdshader` or `placeholder_grid.gdshader`. Run, expect it to fail.
- [ ] **Step 2: Edit the four `.tscn` files** per the table (shared file = `ext_resource`; local =
  `ShaderMaterial` sub_resource with the shared textures and its own tints). Remove the
  `ext_resource` lines for the old shaders when nothing in the file uses them.
- [ ] **Step 3: Keep the 1-1 fountain inlay:** two flat brass rings centred at (0, 0.01, 2),
  radii 2.64 and 3.15, 0.04 m wide (`TorusMesh` scaled to 0.05 in y, metallic brass
  `StandardMaterial3D` like `Color(0.56, 0.32, 0.12)`), no collision.
- [ ] **Step 4: Run `surfaces_test` and `load_all`, expect `0 failures`.**
- [ ] **Step 5: Shader check:** run `tests/screenshots.gd` (windowed) into the scratchpad; the output
  must contain no `SHADER ERROR`.

### Task 3: Town houses

**Files:**
- Modify: `scenes/props/town_house.gd`
- Modify: `tests/surfaces_test.gd`, `tests/screenshots_shots.gd`

**Interfaces:**
- Consumes: `SurfaceTint.from_color`, `plaster.tres`, `roof_tiles.tres`, `timber.tres`,
  `stone_wall.tres`.
- Produces: `func _surface(base: ShaderMaterial, color: Color) -> ShaderMaterial` in
  `town_house.gd`: a duplicate of `base` with all three tints set to `SurfaceTint.from_color(color)`.

- [ ] **Step 1: Add `check_town_house()` to `surfaces_test`:** instantiate
  `res://scenes/props/town_house.tscn` with `wall_color = Color(0.55, 0.45, 0.5)`, add to the tree;
  the walls mesh and the roof mesh have `ShaderMaterial`s using `surface.gdshader`, the walls' wall
  tint ≈ `SurfaceTint.from_color(Color(0.55, 0.45, 0.5))`; the window glass is still the
  `StandardMaterial3D` (windows must keep their lit/dark switch). Run, expect failure.
- [ ] **Step 2: Implement:** walls = `_surface(PLASTER, wall_color)`, roof and flat-roof rim =
  `_surface(ROOF_TILES, roof_color)`, trim colours `timber` and `wood` = `_surface(TIMBER, …)`,
  `stone` = `_surface(STONE_WALL, …)`; brass and awning cloth stay `StandardMaterial3D`.
  Materials are built once per colour per rebuild (the trim batching stays one draw call per colour).
- [ ] **Step 3: Add shots** to `tests/screenshots_shots.gd`: `["1-2", "1-2_house_close", Vector3(-2, 0, -1), Vector3(-5, 0.8, -5)]` and a gable view `["1-2", "1-2_house_gable", Vector3(3, 0, -9), Vector3(8, 6.5, -16.5)]`.
- [ ] **Step 4: Run `surfaces_test`, `load_all`, `phase2a_test`, `phase2b_test`; expect clean.**

### Task 4: Brightness check and decoration lights

**Files:**
- Create: `tools/brightness.gd` (headless: mean luminance of each PNG in two folders, prints a
  table and any image whose "after" is below 85 % of "before")
- Create (only if needed): `scenes/props/wall_lantern.tscn` (+ `.gd` if it needs code)
- Modify (only if needed): the Ch.1 area `.tscn` files that are flagged
- Modify: `tests/surfaces_test.gd`, `tests/screenshots_shots.gd`

- [ ] **Step 1: Add a 1-3 ramp close-up** to `screenshots_shots.gd`
  (`["1-3", "1-3_ramp_close", Vector3(-9, 3.65, 5), Vector3(-9, 3.65, 1)]`).
- [ ] **Step 2: Render "before"** from the last commit's state (`git stash` is NOT allowed: other
  sessions' changes live in the tree; instead render before starting Task 2, or from a temporary
  `git worktree` of `HEAD`), then render "after"; run `tools/brightness.gd` on both.
- [ ] **Step 3: For each flagged view that is meant to be lit** (never the 1-2 dark alley, never
  1-boss): build `wall_lantern.tscn` once (the `assets/town/lantern_housing.glb` frame, an emissive
  glass like 1-1's `Mat_bulb`, an `OmniLight3D` with `shadow_enabled = false`, range about 6 m,
  colour (1, 0.72, 0.4)) and place lanterns on walls near the dark spot; re-render until the view
  is at 85 % or more, or the lanterns look wrong for the place (then ask the user).
- [ ] **Step 4: Add `check_deco_lights()` to `surfaces_test`:** `wall_lantern.tscn` (if it exists)
  has no `LightZone` node and no node in the group `dawnbreak_target`.
- [ ] **Step 5: Make the before/after sheet** (every Ch.1 shot, before left, after right) and send it
  to the user.

### Task 5: Docs, full test run, commit

**Files:**
- Modify: `assets/NEEDED.md` (Phase 1 "Floor/wall textures" line: Ch. 1 done with Poly Haven
  textures; Phase 2 town kit line: houses now textured), `CLAUDE.md` (a short "Code conventions
  (added for photo-real surfaces)" section: `surface.gdshader` slots, the `surfaces/` materials,
  `SurfaceTint`, the decoration-light rule)
- Modify: `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md` (status: Ch. 1 built)

- [ ] **Step 1: Run every test one at a time:** `load_all`, `phase2a_test` … `phase5b_test`,
  `surfaces_test`; each must end with no failures.
- [ ] **Step 2: Show the user the before/after sheet and wait for their OK.**
- [ ] **Step 3: Commit only this part's files** (no `git add -u`):
  `git add scenes/props/materials/surface.gdshader* scenes/props/materials/surfaces assets/textures scripts/systems/surface_tint.gd* tests/surfaces_test.gd* tools/brightness.gd* scenes/chapters/ch1 scenes/props/town_house.gd tests/screenshots_shots.gd assets/ASSETS.md assets/NEEDED.md CLAUDE.md docs/superpowers` (plus `wall_lantern.*` if made), then
  `git commit -m "Photo-real surfaces for Chapter 1: shared surface shader, Poly Haven textures, textured town houses"`.
