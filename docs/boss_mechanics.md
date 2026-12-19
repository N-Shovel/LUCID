# LUCID boss mechanics and body movement

A spec for the four bosses: what each one does in every phase, how it moves, how
it dies, and what is already built in code versus what still needs hand-made
animation or a better model. Written for whoever picks up the boss polish next
(Astra). The Story Bible (`LUCID_Story_Bible.txt`) is the source of truth for the
story; this file describes how it is played in first person.

## How the bosses are built

Every boss has the same three parts:

| Part | What it owns | Files |
| --- | --- | --- |
| The body | how it looks and moves: poses, gestures, hit reactions, death | `scenes/bosses/<boss>.gd` + `.tscn` |
| The fight | the gameplay of each phase: attacks, weak points, progress | `scenes/bosses/<boss>_fight.gd` |
| The area | the story: intro, cutscenes between phases, defeat, closing | `scenes/chapters/chN/area_N_boss.gd` |

The fight calls the body ("throw now", "flinch"); the body never decides
anything. A new animation only has to replace what a body method does inside;
the fight and the area keep calling the same method names.

### Moving the models without animation clips

The Tripo models are rigged but have **no animation clips**. All movement is
made in code by turning bones:

- `scripts/systems/bone_poser.gd` (class `BonePoser`): holds a pose per bone as
  (pitch, roll, yaw) in the boss's own axes and blends between poses with
  `pose_to({...}, seconds)`. A second layer, `cycle`, is filled every frame for
  repeating motion (breathing, walking, swimming). Used by the Somnarch and the
  Tide Keeper.
- The Lamplighter does the same thing inline in `lamplighter.gd` (`pose_to`,
  `_apply_pose`); it predates `BonePoser` and could move to it later.
- `tools/pose_preview.gd` renders a boss in every one of its poses into one
  contact sheet (needs a window):
  `Godot_v4.7.2-stable_win64_console.exe --path . -s res://tools/pose_preview.gd -- somnarch <folder>`
  (`somnarch`, `tide_keeper`, `examiner`). Use it after changing a pose.

### Replacing code poses with real animations

When a real clip exists for a move, the clean swap is:

1. Import the clip into the model's `.glb` (or an `AnimationLibrary`), with an
   `AnimationPlayer` (or an `AnimationTree` for blending) on the model.
2. In the body method (for example `Somnarch.throw_gesture()`), play the clip
   instead of calling `poser.pose_to(...)`. Keep the method name, its timing
   contract (for example `Somnarch.WIND_UP`, the moment the orb leaves the hand)
   and its signals.
3. Turn off the `BonePoser` (or remove those bones from it) while a clip plays,
   or the two will fight over the same bones.

The rigs are Mixamo-style for the people (`mixamorig_*` bones: Ren, Mara, the
Lamplighter, the robot), so Mixamo animations retarget onto them directly. The
whale has its own Tripo bone chain (see the Tide Keeper section).

## 1. The Lamplighter (Chapter 1, area `1-boss`)

The bar the others were brought up to (commit 8f18c2d).

- **Model:** `assets/characters/lamplighter.glb`, Mixamo rig. The coat was
  re-weighted off the arm bones (`tools/reweight_coat.py`), so only the sleeves
  follow the arms.
- **Built in code:** walking with a leg cycle (`glide_to`), leaps across the
  street with a crouch and tucked knees (`leap_to`), pointing at Ren,
  spreading his arms, cupping his lantern head, reaching up to light or snuff a
  lantern (`reach`, `raise_arm`), the swing with both arms flung out
  (`swing`), panting after a swing, being knocked back (`stagger`), vanishing
  and appearing, frozen look, cracked glass from phase 2.
- **Motion polish (2026-11-29):** the walk is locked to the ground he covers
  (no sliding feet, reversed when he drifts backwards, shorter strides when
  slow), a "weight" layer (leans into starts and back when braking, the torso
  trails turns, breathing when still, heaving while panting, nothing while
  frozen), overlapping gestures no longer fight (the newest `pose_to` owns its
  bones), turns into a walk or leap instead of snapping, a reach with a dip
  first, a swing wind-up (coil, crouch, arms drawn back) and follow-through,
  a hit recoil, and a hunched pant. Timings are unchanged.
- **Teleport effect:** `vanish` draws him in while his lantern flares, then
  squashes him away; `appear` stretches him back with a flick of the arms.
  Both leave `_spawn_dusk_puff` behind: dusk-purple smoke, lantern embers
  (rising when he leaves, swirling in when he arrives) and a 0.6 s warm glow.
- **Keyframed attacks:** the swing, the ember throw and the Drowser summon
  are played "frame by frame" from key poses (`_play_keys`; the lists
  `SWING_WINDUP_KEYS`, `SWING_KEYS`, `THROW_KEYS`, `SUMMON_KEYS` in
  `lamplighter.gd`): wind-up (ready, coil, tense), drive, strike, follow,
  recover; throw = draw an ember from his lantern, cock, fling, follow; summon =
  raise, slam, hold. A glowing smear trails his hands across the swing. The
  fight starts the throw 0.4 s and the summon 0.45 s before the wisp or Drowser
  appears (`THROW_LEAD`, `SUMMON_LEAD`), so the release lines up and the
  spawn times are unchanged. The swing's timing (1 s warning, 0.5 s swing,
  hit at 0.2 s) is unchanged; his feet stay put during the wind-up so the
  floor arc and the hit check match.
- **Idle and facing:** standing about he breathes (shoulders lift), shifts
  his weight from leg to leg, slouches, lets his arms swing loose and his
  lantern head drift (`_add_idle`); every 5 to 9 s a fidget (`_play_fidget`):
  a glance aside, a head tilt, a look down, or a hand up to check his lantern.
  It fades out while he walks, attacks, pants or is frozen. He faces the way
  he walks and turns smoothly (`turn_toward`, `TURN_SPEED`), stepping his feet
  when he turns on the spot; in phase 1 he turns back to Ren when he stops,
  throws or summons.
- **Pose sheets:** `tools/pose_preview.gd -- lamplighter <folder>` (timed, with
  effects), `-- lamplighter_keys <folder>` (every attack key pose) and
  `-- lamplighter_idle <folder>` (the idle and each fidget).
- **Phases:**
  1. *The Lanterns Burn:* shielded while four arena lanterns burn; drifts
     around throwing ember wisps and summoning Drowsers. Bend the lanterns out;
     then his head flickers and Pulse hits (3).
  2. *Total Darkness:* teleports next to Ren; a whoosh and a glowing floor arc
     warn of each swing (1 s); after a swing he pants: the window to Pulse (3).
  3. *Last Light:* tends the huge Dusk Lantern; Pulse knocks him away, Bend
     freezes him; Pulse the lantern's base 5 times while he isn't guarding it.
- **Death:** reels back clutching his head, the lantern head bursts into
  sparks, he sways and sinks to his knees, says his last words, slumps forward
  and burns away into drifting embers.
- **Would improve with hand-made animation:** a real walk and run cycle (feet
  that roll heel to toe), a proper fall onto his hands in the death.

## 2. The Examiner (Chapter 2, area `2-boss`)

- **Model:** none. It is a placeholder built from 30 separate school desks
  (`assets/school/school_desk_01.glb`), two chalkboard "arms" on shoulder
  pivots (`ArmLeft`, `ArmRight`), red ink drips and a giant grade circle face
  (`Head`). About 8 m tall. It stands in the middle of the hall and turns to
  follow Ren; it never walks (the fight's hazards are placed around its base).
- **Built in code (body language from the pieces themselves):**
  - Idle: the tower breathes and sways, the head bobs, each desk wobbles in
    its place.
  - Intro: it starts as a heap of desks and **rises**: the desks fly up into
    the tower from the bottom, the arms swing into place, the ink spreads back
    and the face lights up last (`rise()`).
  - Throw (question marks): the right board winds up while the tower leans
    back, then flings forward as the tower leans into the throw
    (`throw_pose`).
  - Slam (red-ink X): the left board lifts high and slams down; the whole pile
    sinks with a thud and every desk jumps (`slam_pose`).
  - Arms: each chalkboard arm has an elbow, a wooden-ruler forearm and a big
    chalk hand with four fingers and a thumb that curl (built in code,
    `_build_arm`). Phase 3 desk throws (`throw_object`): it reaches down, grabs
    a desk or a chair (half the time) off the floor, swings it back over its
    shoulder and hurls it from its hand; the desk flies from where the hand
    lets go. Question throws cock the elbow and flick the hand open; slams are
    a fist driven down; spreading its arms opens the palms.
  - Hit by an answer sheet: it rocks back, the head snaps up, the desks
    rattle (`flash_hit`), and cracks spread across the face.
  - Healed by YES/NO: it swells and lifts both arms in triumph (`heal`).
  - Phase 3 question: four heavy nods of the face per repeat, one per word of
    ARE. YOU. GOOD. ENOUGH? (`boom`), and it towers (scales up) over Ren.
- **Phases:**
  1. *The Pop Quiz:* slow glowing question marks that bounce off the walls,
     red-ink Xs that fill Drowsiness, four orbiting answer sheets: Pulse one
     into its face (4 hits).
  2. *Comparison:* the Mara-Echo (`mara_echo.gd`, Mara model, arm bones
     posed) mirrors Ren; Pulse passes through it; standing still lets it come
     close, stop and fade. The Examiner spreads its arms to summon it and
     then only watches.
  3. *The Final Question:* face fully cracked, the storm of question marks,
     ink and thrown desks; the YES and NO panels heal it (the trap); the
     floating question is a dream error that fills Lucidity; walk to its base
     and use a full-power Dawnbreak.
- **Death:** it shudders and its cracked face sags; then it comes down from
  the top: the head drops, the upper desks topple first and the rest cave in
  after them, the boards crash down and a burst of blank paper flies out. The
  red ink drains away and blank paper lies over the heap (`collapse`).
- **Needs a real model (biggest gap of the four):** the Examiner should be one
  rigged mesh, not a stack of props. Suggested rig:
  - Root, a spine of 3 to 4 bones up the desk tower (so it can bend and lean),
    a neck and a head bone for the grade-circle face, two shoulder + elbow +
    "board" bones for the chalkboard arms, and a few loose desk bones near the
    top that can wobble on their own (secondary motion).
  - Clips: `idle_sway`, `rise_from_heap` (the intro), `throw` (wind-up 0.6 of
    its length, release at 0.75), `slam` (impact at 0.82), `hit_recoil`,
    `heal_triumph`, `summon_spread`, `ask_nod` (4 beats), `tower_up`
    (phase 3 growth), `collapse` (top first, about 2.5 s) and a looping
    `heap_rest`.
  - The face needs a crack mask (it uses `examiner_fracture.gdshader` now) and
    the grade letter as a separate piece that can fall off.

## 3. The Tide Keeper (Chapter 3, area `3-boss`)

- **Model:** `assets/characters/tide_keeper_whale.glb`, about 9.3 m long, with
  photo barnacles. Tripo bones: `tripo__Root`, `tripo__Spine_0..3`, `bone_5`
  (tail), `bone_6` and `bone_7` (the two flukes), `bone_8` and `bone_9` (the
  pectoral fins; `bone_10` is the tip of one), `tripo__Head_0` (+ `bone_13`),
  `bone_11` (front of the head). No jaw or eyelid bones: the eyes are separate
  glowing spheres (`EyeLeft`, `EyeRight`) that close by squashing.
- **It is a non-violent boss:** Ren never attacks it. It is solid (world
  layer) and stays in place in the attic, so it swims in place rather than
  travelling (moving a 9 m collider around a flooded room would trap Ren).
- **Built in code:**
  - Swimming in place: a slow wave runs down the spine to the flukes, the fins
    scull in time, the head bobs against the tail and turns to follow Ren
    (up to about 25 degrees), and the whole body drifts up and down.
  - Comfort current: it lifts its head, swells a little and breathes the
    current out with a long sigh (`exhale`).
  - Calling up the memory illusions: it lifts its head high (`call_out`).
  - An illusion heals it: a happy flick of the tail and a warm glow
    (`heal_pulse`).
  - Growing sadder (each drain): the eyes turn pale blue, it sinks lower,
    swims slower, its fins hang and its head droops (`set_sadness`).
- **Phases:**
  1. *The Warm Current:* comfort currents pull Ren toward cozy spots and fill
     Drowsiness; Bend the bathtub and kitchen sink drains open.
  2. *The Pleading:* heavy controls; Grandma and Mara illusions pull Ren in
     (reaching one heals it and reseals the last drain); the basement grate
     and the rain gutter each have an illusion copy that Echo Call pops.
  3. *Letting Go:* the water is gone; it lies on the floor struggling to
     breathe; Ren kneels beside it; tap E: "Say goodbye."
- **Death (letting go):** stranded on the floor it heaves for breath every
  few seconds (the chest lifts, the head rises with it, the fins flap weakly,
  the tail twitches). When Ren says goodbye it closes its eyes, the breathing
  slows and stops, the fins go flat, and its body becomes gentle rain falling
  upward (`lie_down`, `close_eyes`, `dissolve`).
- **Would improve with hand-made animation:** a real swim loop (whale swims
  are mostly a tail-and-fluke motion; the code wave is a sine), the lift of
  the head and a mouth opening for the lullaby and the exhale (needs a jaw
  bone), eyelid blend shapes instead of squashed spheres, a roll onto its
  side as it lies down (now the whole body rolls 20 degrees), and the
  struggle as a hand-timed loop. Clips: `swim_idle` (loop), `exhale`,
  `call_out`, `happy_flick`, `sad_swim` (loop), `lie_down`, `struggle_breath`
  (loop), `last_breath`.

## 4. The Somnarch (Chapter 4, area `4-boss`)

- **Model:** placeholder. Masked (before the unmasking only): the cloaked
  figure, rigged in Blender with Mixamo bone names
  (`assets/characters/cloaked_figure_rigged.glb`, made by `tools/rig_cloak.py`
  with smooth position-based weights so the layered cloak doesn't tear), with a
  porcelain mask built in code. A second BonePoser mirrors every pose onto it,
  and the mask and eyes follow its head; at the unmasking its right hand comes
  up and draws the mask away. Unmasked (the whole fight): the Ren model
  (`ren.glb`, Mixamo rig) scaled to 2.4 m inside a robe of three blanket
  cylinders. See `assets/NEEDED.md`.
- **Built in code (BonePoser on the Ren rig):**
  - Resting stance: slumped, head bowed, breathing. Every gesture returns to
    the current resting stance.
  - Intro: after the unmasking, at "Then I'll make you stay." it straightens
    up to its full height (`straighten`). Its glowing eyes follow the head.
  - Phase 1: between blinks it **walks after Ren** in the dark (stopping 5 m
    away, never onto the throne's pillows); it winds its arm back over its
    shoulder and hurls each dusk orb (the orb leaves its hand after
    `Somnarch.WIND_UP` = 0.35 s); it raises a hand to call up Drowsers; pinned
    by Dawnbreak it flinches, arms across its face, turning away, knees giving
    (`stun`); a Pulse throws it back, arms flung out (`flash_hit`); during the
    moon lanterns it sits on the throne holding the dark up with both arms
    (`hold_up_the_dark`).
  - Phase 2: each copy holds a hand out and tilts its head as it asks its
    question (`ask_gesture`) and throws its question marks with the same throw.
  - Phase 3: it floats curled up, knees drawn in and arms around them, turning
    slowly in the current (`set_floating`); when it pleads, both arms reach for
    Ren (`plead_gesture`).
  - The final choice: the water freezes; it stops turning and cries into its
    hands, shoulders shaking with sobs (`cry`).
- **Phases:** see `somnarch_fight.gd`: 1. The Endless Dusk (dark arena, dusk
  orbs, Drowsers, Dawnbreak then Pulse 3 times, then four moon lanterns);
  2. The Endless Test (three copies, Echo Call finds the real one, 3 rounds;
  fakes shatter and wake Echoes); 3. The Endless Sleep (flood, whirlpool,
  anchor bubbles, swim to it).
- **Deaths (the two endings):**
  - *Destroy it (Normal Ending):* it arches back with its arms flung wide, a
    white flash, and it bursts into porcelain shards (`shatter`).
  - *Hold it (True Ending):* its arms open, then fold around Ren in a hug, and
    its body softens into light that drifts into Ren's chest
    (`soften_into_light`).
- **Needs hand-made work:**
  - **A real Somnarch model** (tall figure robed in layered blankets, smooth
    porcelain mask; underneath, Ren's own exhausted face with dark circles),
    rigged Mixamo-style so the current poses carry over. The blanket robe
    should be skinned to the spine and legs (now the robe cylinders stand
    still, so the curled float shows the legs through the front).
  - The masked figure's rig is a quick Blender rig (no fingers, the cloak
    only follows the legs 55%); a real model with one rig for both looks would
    let the mask be a prop on the head bone held by the hand bones.
  - Face: crying and exhaustion need facial blend shapes (eyes closing, brow,
    mouth); the code can only bow the head.
  - Clips: `idle_slump` (loop), `stand_up_slowly`, `walk_stalk` (loop),
    `throw_orb` (release at 0.35 s), `summon`, `flinch_from_light` (hold loop),
    `hit_recoil`, `hold_up_dark` (loop), `ask` (hand out), `float_curled`
    (loop), `plead_reach`, `cry` (loop), `shatter_arch`, `hug` (needs to line
    up with the first-person camera: arms should come in from the edges of
    Ren's view).

## Summary: what Astra would need to make

| Boss | Model work | Rig | Animation clips |
| --- | --- | --- | --- |
| Lamplighter | done | done (Mixamo) | optional: walk/run, swing, death fall |
| Examiner | **new rigged model** (desk tower, board arms, grade face) | spine, neck, head, 2 board arms, loose desk bones | idle, rise, throw, slam, recoil, heal, summon, ask nod, tower up, collapse, heap |
| Tide Keeper | add a jaw bone and eyelid blend shapes | spine chain exists | swim loop, exhale, call out, happy flick, sad swim, lie down, struggle loop, last breath |
| Somnarch | **new rigged model** (the cloak rig is a quick one) (blanket robe, porcelain mask prop, Ren's tired face with blend shapes) | Mixamo-style so current poses carry over | idle, stand up, stalk walk, throw, summon, flinch, recoil, hold dark, ask, float curled, plead, cry, shatter, hug |

No paid steps (Tripo credits or paid assets) were used for any of this.

## Pose contact sheets

`docs/boss_poses/` holds the current renders from `tools/pose_preview.gd` (front and side
view per step, in the order of `_steps()` in that tool): `somnarch_sheet.png`, `somnarch_masked_sheet.png`,
`tide_keeper_sheet.png`, `examiner_sheet.png`.

## Fight clips

`docs/boss_clips/*.gif` are short recordings of each fight, made with
`tools/fight_capture.gd` (see its header) and `tools/frames_to_gif.py`.
