# LUCID: The Four Doors of Waking (First-Person Game)

## What we're building
A first-person 3D story-mode game based on `LUCID_Story_Bible.txt` in the project root.
That file is the **source of truth** for story, characters, dialogue, levels, bosses, and endings.
Read it fully before starting any phase. Do not edit it. If something in it doesn't work in
first-person, propose an adaptation and wait for my approval.

I'm new to game development. When something has to be done in the editor (not in code),
give me exact click-by-click steps.

## Current status (updated 2026-11-27)
- **Done and approved: all of Chapter 1.** Phase 0, Phase 1, Phase 2a (areas 1-1 to 1-3) plus its
  feedback fixes, Phase 2a.5 (Dream Lens), the pre-2b changes (noticed errors return to normal,
  the Drowsiness floor penalty, the movement-lock safety rule, the 1-3 gear fix), Phase 2b (the
  Lamplighter boss in `1-boss`, closing cutscene, Anchor 1 + Dawnbreak) and the Pulse fix for the
  Dusk Lantern base.
- **Built, waiting for approval: Phase 3a** (areas `2-1` The Loop, `2-2` The Silent Classroom,
  `2-3` The Stairwell of Grades, with the Echoes) **and Phase 3b** (the Examiner in `2-boss`:
  3 phases with the Mara-Echo and the Yes/No trap, closing cutscene, Anchor 2 (the phone),
  Echo Call, and the flood that leads to `3-1`).
- **Built, waiting for approval: Phase 4a** (Chapter 3 areas `3-1` The Living Room, `3-2` The
  Hallway of Doors, `3-3` Mote's Confession) **and Phase 4b** (the Tide Keeper in `3-boss`: the
  warm current and the drains, the pleading with the memory illusions, letting go; the closing,
  Anchor 3 (the front door key), Unlock, Mote dissolving, and the door to `4-1`).
- **Built, waiting for approval: Phase 5a** (Chapter 4 areas `4-1` The Collapsing Descent: the
  top of the upside-down tower, the Floor of Dusk, the Floor of Loops, the Floor of Water with
  Fragment #7; and `4-2` The Hall of Masks: four masks and the sleeping doors).
- **Built, waiting for approval: Phase 5b** (the Somnarch in `4-boss`: the unmasking, Phase 1
  the endless dusk, Phase 2 the three copies, Phase 3 the flood and the whirlpool; the final
  choice; Anchor 4 (the heartbeat); and `4-end` with the Normal and True Endings and the
  post-credits paper fox).
- **Next (after approval):** Phase 6 (wrap-up).
- **Done: photo-real surfaces** (asked for on 2026-11-29; design
  `docs/superpowers/specs/2026-11-29-photoreal-surfaces-design.md`, one plan per chapter in
  `docs/superpowers/plans/`). Chapter 1 (areas 1-1 to 1-boss and the town houses) is done and
  approved (2026-11-29). Chapter 2 (areas 2-1 to 2-boss, the hallway slices, and the round-wall
  fix for the 1-boss parapet) is done and approved (2026-11-29). Chapter 3 (areas 3-1 to
  3-boss) is done and approved (2026-11-29). Chapter 4 and the ending (areas 4-1 to 4-end) are
  done and approved (2026-11-29): every area now has photo-real surfaces.
- **Phase 5b adaptations to confirm:**
  - (Asked for on 2026-11-27) The Somnarch keeps the porcelain mask on through Phase 1 (the Bible
    unmasks it in the pre-fight talk). It takes the mask off when Phase 2 begins, with NEW lines
    (`ch4_boss_same_before`, `ch4_boss_same`: "You and I are the same... part of you wants this
    too"), and the three Phase 2 copies are Ren too.
  - The throne stands in the middle of the platform. In Phase 3 the Somnarch floats high above
    it and the whirlpool pulls Ren DOWN into the pillows (they fill Drowsiness): "swim against
    the current" = swim up to it. A ceiling under the water's surface keeps Ren from breathing
    there; the four anchor bubbles refill Air and each weakens the current.
  - Phase 1: Dawnbreak stuns it for 5 s (7.5 s at full power); 3 Pulse hits, then the four moon
    lanterns (Bend, 1.4 s each instead of the Lamplighter's 2.5 s).
  - Phase 2: three rounds; each round the copies move and the real one is picked again at
    random. Pulse the real one to win the round.
  - The final choice is two glowing panels ("DESTROY IT." / "HOLD IT.") like the Examiner's.
    Without all four masks broken, "HOLD IT." doesn't appear at all (the Bible: "only available
    if").
  - Anchor 4 (the heartbeat) is collected in both endings, right before the white light.
  - Normal Ending: no post-credits scene (the Bible lists it under the True Ending). Each ending
    ends on a "THE END" card and goes back to the main menu; real credits come with Phase 6.
  - The unmasked Somnarch is the Ren model scaled to 2.4 m in a robe of blankets (placeholder).
- **Phase 5a adaptations to confirm:**
  - The Bible's "lanterns relight themselves" on the Floor of Dusk: Dawnbreak lights every dead
    lantern in reach, but the dark puts each one out again after about 9 s (15 s at full power),
    so Ren hurries from light to light.
  - The tower's floors sit side by side in the scene; each drop is a short fade to black.
  - Floor of Loops: each loop has ONE difference (an ajar door, a "4-?" room number, a dark slice
    of hallway); its door leads on. 45 s per loop, then the floor falls away (Ren falls asleep
    deeper and the loop starts over). Wrong doors and the black ends of the hall loop back and
    wake one more Echo.
  - Mote is gone, so Ren says the hint lines.
  - Hall of Masks: there's a fourth mask, Ren the Lesser Sibling, with its own break line (NEW);
    all four masks' doubts are NEW lines. Breaking masks is optional; all four in
    `GameState.masks_broken` is the True Ending requirement (4-boss will read it).
  - Mask "doubts" are ambient lines (Ren keeps walking).
- **Adaptation to confirm:** the Bible has Ren use the key "on the attic ceiling"; here a glowing
  keyhole appears in the attic's end wall and the door grows out of it (a door in the ceiling
  couldn't be walked through once the water is gone).
- **Open decisions:** New tutorial/connective lines are marked `"NEW"` in the notes of
  `data/dialogue/ch1.json`, `ch2.json`, `ch3.json` and `ch4.json` for my review (in `ch3.json`, Mara's
  after-echo in her room, `ch3_echo_mara_room`, is new: the Bible only gives the kitchen and porch ones).
- **Tests:** `tests/load_all.gd`, `tests/phase2a_test.gd` (covers 2a and 2a.5),
  `tests/phase2b_test.gd` (the pre-2b changes and 2b), `tests/phase3a_test.gd` and
  `tests/phase3b_test.gd` (the Examiner, closing, Anchor 2 and Echo Call) and `tests/phase4a_test.gd`
  (areas 3-1 to 3-3; add `-- 3-1`, `-- 3-2` or `-- 3-3` for one area) and `tests/phase4b_test.gd`
  (the Tide Keeper, closing, Anchor 3 and Unlock) and `tests/phase5a_test.gd` (areas 4-1 and 4-2;
  add `-- 4-1` or `-- 4-2` for one area) and `tests/surfaces_test.gd` (the photo-real surfaces)
  and `tests/freefly_test.gd` (debug free-fly) and `tests/voices_test.gd` (babble voices) and
  `tests/settings_test.gd` (the settings screen) must pass before each commit (`phase3a_test` can run one area: add `-- 2-1`, `-- 2-2` or `-- 2-3`). The level
  `.tscn` files are the source of truth: edit them directly (the scripts that first generated
  them no longer exist). After adding a new `class_name`, run Godot once with `--import` so the
  class cache knows it.

## Tech stack
- **Engine:** Godot 4.x (latest stable), **GDScript** only
- **View:** First-person 3D, mouse look, keyboard movement
- **Rendering:** Forward+ (fall back to Mobile if performance is poor)
- **Version control:** git; commit at the end of every phase with a clear message

## Godot location
- **Version:** Godot 4.7.2 stable (`4.7.2.stable.official.ed1daf0bf`)
- **Console build (use for headless checks / CLI):**
  `C:\Users\Nemo\Desktop\godot\Godot_v4.7.2-stable_win64_console.exe`
- **Editor (GUI):** `C:\Users\Nemo\Desktop\godot\Godot_v4.7.2-stable_win64.exe`
- Error check without opening the editor:
  `"C:\Users\Nemo\Desktop\godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --quit`

Prefer building scenes in code or as `.tscn` text files you write yourself so I don't have to
assemble things by hand in the editor.

## Project structure
```
res://
  scenes/
    player/          # Player controller, camera, HUD
    chapters/ch1/    # One folder per chapter (ch1..ch4)
    chapters/test_room/  # Phase 1 test room (debug only)
    bosses/
    enemies/
    props/           # One scene per reusable prop (checkpoint, water, clock, crates...)
    ui/              # Menus, dialogue box, pause, endings
  scripts/
    autoload/        # GameState, DialogueManager, AudioManager, SaveManager
    systems/         # Lucidity, Drowsiness, Air, abilities
  data/
    dialogue/        # Dialogue as JSON, one file per chapter
    areas.json       # Every area + its scene path (debug menu reads this)
    fragments.json   # The 7 Memory Fragments
  assets/            # Downloaded free assets (see below)
```

## Code conventions (established in Phase 1)
- **Components:** `DreamError`, `Interactable` and `Bendable` (and its subclasses `BendRearrange`,
  `BendMove`, `BendFreeze`) are nodes placed as direct children of a prop. The aim ray checks the hit
  collider and up to 3 of its parents for them. A new kind of Bend = a new script extending `Bendable`
  that overrides `_do_bend()`.
- **Groups:** `player`, `enemy`, `pulse_target` (has `apply_pulse(impulse)`), `mote_hint`
  (has `get_hint_position()`), `dream_error`, `bendable`, `interactable`.
- **Physics layers:** 1 world, 2 player, 3 enemy, 4 interactable, 5 water, 6 projectile, 7 trigger,
  8 aim_only (the aim ray hits it, the player walks through it).
- **Sounds:** `AudioManager.play_sound("name")`. Real file paths go in `AudioManager.SOUND_FILES`;
  until a file exists, a synthesized placeholder beep plays.
- **Dialogue:** `DialogueManager.start(id)` is blocking (player stops, E/Click/Space advances);
  `DialogueManager.start(id, false)` is ambient (auto-advances, for Mote's comments).

## Code conventions (added in Phase 2a)
- **Dream Lens:** `DreamLens` node on the player (`player.lens`): `amount` (0..1), `is_raised()`,
  `is_in_use()`. Dream errors stay visible with the lens down. The raised lens lets Ren notice them.
- **More components:** `LightZone` (pool of lantern light, group `light_zone`: Drowsers can't enter
  it), `LanternGlow` (lantern on/off), `HintMarker` (a Marker3D Mote's arrow points at while `active`).
  Continuous Bends (`continuous = true`, e.g. `BendSpin` for clock hands) run while E is held;
  `BendReverse` calls the parent's `reverse()`.
- **Groups (new):** `light_zone`, `checkpoint` (the debug menu teleports to these), `debug_label`
  (placeholder name labels on props; hidden unless "Show placeholder labels" is on in F1, because
  they give dream errors away). NPC name tags and exit signs are real signs, not in this group.
- **Interaction range:** tap/hold E works within 3 m (Interactable/Bendable `max_range` default).
  Exceptions: Freeze on enemies (8 m). Dream-error notice ranges stay long.
- **Cutscenes:** use the `Cutscene` helpers (`begin`, `look_at`, `say`, `wait`, `end`) with `await`.
  Every cutscene checks `GameState.debug_skip_cutscenes` and jumps to its end result.
- **Story flags:** `GameState.set_flag("<area id>:<beat>")`, e.g. `"1-1:opening"`. Jumping to an
  area from the debug menu clears that area's flags so its cutscenes replay.
- **Area scripts** own their story flow (objectives via `GameState.set_objective`, hints, triggers).
  Reusable pieces: `story_trigger.tscn` (fires `triggered` once), `area_exit.tscn` (next area).
- **Enemy navigation:** put the level's solid boxes under a `NavigationRegion3D` and call
  `NavBaker.bake(region)` when the area loads (no manual baking).
- **NPC animations** (added 2026-11-30): `npc_placeholder.tscn` has an AnimationPlayer with
  keyframed `idle` (breathing, sway) and `walk` (step bob, waddle) clips that move its `Rig`
  node (the capsule or model). The script plays `walk` while walking (sped up to match
  `walk_speed`) and `idle` otherwise (talking, standing, `walk_radius = 0`).
  `wander_area` (a Rect2 in world x/z) = wander mode: walk straight to a random spot whose
  path is clear (a sphere cast against layers 1 and 4), idle for `idle_seconds`, repeat.
  Without it, `walk_radius` circles (1-boss). Tests park wanderers (`wander_area = Rect2()`).
- **Tests (headless):** `tests/load_all.gd` (every script/scene loads) and one play-through test per
  phase, e.g. `--headless --fixed-fps 60 --path . -s res://tests/phase2a_test.gd`.
  `tests/screenshots.gd` (needs a window) renders views of the Chapter 1 areas.

## Code conventions (added in Phase 2b)
- **Safety rule: a player who can't move can't be hurt.** Dialogue that locks movement (blocking
  dialogue, cutscenes) may only START when the player is on safe, stable ground and out of danger:
  `await Cutscene.wait_until_safe(player)` first (it waits for `player.is_on_safe_ground()`: on a
  floor that isn't moving, not swimming or knocked back, no chasing enemy within 10 m). In
  platforming or combat areas, use ambient lines instead (`DialogueManager.start(id, false)`).
  While `player.is_movement_locked()` is true: no Drowsiness, no Air loss, no knockback, and
  `fall_asleep()` is ignored (only falling out of the world, `fall_asleep(true)`, still counts).
  Bosses clear their hazards (`fight.stop()`) before any between-phase cutscene.
- **Noticed dream errors return to normal:** the prop gets a `restore_normal()` method that
  DreamError calls at the peak of its light-green flash. Props without the method just flash.
- **Drowsiness floor:** `GameState.drowsiness_floor` (0-50). `player.fall_asleep()` raises it by 10;
  `GameState.collect_anchor(chapter)` resets it (and grants the chapter's ability, and shows the
  HUD's Anchor banner). The HUD draws it as a line on the Drowsiness bar.
- **Bendable:** `enabled` (off = can't be Bent right now) and `required` (a Bend the story needs:
  if you can't afford it, it takes what you have; free at 0). The prompt shows `cost_for(lucidity)`.
- **Bosses:** the area script owns the story (intro, between-phase cutscenes, defeat, closing) and
  a separate fight node owns the gameplay (`start_phase(n)`, `stop()`, signal `phase_won(n)`); see
  `area_1_boss.gd` + `scenes/bosses/lamplighter_fight.gd`. Boss HUD bar: `player.hud.show_boss_bar()`,
  `set_boss_bar()`, `hide_boss_bar()`. Falling asleep mid-fight restarts the current phase but
  keeps progress already made.
- **Debug starts:** an area in `data/areas.json` can list `"debug_starts"`: the F1 menu adds one
  button each, which sets `GameState.debug_boss_start` (1, 2, ...) before loading the area. The area
  reads it once in `_ready()` and sets it back to 0.
- **Dawnbreak:** `player.dawnbreak` (Q, 6 s cooldown). Nodes in the group `dawnbreak_target` with
  `on_dawnbreak(full_power)` are hit when within 14 m and in line of sight. It also leaves a
  6-second pool of dawn light (a LightZone) where Ren stood.
- **Groups (new):** `dawnbreak_target`.

## Code conventions (added in Phase 3a)
- **"Can Ren see it?":** `SightCheck.player_sees(node, point)` (and `player_sees_any`): inside
  the camera's CURRENT view (so the lens's FOV 55 and its round frame count), nothing solid
  (world layer) in between, and Ren's eyes open (`player.eyes_open()`). Echoes, the look-away
  poster and the chalkboard all use it; it works in headless tests.
- **Echoes** (`scenes/enemies/echo.tscn`): off until `set_active(true)`; move only while no
  point of them is seen; `reset()` puts them back (areas call it on `player.respawned`).
  Touch fills Drowsiness fast; `whisper_line` Echoes also whisper (ambient `ECHO` lines).
  `direct_chase` = glide through the air (rise to Ren's height first, so they stay in view).
  They never move while movement is locked.
- **Dawnbreak targets can decide:** a target with `is_hit_by_dawnbreak()` is used instead of
  the 14 m range check (Echoes: every one in view, any distance).
- **School pieces:** `hallway_module.tscn` (an 8 m hallway slice built in code; `look_seed`
  and `distortion`), `classroom_door.tscn` (tap E opens; `entered` signal; `locked`,
  `next_area` = walking in leaves the area), `lens_text.gd` (dream error that swaps two
  Label3Ds: trophy case, calendar, report card), `grade_step.tscn` (`grade` A-F).
- **Rotations in `.tscn` files:** the 9 numbers of a `Transform3D` are the basis ROWS.
  Facing +X (turned +90 degrees): `Transform3D(0, 0, 1, 0, 1, 0, -1, 0, 0, x, y, z)`; facing -X:
  `Transform3D(0, 0, -1, 0, 1, 0, 1, 0, 0, x, y, z)`.

## Code conventions (added in Phase 3b)
- **Echo Call:** `player.echo_call` (F, 4 s cooldown, 30 m range). Nodes in the group
  `echo_call_target` with `on_echo_call(origin)` are reached when the ring gets to them
  (distance / `ring_speed`). `EchoCall.spawn_ring(parent, origin, radius, seconds, color)` draws
  a ripple anyone can reuse. `hidden_platform.tscn` is always solid but only visible for 10 s
  after a call (there's a station in the test room).
- **The Examiner fight** (`examiner_fight.gd`): phase 1 answer sheets (Pulse a sheet = it flies
  at the face), "?" projectiles and ink marks; phase 2 the Mara-Echo (`mara_echo.gd`: it mirrors
  while Ren moves or attacks, and fades if Ren stands still and lets it come close); phase 3 the
  question storm, the YES/NO panels (choosing one heals it: the trap) and the floating question
  (a `dream_error` that refills Lucidity for a full-power Dawnbreak).
- **DreamError.reset()** makes a noticed error noticeable again (the Examiner's question is
  asked again after every answer).
- **Prop helpers:** `phone_anchor.tscn` (`start_buzzing()`, `taken`, `hold_in_front(camera)`),
  `answer_panel.tscn` (`chosen(answer)`).

## Code conventions (added in Phase 4a)
- **Calm water:** `player.calm_water = true` (Ch. 3 house) makes swimming in still water count as
  safe ground, so cutscenes may start while Ren floats. A current pulling at Ren makes it unsafe.
- **Currents:** `player.set_flow(source, velocity)` / `player.clear_flow(source)` add a pull while
  swimming (never while movement is locked). `ComfortZone` (`comfort_zone.tscn`, `size`) uses it:
  inside, Air refills, Drowsiness rises, Ren drifts to its middle; signals `rested_first_time`,
  `getting_drowsy`.
- **Air per area:** `player.air.drain_rate` (0 = Ren can breathe, 3 = about 33 s of breath).
- **Soggy Mote:** `player.mote.set_soggy(amount, seconds)` (0 = crisp paper, 1 = dissolving).
  `GameState.mote_hud_strength` (0..1) dims the hint arrow and enemy warnings (after the confession).
- **Memory rooms:** `memory_figure.tscn` (a glowing see-through person; `appearance` = a model
  drawn in the glow, `fade_to(amount, seconds)`, `set_tint(color, seconds)`, WARM/ECHO/COLD).
  `EchoMemory` (a Marker3D, group `echo_call_target`): while `listening`, an Echo Call within
  `hear_range` fires `heard` (the part of a memory Ren never heard).
- **Other props:** `swap_error.gd` (a dream error that swaps `wrong` nodes for `normal` ones:
  the dry fishbowl, the underwater candle), `swing_door.gd` (a hinge that `open()`s),
  `drift.gd` (gentle floating bob/sway for decor and loose furniture).

## Code conventions (added in Phase 4b)
- **The Tide Keeper fight** (`tide_keeper_fight.gd`, non-violent): the water level IS its health
  (`WATER_LEVELS` per open drain; the fight moves the WaterVolume node). Phase 1 comfort currents
  (a `set_flow` toward the nearest comfort zone + Drowsiness, with a glowing streak); phase 2 heavy
  controls (`player.speed_multiplier`), memory illusions that pull and, if reached, re-seal the
  last drain, and illusion drain copies. `set_progress(n)` for debug starts.
- **Drains** (`drain.tscn`, class `Drain`): `kind` (bathtub, sink, grate, gutter), hold E to open
  (`opened`), `reseal()`, `real = false` = an illusion copy (Bending it or an Echo Call pops it).
- **Unlock** (Anchor 3): `sealed_door.tscn` (class `SealedDoor`): tap E opens it only with the
  `unlock` ability (`unlock()`, `unlocked`). `appears_on_unlock` = only a glowing keyhole until
  then (a patch fills the wall opening), and the door grows in. `next_area` and a starry void
  behind it. Test-room station in the south-west.
- **Mote after Ch. 3:** `player.mote.dissolve()` (paper scraps, then hidden) and
  `GameState.mote_hud_strength = 0`. The flag `3-boss:mote_gone` is set; Chapter 4 decides how
  Mote returns (if at all) before the ending.
- **Other:** `tide_keeper.tscn` (`set_sadness`, `heal_pulse`, `lie_down`, `close_eyes`,
  `dissolve` into upward rain, `goodbye` signal), `front_door_key.tscn` (`appear()`, `taken`).

## Code conventions (added in Phase 5a)
- **Chapter 4 has no Mote:** areas call `player.mote.hide_instantly()` and set
  `GameState.mote_hud_strength = 0` in `_ready()`.
- **Void scenery:** `scenes/props/starfield.gd` (a Node3D: `star_count`, `star_radius`,
  `debris_count`, `debris_min_distance`/`debris_max_distance`, `random_seed`) draws stars and
  slowly turning dream debris around its position. Stars ignore fog.
- **Collapse effects:** `CollapseDebris.burst(parent, origin, count, spread, color, fall)` (falling
  chunks that free themselves), `await CollapseDebris.drop(piece, shake_seconds, fall)` (shake,
  lose collision, fall) and `CollapseDebris.restore(piece, start)`.
- **`fading_lantern.tscn`** (class `FadingLantern`, group `dawnbreak_target`): `on_dawnbreak()`
  lights it for `burn_seconds` (full power: `full_power_burn_seconds`), it sputters for the last
  `warning_seconds`, then goes out. `light_now(seconds)`, `put_out()`, `lit`, signal `lit_changed(on)`.
  Its LightZone keeps Drowsers out while lit.
- **`porcelain_mask.tscn`** (class `PorcelainMask`): `mask_id`, `title`, `doubt_conversation`
  (ambient, once, within `speak_range`), `break_conversation`, `tilt`. Tap E = `break_mask()`
  (adds `mask_id` to `GameState.masks_broken`; `break_mask(true)` = no line, for debug starts).
  Signals `approached`, `broken`. It faces +Z.
- **`sleeping_doors.tscn`** (class `SleepingDoors`): a 6 x 7 m double door; the keyhole needs the
  `unlock` ability (`unlock()`, `is_open`, signals `unlocked`, `entered`). Walking through goes
  to `next_area`. Ren's side is +Z.
- **Area 4-1 floors** (`area_4_1.gd`): `Floor` TOP/DUSK/LOOPS/WATER; `_fall_to(floor)` (fade +
  land), `_arrive(floor)` (no fade, used by the debug starts). Loop settings are the constants at
  the top (`LOOP_SECONDS`, `LOOP_SLICES`, `LOOP_CHANGES`, `FIRST_ECHOES`). A dark hallway slice
  uses `set_process(false)` (not `process_mode`, which would also switch off its door).

## Code conventions (added in Phase 5b)
- **The Somnarch fight** (`somnarch_fight.gd`, class `SomnarchFight`; story in `area_4_boss.gd`):
  `health()` is the boss bar (a third per phase); `set_progress(n)` for debug starts;
  `set_dark(on, s)` dims the arena's environment and lamps; `set_flooded(on, s)` raises the water
  and makes the ceiling solid. Phase 3 constants (`PULL_SPEED`, `SWIRL_SPEED`, `BUBBLE_WEAKEN`,
  `REACH_RANGE`, `AIR_DRAIN`) are at the top.
- **`somnarch.tscn`** (class `Somnarch`): `unmask()`, `set_unmasked(on)`, `set_dark(on)` (only
  the eyes glow), `stun(s)`, `flash_hit()`, `vanish()`, `appear_at(point)`, `shatter()`,
  `soften_into_light(point)`; signals `pulsed`, `dawnbroken`, `echo_called`. With `is_copy` on it
  answers Echo Call: `is_real` = its voice echoes back (gold ripple), a fake answers flat (grey).
- **`dusk_orb.tscn`**: the question-mark projectile script with bigger numbers (+30 Drowsiness).
- **Endings:** `GameState.ending` ("normal"/"true") is set by 4-boss; area `4-end`
  (`ending.tscn`) plays it with its own Camera3D (no player), then goes to the main menu.
  Debug starts 1 = Normal, 2 = True. `GameState.ANCHORS[4]` is the heartbeat.
- **Never `await` a tween or signal that may already be over** (with cutscenes skipped, a 0.05 s
  tween can finish during an earlier wait): check `tween.is_running()` first.

## Code conventions (boss body language, added 2026-11-27)
- **`BonePoser`** (`scripts/systems/bone_poser.gd`): poses a rigged model in code. `setup(skeleton,
  frame, names)`, `pose_to({"LeftArm": Vector3(pitch, roll, yaw)}, s)` in degrees in the frame's
  axes (+ pitch swings a limb forward and leans an upward bone back; + roll lifts the right arm
  out; yaw swings a raised arm across the body), `rest()`, and `cycle` (radians, refilled each
  frame by the owner for breathing/walking/swimming). Used by the Somnarch (Ren rig) and the Tide
  Keeper (whale bones).
- **Pose check:** `tools/pose_preview.gd -- <somnarch|tide_keeper|examiner> <folder>` (needs a
  window) renders every pose into one contact sheet.
- **Boss spec:** `docs/boss_mechanics.md` lists each boss's moves, phases, death and the
  model/rig/animation work still needed (for hand-made animation later).
- **Examiner:** starts the intro as a heap and `rise()`s; `collapse(s, with_paper)`,
  `boom()` (nods its question), `collapsed`.

## Code conventions (photo-real surfaces, added 2026-11-29)
- **`surface.gdshader`** (`scenes/props/materials/`): CC0 photo textures projected in world
  space (level boxes need no UVs). Three slots, picked by face direction: `floor` (up), `ceil`
  (down), `wall` (the rest). Each slot has `_albedo`, `_normal`, `_rough`, `_size` (metres per
  repeat), `_color` (the colour the surface has ON AVERAGE: levels keep their old flat colour
  here) and `_mean` (the albedo texture's real average, from `tools/texture_means.gd`). The
  photo is scaled by color / mean, so a surface is never darker than its colour asks for.
  Set `_color` = `_mean` for the photo's own look.
- **Checker mode** (floor slot, the Ch. 2 school floors): `checker_size` (metres per square,
  0 = off), `checker_offset` (lines the squares up with the photo's grout), `checker_dark` (the
  dark squares; light ones use `floor_color`). `floor_size` must be a whole number of squares.
- **Round walls** (wall slot): `wall_round = true` and `round_center` (the cylinder's world x, z)
  wrap the wall texture around a round tower, ring or tier with a whole number of repeats. Every
  `CSGCylinder3D` with a radius of 1 m or more needs it (a flat projection smears into stripes).
  Give flat cut-outs into a round piece their own flat copy of the material.
- **The Loop rule:** every texture repeat in `hallway_module.gd` (each `_size` and
  `checker_size`) must divide `area_2_1.gd`'s `LOOP_LENGTH` (48 m), or the floor and walls jump
  when the loop moves Ren back.
- **Shared materials:** `scenes/props/materials/surfaces/*.tres` (cobble_ground, stone_wall,
  stone_brick, wood_floor, plaster, roof_tiles, stone_tiles, timber, school, school_checker,
  lake_bed, house_siding, wallpaper_room, plaster_room, brick, marble_hall, hall_stone, city). A
  level uses one directly or a
  local copy with its own `_color`s; code duplicates them (`town_house.gd` and
  `hallway_module.gd` `_surface()`).
- **Nothing textured may move:** the textures are laid in world space, so they would slide across
  a moving object. Keep surface materials off anything that runs `drift.gd` or `swing_door.gd`,
  has a Bend (a `Bendable` child), or sits under such a node; furniture and decor keep their
  own materials (a material shared with a moving prop stays as it is, like 3-1's `Mat_wood`).
- **Textures:** `assets/textures/<polyhaven_id>/<id>_diff.jpg`, `_nor_gl.jpg`, `_rough.jpg`, from
  Poly Haven via the Blender MCP, 1k (2k for big ground). Their `.import` files need
  `compress/mode=2`, `mipmaps/generate=true` and, for normals, `compress/normal_map=1` (a
  headless `--import` makes them 2D textures otherwise). Credit each set in `ASSETS.md`.
- **CSG cut-outs** (`operation = 2`) give their material to the faces they cut: give them the
  wall's material, or those faces show Godot's plain default.
- **Too dark?** `tools/brightness.gd -- <before> <after>` compares screenshot folders and flags
  any shot more than 15% darker. Fix areas that are meant to be lit with decoration lights
  (torches, lanterns, sconces: an emissive mesh plus an `OmniLight3D`, shadows off), never with
  a `LightZone` or `dawnbreak_target`, and never where darkness is the gameplay.
- **Screenshots of a scene with no player** (the ending): a `SHOTS` entry whose 6th value is
  `true` is a still shot (`_still_shot` in `tests/screenshots_shots.gd`). Its first value is
  the scene's path; the scene's root script is taken off (it would play the ending and leave
  for the menu), its CanvasLayers are hidden, and a camera of its own takes the picture. Still
  shots run last.
- **Test:** `tests/surfaces_test.gd` (headless): textures credited and imported right, every
  surface material complete with correct means, textured areas (`TEXTURED_AREAS`) have no old
  placeholder shaders or untextured boxes, each uses surface materials, round pieces use
  round walls, nothing textured moves (`check_static_surfaces`), town houses and hallway slices
  textured (with the Loop rule).

## Code conventions (debug free-fly, added 2026-11-29)
- **Free-fly** (debug builds only): `player.set_freefly(on)` / `player.freefly` (N or the F1 box):
  no gravity, `collision_mask = 0` (the layer stays, so triggers still fire), WASD flies where the
  camera looks, Space/Ctrl up/down, Shift faster. `player.is_protected()` (= movement locked or
  free-fly) is what Drowsiness, Air and knockback check; `fall_asleep()` is ignored, even forced.
  Test: `tests/freefly_test.gd`.

## Code conventions (babble voices, added 2026-12-04)
- **Babble voices** (`scripts/systems/babble_voice.gd`, class `BabbleVoice`): no voice acting;
  while a line types out, the speaker "talks" in synthesized gibberish syllables. Each speaker
  in `data/dialogue/*.json` needs an entry in `BabbleVoice.VOICES` (pitch, harmonics, pace,
  noise, echo...; the comment above it explains every field). `plan(speaker, text)` picks the
  syllables (seeded by the line, so a line always sounds the same; questions rise, "." falls,
  "!" louder, "..." quieter); `syllable(speaker, semitone, vowel)` builds and caches one.
- The dialogue box plays them on the `Voice` bus (ambient lines 6 dB quieter) and pauses
  typing after punctuation (`COMMA_PAUSE`, `SENTENCE_PAUSE`). Skipping the typing skips the rest.
- **Listen without playing:** `tools/voice_preview.gd -- <folder>` writes one WAV per speaker
  saying the same line (`voice_preview/` is git-ignored).
- Test: `tests/voices_test.gd`.

## Code conventions (settings screen, added 2026-12-06, ahead of Phase 6)
- **Settings** (`scenes/ui/settings_menu.tscn`, opened from the main menu and the pause menu):
  volume per bus (Master, Music, Sound Effects, Voices), mouse sensitivity (percent of
  `GameState.DEFAULT_MOUSE_SENSITIVITY`) and the Dream Lens hold/toggle. Values live in
  `GameState` (`volumes`, `mouse_sensitivity`, `lens_toggle`); every change is applied and
  saved at once to `user://settings.cfg` (`save_settings()`, `load_settings()` at startup).
- **Master volume starts at 20% on purpose** (asked for on 2026-12-06); the other buses
  start at 100% (of Master). A new setting = one more row in `settings_menu.gd` `_ready()`
  plus a key in `save_settings()`/`load_settings()`.
- Esc closes the settings screen only (the menu under it stays open).

## Code conventions (Chapter 1 dream-town look, added 2026-12-05)
- **Tripo Studio models** (`assets/dream_town/`, baked by `tools/tripo_bake.py`) face **+X** in
  Godot (not +Z like the older API exports). Each is used through a wrapper scene in
  `scenes/props/dream_town/` that scales and turns it to fill the old part's place, so the
  prop scripts keep their node names (`$Base`, `$Cage`, `$Globe`, `$Body`, `$Head`).
- (2026-12-06) Only five are in the game: the 1-3 stepping stones (`clock_face.frame`, an opt-in
  model around the dial, default off), the 1-boss arena lanterns (also the 4-boss moon lanterns),
  the Dusk Lantern, the cat statue and the candle. The rest of `assets/dream_town/` and the rigged
  townsfolk (`assets/characters/npc_*.glb`, `scenes/characters/npc_*.tscn`) are kept but not placed.
- The cat statue was cut in two in Blender so the head turns; its `Head` pivot sits under the
  model's off-centre head, with the glowing eyes moved onto the face.
- NPC rigs: `tools/rig_npc.py` (Mixamo bones from the mesh shape, distance weights) and
  `scenes/characters/townsfolk_model.gd` (lowers the T-pose arms at load).

## Assets
- All assets live in `assets/` and are listed in `assets/ASSETS.md` with their license.
- Read `assets/ASSETS.md` before using anything, and pick assets by file name.
- Only use assets that are already in the folder. Don't download anything. **Exception (allowed
  2026-11-21):** models and textures may be imported through my Blender (Blender MCP: Poly Haven,
  Sketchfab, Poly Pizza), exported as `.glb` into `assets/`, with the license in `ASSETS.md`.
  Prefer CC0; CC-BY needs the author credited; never use NonCommercial/NoDerivs models.
- If a needed asset is missing, build a **placeholder** (CSG shapes or primitive meshes with a
  distinct color and a Label3D name) and add a line to `assets/NEEDED.md` describing what I
  should find (e.g. "Lantern-head character, low-poly, 3D").
- Keep placeholders easy to swap: one scene per character or prop, so replacing the mesh
  doesn't break scripts.

## Character models (Tripo, added 2026-11-27)
- Rigged character models live in `assets/characters/` (Tripo exports, kept low poly: about
  4k triangles). They face **+Z** on import, so every scene turns them 180 degrees to face -Z.
- In use: `mote_fox.glb` (Mote, `mote.tscn`), `lamplighter.glb` (Body of `lamplighter.tscn`),
  `tide_keeper_whale.glb` (Model of `tide_keeper.tscn`), `ren.glb` via
  `scenes/characters/ren.tscn` (memory figures Ren 14 and 19), `mara.glb` via
  `scenes/characters/mara.tscn` (Mara memory figures, the 3-boss illusion, and the Mara-Echo,
  whose `ArmLeft`/`ArmRight` pivots drive the arm bones).
- **Posing the Lamplighter in code** (no animation clips): `pose_to({"LeftArm": Vector2(pitch, roll)}, s)`
  in degrees (pitch = swing forward, roll = out to the side, + for the right arm), `rest_pose()`.
  `glide_to` walks (leg cycle), `leap_to` jumps a gap, `point_at_player`, `spread_arms`,
  `cup_to_head`; `ArmRight.rotation.x` still raises the right arm (reach, raise_arm, kneel).
  `set_glass_cracked(true)` shows the cracked lantern glass (fight phase 2 on).
- The Lamplighter's coat was moved off the arm bones (only the sleeves follow the arms). If his
  model is re-exported, redo it with `tools/reweight_coat.py` (vertices far from the arm's bone line
  blend to the torso bones).
- Waiting for a place: `robot.glb`, `cloaked_figure.glb` (`scenes/characters/cloaked_figure.tscn`,
  likely the Somnarch in Phase 5).

## First-person adaptation of the mechanics
- **Noticing dream errors (Lucidity):** Raycast from the camera center. Looking at an object in the
  `dream_error` group **through the raised Dream Lens** for ~0.6 seconds marks it noticed, fills
  Lucidity, plays a chime and a screen ripple (see "Dream Lens" under Approved adaptations).
- **Bend:** Objects in the `bendable` group glow when aimed at. Hold `E` to spend Lucidity and trigger
  that object's bend (become stairs, rotate, freeze, open a drain, and so on). Each bendable defines its own effect.
- **Pulse:** `Left Click`, a short-range cone that pushes enemies back.
- **Drowsiness:** A 0–100 bar. As it rises, add vignette, blur, and slower movement. At 100, fade to
  black and respawn at the last checkpoint ("fell asleep deeper").
- **Echoes (Ch. 2):** They move only when they are NOT visible to the player. Use a camera
  frustum check plus a line-of-sight raycast. This is the key horror mechanic, so make it feel right.
- **Air (Ch. 3):** Drains while underwater and is refilled by Warm Memory bubbles. Use swim
  movement (Space up, Ctrl down).
- **Dawnbreak (`Q`, after Ch. 1):** A light burst that stuns shadow enemies and clears darkness.
- **Echo Call (`F`, after Ch. 2):** A sound pulse that reveals hidden platforms and marks the real voice.
- **Unlock (after Ch. 3):** Interact with sealed doors.
- **Mote:** A small paper fox that floats near the player's view and speaks through the dialogue box.

## Controls
WASD move · Mouse look · Space jump/swim up · Ctrl crouch/swim down · Shift sprint ·
E interact/Bend · Left Click Pulse · Right Click (hold) Dream Lens · Q Dawnbreak · F Echo Call · Tab journal (fragments) ·
L journal (dialogue log) · Esc pause · Debug builds only: F1 debug menu · N free-fly

## Build phases
Work **one phase at a time**. At the end of each phase:
1. Make sure the project runs with no errors.
2. Update the debug menu (see "Debug menu" below) for every area built in this phase.
3. Commit to git.
4. Tell me what was built, how to test it (which scene to run, what to try), and what's placeholder.
5. **Stop and wait for my approval** before starting the next phase.

- **Phase 0 — Setup:** Godot project, folder structure, input map, autoloads, main menu → start game,
  F1 debug menu.
- **Phase 1 — Player & core systems:** First-person controller, HUD (Lucidity, Drowsiness, Air bars),
  dialogue box and DialogueManager reading JSON, interaction raycast, checkpoint and respawn,
  a small test room showing every system.
- **Phase 2 — Chapter 1: The Drifting Town** (split in two):
  - **2a:** Areas 1-1 to 1-3, Drowsers, cutscenes as simple camera moves plus dialogue
    (opening, Lamplighter sighting), light puzzle, gears, pendulums, clock-face time puzzle.
  - **2a.5:** the Dream Lens (see Approved adaptations): lens item, 1-1 hand-over, noticing through the lens.
  - **2b:** the Lamplighter boss (3 phases), closing cutscene, Anchor 1 and Dawnbreak.
- **Phase 3 — Chapter 2: The Endless Hallway** (split in two):
  - **3a:** Areas 2-1 to 2-3: the Loop, the Silent Classroom with Echoes, the Stairwell of Grades.
  - **3b:** the Examiner (3 phases, including the Mara-Echo and the Yes/No trap), closing
    cutscene, Anchor 2 and Echo Call.
- **Phase 4 — Chapter 3: The Drowned House:** Swimming and Air, comfort zones, memory rooms,
  Mote's confession, the Tide Keeper (non-violent), Anchor 3 and Unlock.
- **Phase 5 — Chapter 4: The Throne of Sleep:** Collapsing Descent remix floors, Hall of Masks,
  the Somnarch (3 phases), the final choice, and both endings.
- **Phase 6 — Wrap-up:** Memory Fragments journal, collect-all-7 bonus scene, save/load,
  settings (mouse sensitivity, volume, Dream Lens hold/toggle via `GameState.lens_toggle`), credits screen generated from `assets/ASSETS.md`.
  Also draft the collect-all-7 letter as `data/letter_draft.txt` for my review before using it.

## Debug menu (F1)
- `scenes/ui/debug_menu.tscn`, autoloaded as `DebugMenu`. Only exists in debug builds
  (`OS.is_debug_build()`), so it deletes itself in release exports.
- Lets me jump to any chapter/area and toggle abilities on/off, so I can test later chapters
  without replaying. Jumping can auto-set abilities to what the player has at that chapter.
- "Free-fly (N)" box: fly through walls with no gravity and no harm (same as pressing N).
- The area list is read from `data/areas.json`. **Every phase:** when an area is built, set its
  `"scene"` path there (empty = placeholder scene). If a phase adds something worth jumping to or
  toggling (a boss phase, a checkpoint, fragments collected, all masks broken, an ending),
  add it to the debug menu in that same phase.

## Approved adaptations
These first-person changes to the Story Bible are approved. Follow them when building each chapter.

**Controls and core systems**
- **E does two jobs:** TAP E = interact (talk, pick up, Unlock). HOLD E = Bend. The on-screen prompt
  shows which one applies to the aimed-at object.
- **Clock hands (Ch. 1 time puzzle):** aim at a clock face and hold E; the hands spin and snap to the
  nearest hour on release. The face glows gold at 6:00.
- **First-person platforming** (gears, pendulums, grade stairs): blob shadow under the player,
  coyote time (short jump grace after leaving a ledge), jump buffering, close-together checkpoints.
  Grade letters are large and printed on the front of each step.
- **Mote in view:** small, bobbing in the lower-right, fades out while aiming at something bendable
  or noticeable.
- **Mote-controlled HUD:** a hint arrow and edge-of-screen enemy warnings, built in Phases 1–2, so that
  Ch. 3 (Mote's confession) has something to dim.

**Dream Lens (core item, added in Phase 2a.5)**
- Mote folds a paper lens for Ren in the 1-1 opening, right after "See that? That's wrong...".
  It's the `lens` ability in GameState (the debug menu can toggle it).
- **Hold Right Click** to raise it (a toggle option comes with the Phase 6 settings): the view zooms
  a little (FOV 75 -> 55) and a folded-paper lens frame covers the screen edges.
- Dream errors can **only** be noticed through the raised lens (~0.6 s). Without it, the aim ray
  and crosshair ignore them.
- **Anomalies are visible with the lens down.** Hold the lens on one until the noticing ring
  fills to restore its normal appearance.
- **Noticed errors return to normal** (replaces "stays wrong once noticed"): the whole object
  flashes light green for about a second and turns into its normal version (the clock gets 12
  hours, the fountain flows down, the signpost stops scrambling, the mailbox shadow points away
  from the lamp, the backward clock runs forward). The stairs hanging off the wall in 1-2 have no
  normal version, so they fold away. If an error's wrongness is ever needed for a puzzle, ask first.
- While the lens is up: half speed, no sprint, no Pulse. **Bend still works.** Mote hides.
- **Echoes (Ch. 2):** their "am I visible?" check uses the camera's current FOV, so raising the
  lens narrows the view and lets Echoes creep in from the edges.
- Later ideas already agreed: lens Lucidity errors in boss arenas (risky to use mid-fight); in the
  Hall of Masks the lens can show fake masks, but it must **not** identify the Somnarch's real copy
  (that stays Echo Call's job). The lens keeps working after Mote's confession.

**Combat and enemies**
- **Falling asleep deeper (penalty):** each time, the minimum Drowsiness goes up by 10 for good (the
  bar can't drain below it; you wake up at it). Capped at 50 so it can't become unwinnable, and
  reset to 0 when you collect an Anchor. A marker line on the Drowsiness bar shows it.
- **No harm while locked:** dialogue that locks movement only starts on safe, stable ground, out of
  danger; platforming and combat areas use non-blocking lines. While movement is locked the player
  takes no Drowsiness or other harm (see "Code conventions (added in Phase 2b)").
- **Lamplighter Phase 2 swings:** 1-second spatial "whoosh" sound plus a glowing floor arc before each
  swing; swings slow enough to step out of.
- **Examiner "bullet-hell":** every projectile comes from the Examiner's direction, glows, and moves
  slowly. Fewer but bigger threats.
- **Answer sheets:** any sheet caught in the Pulse cone flies at the Examiner automatically.
- **Dawnbreak vs. Echoes:** Echoes count as affected; every Echo in view is stunned.
- **Full-power Dawnbreak:** a Dawnbreak used while the Lucidity bar is full. Spends the whole bar and
  does extra damage.
- **Echo Call (Somnarch Phase 2):** the real copy's voice uses 3D positional audio AND shows a visible
  ripple.

**Story beats and scenes**
- **Examiner Yes/No trap:** "YES" and "NO" are two huge glowing panels in the world (no mouse cursor).
  Choosing one (aim + E) is the trap. A floating "ARE YOU GOOD ENOUGH?" on the Examiner's face is a
  `dream_error`: noticing it fills Lucidity.
- **Loop 3, "walk BACKWARD":** means pressing S (moving away from where you're looking). Mote hints it
  if the player is stuck.
- **Cutscenes:** camera stays in Ren's eyes, turned by scripted moves (look up at the clock, lower to
  kneel). Only the True Ending's "pull back out the window" is a free camera shot, never showing Ren's
  face. The Somnarch's unmasking is the first time the player sees Ren's face.

**Townsfolk**
- (Asked for on 2026-11-30) The 1-1 townsfolk wander the whole square (walk to a random spot,
  stand idle a few seconds, repeat) instead of the Bible's "walk in slow circles". The 1-boss
  townsfolk far below still walk in circles.

**Text changes**
- Tide Keeper, Phase 3: Ren's line is "I know. That's the problem. It doesn't feel like anything."
  (the Bible says "It doesn't anything."). It's already in `data/dialogue/ch3.json`; don't edit the Bible.

## Feedback backlog
Polish ideas from playtesting, to schedule later (not part of any phase yet).
- _(empty: the falling-asleep penalty was decided; see "Approved adaptations")_

## Rules
- Keep scope realistic for a solo beginner: simple animations, built-in navigation
  (NavigationAgent3D) for enemies, no complex rigging.
- Put all dialogue in `data/dialogue/*.json` rather than in scripts, so the story can be edited without code.
- Use signals and the GameState autoload instead of hard-coded references between scenes.
- Comment non-obvious code, since I'm learning from it.
- If a phase gets too big, split it and tell me.
