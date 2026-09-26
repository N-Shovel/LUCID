# Needed assets

Things the game currently fakes with placeholders (or will need soon). When you find
one, drop it in `assets/`, add it to `ASSETS.md` with its license, and tell me the
file name so I can swap it in.

Look for free licenses that allow use in a game: CC0 is easiest, CC-BY is fine
(needs credit). Good sources: Kenney.nl, Quaternius, Poly Pizza, ambientCG,
freesound.org, OpenGameArt.

Status key: **[placeholder]** = something in the game stands in for it now.
**[upcoming]** = not built yet, needed in the phase shown.

## Phase 0: Setup
- [placeholder] Game icon: 128x128 or larger PNG/SVG, dusk sun / sleep theme. (Now: `icon.svg`, a flat drawn sun.)
- [placeholder] Title/UI font: a soft, dreamy, readable font (.ttf/.otf) for the menu and dialogue. (Now: Godot's default font.)
- [upcoming] Main menu music: a quiet, looping, lullaby-like track (.ogg).
- [upcoming] UI sounds: button hover and click (.ogg/.wav).

## Phase 1: Player & core systems
- [placeholder] Mote: a small low-poly origami/paper fox, 3D (.glb). No animation needed (it bobs in code). (Now: white prisms in `scenes/player/mote.tscn`.)
- [placeholder] Sound effects (.ogg). Save them in `assets/audio/sfx/` with exactly these names and they'll replace the synthesized beeps automatically:
  - `chime.ogg`: soft bell for noticing a dream error
  - `bend.ogg`: rising "whoom" when a Bend completes
  - `fail.ogg`: short low buzz (not enough Lucidity)
  - `pulse.ogg`: air whoosh for Pulse
  - `pickup.ogg`: sparkly pickup for Memory Fragments
  - `checkpoint.ogg`: gentle two-note chime
  - `bubble.ogg`: bubble pop underwater
- [placeholder] Checkpoint: a candle, lamp, or small glowing shrine, low-poly 3D. (Now: pillar + glowing sphere.)
- [placeholder] Memory Fragment pickup: a sticky note or paper scrap, low-poly 3D. (Now: yellow square on a stand.)
- [placeholder] Warm Memory bubble: can stay a glowing sphere, but a soft bubble texture or particle would help.
- [placeholder] Wooden crates, low-poly 3D (.glb). (Now: orange boxes.)
- [placeholder] Old-fashioned street lantern on a pole, low-poly 3D. (Now: pole + glowing box.)
- [placeholder] Stone fountain, low-poly 3D. (Now: cylinder basin.)
- [placeholder] Wooden signpost, low-poly 3D. (Now: post + board.)
- [placeholder] Floor/wall textures (cobblestone, plaster, wood). (Now: purple grid material.)
- [upcoming] Footstep sounds (stone, wood, tile) and swimming/splash sounds.

## Phase 2: Chapter 1, The Drifting Town
- [placeholder] Low-poly town kit: houses, rooftops, doors, windows (.glb). (Now: `scenes/props/town_house.tscn`, colored boxes with prism roofs.)
- [placeholder] Wooden park bench, low-poly 3D. (Now: two brown boxes in area 1-1.)
- [placeholder] Clock tower exterior, low-poly 3D. (Now: a tall box with a prism roof in area 1-1.)
- [placeholder] Clock face with separate hour and minute hands (.glb), so the hands can still turn in code. (Now: `scenes/props/clock_face.tscn`, disc + Label3D numbers + box hands.)
- [placeholder] Big brass gear, low-poly 3D, plus a small platform/cog piece to ride on. (Now: `scenes/props/gear_lift.tscn`, disc + box teeth + orange boxes.)
- [placeholder] Clock pendulum (rod + round bob), low-poly 3D. (Now: `scenes/props/pendulum.tscn`.)
- [placeholder] Floating paper lantern, low-poly 3D. (Now: glowing cylinder, `scenes/props/floating_lantern.tscn`.)
- [placeholder] Mailbox and small street lamp (for the "wrong shadow" dream error). (Now: boxes, `scenes/props/wrong_shadow.tscn`.)
- [placeholder] Stone staircase piece (for the stairs hanging upside down). (Now: boxes, `scenes/props/upside_down_stairs.tscn`.)
- [placeholder] Lantern-head character (the Lamplighter), low-poly, 3D. Tall and thin, long arms, a lantern for a head. No rig needed; arms can be separate pieces. (Now: `scenes/bosses/lamplighter.tscn`.)
- [placeholder] Blanket-like ghost creature (Drowser), low-poly, 3D. (Now: purple cone with a hood and slit eyes, `scenes/enemies/drowser.tscn`.)
- [placeholder] Simple low-poly villager characters: baker, old woman, child. (Now: colored capsules, `scenes/props/npc_placeholder.tscn`.)
- [placeholder] Wall graffiti texture or decal reading "Morning comes at six, if you let it." (Now: a Label3D on the alley wall in area 1-2.)
- [placeholder] Dusk skybox (purple-orange sunset). (Now: Godot's procedural sky, `scenes/chapters/ch1/ch1_dusk_environment.tres`; fine to keep if you like it.)
- [placeholder] Sound effects (.ogg) in `assets/audio/sfx/`, same drop-in rule as Phase 1:
  - `tick.ogg`: a single clock tick (the opening plays it slower and slower)
  - `yawn.ogg`: a soft, drawn-out yawn (Drowsers)
  - `blow_out.ogg`: a big breath snuffing out flames (the Lamplighter)
  - `whoosh.ogg`: something heavy swinging past (pendulums)
  - `gear.ogg`: a heavy mechanical clunk (a gear reversing)
  - `unfold.ogg`: paper rustling and unfolding (Mote appears)
  - `snap.ogg`: a small mechanical click (clock hands settling on an hour)
  - `door.ogg`: a deep rumble/grind (the tower opening up after the time puzzle)
- [upcoming] Eerie town music and boss music (.ogg).

## Phase 2a.5: Dream Lens
- [placeholder] Paper lens (origami frame around a round lens), low-poly 3D, for the hand-over in the
  1-1 opening. (Now: a white 12-sided disc with a pale blue center, built in `area_1_1.gd`.)
- [placeholder] Lens frame overlay (.png, transparent center), a folded-paper ring. (Now: drawn by
  `scenes/player/shaders/lens_frame.gdshader`; fine to keep.)
- [placeholder] `lens.ogg` in `assets/audio/sfx/`: a soft paper/glass sound for raising the lens.
- [upcoming] Footstep sounds on cobblestone and wood.

## Phase 2b: The Lamplighter boss, Anchor 1, Dawnbreak
- [placeholder] Boss arena lanterns: four big lanterns on stone pedestals, low-poly 3D. (Now: `scenes/props/boss_lantern.tscn`, boxes.)
- [placeholder] The Dusk Lantern: a huge ornate lantern on a wide stone base (about 5 m tall), low-poly 3D. The glass part should be a separate piece so it can glow. (Now: `scenes/props/dusk_lantern.tscn`, cylinder + cage + sphere.)
- [placeholder] Ember wisp: a small fireball or glowing ember, particles or a textured sphere. (Now: orange sphere, `scenes/bosses/ember_wisp.tscn`.)
- [placeholder] Anchor 1, a twin-bell alarm clock, low-poly 3D. (Now: gold cylinders, `scenes/props/alarm_clock.tscn`.)
- [placeholder] Candle in a brass holder, low-poly 3D (the "flame burns down" dream error). (Now: `scenes/props/downward_flame.tscn`.)
- [placeholder] Stone owl statue, low-poly 3D, with the eyes as separate pieces (they open through the lens). (Now: `scenes/props/watching_statue.tscn`.)
- [placeholder] Clock-face floor texture for the tower top (big numbers around the edge). (Now: grid material + Label3D numbers + box hands in `area_1_boss.tscn`.)
- [placeholder] Sound effects (.ogg) in `assets/audio/sfx/`, same drop-in rule:
  - `dawnbreak.ogg`: a bright rising chime / light burst
  - `ember.ogg`: a fireball being thrown (soft whoomp)
  - `hurt.ogg`: a dull thud when a wisp or a swing hits Ren
  - `boss_hit.ogg`: the Lamplighter taking a hit (glass rattling, a groan)
  - `clink.ogg`: a hit bouncing off a shield (glassy clink)
  - `snuff.ogg`: a big flame going out
  - `swing.ogg`: exactly 1 second of a heavy lantern whooshing (the warning before each swing)
  - `crack.ogg`: glass or stone cracking
  - `shatter.ogg`: a big lantern shattering
  - `alarm.ogg`: an old twin-bell alarm clock ringing (about 0.5 s, it repeats)
  - `rumble.ogg`: a deep rumble (the tower cracking apart)
- [upcoming] Boss music for the Lamplighter fight (.ogg), and a gentle "morning" cue for the closing.

## Phase 3a: Chapter 2, areas 2-1 to 2-3
- [placeholder] Faceless student (Echo), low-poly 3D: school uniform, smooth featureless head. Arms as separate pieces (the script poses them), so no rig is needed. (Now: `scenes/enemies/echo.tscn`, capsule + sphere + box arms.)
- [placeholder] School hallway kit, low-poly 3D: wall sections, a ceiling fluorescent light panel, a bank of metal lockers, a classroom door with a small window and a number plate. (Now: `scenes/props/hallway_module.tscn` builds boxes in code; `scenes/props/classroom_door.tscn`.)
- [placeholder] Checkered floor tile texture (black and white). (Now: `scenes/props/materials/checker.gdshader`; fine to keep.)
- [placeholder] Single locker with an opening door, plus a small hall pass card. (Now: `scenes/props/humming_locker.tscn`.)
- [placeholder] Trophy case (glass cabinet with 3 trophies and a name plaque). (Now: `scenes/props/trophy_case.tscn`.)
- [placeholder] School wall poster, wall calendar and a big report card (flat boards; the words are separate so they can change). (Now: `look_away_poster.tscn`, `wall_calendar.tscn`, `report_card.tscn`.)
- [placeholder] Student desk with chair, and a teacher's desk. (Now: `scenes/props/school_desk.tscn`, a box in area 2-2.)
- [placeholder] A pile of stacked spare desks (for the desk wall). (Now: `scenes/props/desk_stack.tscn`.)
- [placeholder] Chalkboard with a wooden frame. (Now: `scenes/props/chalkboard.tscn`; handwriting-style font would help, see below.)
- [placeholder] Small brass key. (Now: `scenes/props/classroom_key.tscn`.)
- [placeholder] Stair step block with a big letter grade on its front (could stay a plain block with a texture per letter A, B, C, D, F). (Now: `scenes/props/grade_step.tscn`.)
- [placeholder] Tall double doors for the FINAL EXAM (Now: red boxes in area 2-3.)
- [upcoming] A chalk-handwriting font (.ttf/.otf) for the chalkboard and the shaky "WHAT ARE YOU AFRAID OF?".
- [placeholder] Sound effects (.ogg) in `assets/audio/sfx/`, same drop-in rule:
  - `bell.ogg`: an old school bell ringing (2-3 s)
  - `thud.ogg`: a body landing hard on a tile floor
  - `hum.ogg`: a low electrical hum from inside a locker (about 1 s, it repeats)
  - `locker.ogg`: a metal locker door swinging open
  - `locked.ogg`: a locked door handle rattling
  - `door_creak.ogg`: a wooden classroom door creaking open
  - `slam.ogg`: a door slamming shut
  - `flicker.ogg`: fluorescent lights buzzing and flickering
  - `whisper.ogg`: an indistinct, breathy whisper
  - `crumble.ogg`: stone or plaster crumbling away
  - `rise.ogg`: something heavy lifting off quickly (a rising "whoom")
- [upcoming] Ambience: fluorescent hum loop for the hallway, and a tense chase cue for the stairwell (.ogg).
