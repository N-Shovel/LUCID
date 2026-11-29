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
- [placeholder] Old-fashioned street lantern on a pole, low-poly 3D. (Now: pole + glowing box.)
- [placeholder] Wooden signpost, low-poly 3D. (Now: post + board.)
- [done] Floor/wall textures (cobblestone, plaster, wood). (Every chapter and the ending now use CC0 Poly Haven photo textures, `assets/textures/`. The test room keeps the grid.)
- [upcoming] Footstep sounds (stone, wood, tile) and swimming/splash sounds.

## Phase 2: Chapter 1, The Drifting Town
- [placeholder] Low-poly town kit: houses, rooftops, doors, windows (.glb). (Now: `scenes/props/town_house.tscn`, modular timber fronts, glazed windows and pitched roofs, with photo-real plaster, roof tile, timber and stone textures.)
- [placeholder] Clock dial artwork to replace the plain numbered disc. The separate Blender hour and minute hands and brass bezel are already in `scenes/props/clock_face.tscn`.
- [placeholder] Stone staircase piece (for the stairs hanging upside down). (Now: boxes, `scenes/props/upside_down_stairs.tscn`.)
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
- [placeholder] Ember wisp: a small fireball or glowing ember, particles or a textured sphere. (Now: orange sphere, `scenes/bosses/ember_wisp.tscn`.)
- [placeholder] Anchor 1, a twin-bell alarm clock, low-poly 3D. (Now: gold cylinders, `scenes/props/alarm_clock.tscn`.)
- [placeholder] Unlit candle in a brass holder, low-poly 3D (the floating wax dream error). (Now: `scenes/props/downward_flame.tscn`.)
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
- [placeholder] School hallway kit, low-poly 3D: wall sections, a ceiling fluorescent light panel, a bank of metal lockers, a classroom door with a small window and a number plate. (Now: `scenes/props/hallway_module.tscn` builds boxes in code; `scenes/props/classroom_door.tscn`.)
- [done] Checkered floor tile texture (black and white). (Now: Poly Haven `floor_tiles_08` in checker mode, `scenes/props/materials/surfaces/school_checker.tres`.)
- [placeholder] Drop-ceiling (acoustic) tile texture, CC0, for the school ceilings. (Now: painted plaster; Poly Haven has no ceiling-tile set.)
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

## Phase 3b (the Examiner, `2-boss`)
- [placeholder] The Examiner's head: a giant red grade circle with an "F", cracks, and red ink drips (Now: a cream disc with a red torus and box drips. The desk tower itself is the real Poly Haven desk.)
- [placeholder] Chalkboard arms for the Examiner (two framed chalkboards, about 3.5 m long) (Now: green and brown boxes.)
- [placeholder] Ren's phone (Anchor 2): a modern smartphone, low-poly, screen up (Now: two black/blue boxes with a label "3 UNREAD MESSAGES FROM MARA".)
- [placeholder] The Examiner's projectiles: a glowing red "?" and a wet red ink X on the floor (Now: a Label3D "?" and two flat red bars.)
- [placeholder] Huge glowing YES and NO signs (Now: boxes with Label3D text.)
- [placeholder] Answer sheets: a sheet of exam paper with a red grade on it (Now: a white quad.)
- [placeholder] A lecture hall: stepped tiers with bench rows around a round pit (Now: CSG rings and boxes.)
- [placeholder] Sound effects (.ogg) in `assets/audio/sfx/`: `echo_call.ogg` (a clear call that rings out), `echo_return.ogg` (its echo coming back), `examiner.ogg` (a deep scrape of desks), `question.ogg` (a low rising tone), `splat.ogg` (wet ink), `paper.ogg` (paper flapping), `collapse.ogg` (a pile of desks falling), `buzz.ogg` (a phone vibrating on a hard floor), `water.ogg` (water seeping in), `heal.ogg` (a chalk scratch, "correct").

## Phase 4a (Chapter 3: areas `3-1` to `3-3`, the Drowned House)
- [placeholder] Grandma's house: a small two-story house with a blue front door, warm yellow windows and a gable roof, with an interior (living room, stairs) (Now: CSG boxes in `area_3_1.tscn`.)
- [placeholder] Living room furniture: an old couch, a fireplace with a mantle, a bookshelf, a coffee table, an armchair, a mattress, a floor lamp, picture frames, kitchen chairs (Now: CSG boxes and box meshes.)
- [placeholder] A nest of blankets and pillows (comfort zone) (Now: a CSG cylinder, torus and squashed sphere.)
- [placeholder] Upstairs hallway pieces: wall sconces, a runner carpet; house doors for the bedrooms (Now: the Ch. 2 classroom door with a name plate, `classroom_door.tscn`.)
- [placeholder] Memory rooms: a teenager's bedroom (bed, desk, desk lamp, glass of milk), a kitchen (table, counter, fridge), a night porch (wooden boards, steps, railing, a suitcase) (Now: CSG boxes in `area_3_2.tscn`.)
- [placeholder] Memory figures: glowing see-through people. Mara at 16 and 21, Ren at 10, 14 and 19, the two parents, and Mara sitting huddled on the porch steps (Now: `scenes/props/memory_figure.tscn` draws the faceless student / child models in a glowing material; the crying Mara is a capsule placeholder. A sitting or hugging-knees pose would help.)
- [placeholder] Dream errors: a dry fishbowl with a goldfish, and a lit candle (Now: `dry_fishbowl.tscn`, `underwater_candle.tscn` from primitives.)
- [placeholder] The attic stairwell: narrow wooden stairs and an attic hatch (Now: CSG in `area_3_3.tscn`.)
- [placeholder] Loose handwritten notes (Mote is made of them) (Now: white quads.)
- [placeholder] Sound effects (.ogg) in `assets/audio/sfx/`: `lullaby.ogg` (a soft music-box lullaby, about 6 s, drifting through water), `lullaby_minor.ogg` (the same tune, sadder, in a minor key: for the Tide Keeper), `memory.ogg` (a warm shimmering swell as a memory begins), `memory_end.ogg` (it fading), `cold.ogg` (a cold, hollow underwater groan), `sob.ogg` (quiet crying, muffled), `soak.ogg` (paper soaking and softening).
- [upcoming] Ambience: an underwater room tone loop (muffled, low, with distant bubbles).

## Phase 4b (the Tide Keeper, `3-boss`)
- [placeholder] An attic with a gable roof, rafters, a round window and sheeted furniture (Now: CSG in `area_3_boss.tscn`.)
- [placeholder] Drains: an old clawfoot bathtub, a kitchen sink on a cabinet, a basement floor grate, a rain gutter downpipe (Now: `scenes/props/drain.tscn`, CSG.)
- [placeholder] An old armchair and a pile of quilts (Now: CSG.)
- [placeholder] Anchor 3: a small brass front door key (Now: `scenes/props/front_door_key.tscn` from a torus and boxes.)
- [placeholder] A sealed dream door: a door with a glowing gold seal/keyhole, and the starry void behind it with an upside-down tower (Now: `scenes/props/sealed_door.tscn`.)
- [placeholder] Upward rain (the Tide Keeper's goodbye): a soft raindrop texture would help the particles.
- [placeholder] Sound effects (.ogg) in `assets/audio/sfx/`: `drain.ogg` (water gurgling down a drain), `current.ogg` (a warm underwater swell), `whale.ogg` (a low, gentle whale call), `rain_up.ogg` (soft rain), `unlock.ogg` (an old key turning in a lock, a seal breaking).

## Phase 5a (Chapter 4: areas `4-1` The Collapsing Descent and `4-2` The Hall of Masks)
- [placeholder] An upside-down stone tower hanging in a starry void: a round broken top floor and a tapering underside (Now: CSG cylinders in `area_4_1.tscn`.)
- [placeholder] Drifting dream debris in the void: pillows, clocks, lanterns, school desks, doors (Now: `scenes/props/starfield.gd` draws glowing boxes and spheres; the stars are billboard quads.)
- [placeholder] The Throne's distant glow (Now: a glowing sphere.)
- [placeholder] Dead street lanterns that light and sputter out (Now: `scenes/props/fading_lantern.tscn`, primitives.)
- [placeholder] A flooded stone corridor with an alcove (Now: CSG in `area_4_1.tscn`.)
- [placeholder] Porcelain masks: white, smooth, eyeless-looking faces, slightly different expressions, on stone pedestals with carved names (Now: `scenes/props/porcelain_mask.tscn`, a squashed sphere with box eye slits; the shards are boxes.)
- [placeholder] A long marble hall with dark columns, open to the stars (Now: CSG in `area_4_2.tscn`.)
- [placeholder] Huge double doors carved with sleeping faces and a gold keyhole (Now: `scenes/props/sleeping_doors.tscn`, boxes and spheres.)
- [placeholder] Sound effects (.ogg) in `assets/audio/sfx/`: `rumble.ogg` (a tower groaning), `crumble.ogg` (stone breaking away and falling), `shatter.ogg` (porcelain breaking), `whisper.ogg` (a soft whisper from a mask). Until then the existing placeholder beeps play.
- [upcoming] Ambience: a void room tone (a low, wide hum with faint chimes).

## Phase 5b (the Somnarch, `4-boss`, and the endings, `4-end`)
- [placeholder] The Somnarch: a tall figure robed in layered blankets with a smooth white porcelain mask that comes off to show Ren's own exhausted face (dark circles). One model with a removable mask would be ideal. (Now: `scenes/bosses/somnarch.tscn`: the cloaked figure with a squashed-sphere mask; unmasked = the Ren model scaled to 2.4 m (no robe).)
- [done] The throne: stacked pillows, blankets and stars (`assets/throne/pillow_throne.glb`, Tripo, in `scenes/props/pillow_throne.tscn`; hidden CSG boxes in `area_4_boss.tscn` are its collision).
- [placeholder] Moon lanterns: big pale moon-shaped lanterns (Now: the Lamplighter's `boss_lantern.tscn`.)
- [placeholder] Dusk orbs: dark swirling balls with a violet glow (Now: `scenes/bosses/dusk_orb.tscn`, two spheres.)
- [placeholder] A lecture hall: tiered desks and chalkboards (Now: see-through boxes and boards with chalk text.)
- [placeholder] A whirlpool: swirling water streaks (Now: glowing capsules turning around the throne.)
- [placeholder] Ren's bedroom: a desk, a chair, a lamp, a digital alarm clock, a window over a city; and a scholarship interview building (Now: CSG in `ending.tscn`.)
- [placeholder] The post-credits paper fox: Ren's interview notes folded into a small, still fox (Now: `mote_fox.glb` scaled down.)
- [placeholder] Sound effects (.ogg) in `assets/audio/sfx/`: `dusk_orb.ogg` (a low whoosh of darkness), `real_voice.ogg` (a voice echoing back, warm), `fake_voice.ogg` (a flat, hollow answer), `heartbeat.ogg` (a single slow heartbeat, deep), `key_jingle.ogg` (keys jingling), `phone_ring.ogg` (an outgoing call ringing), `typing.ogg` (one soft tap on a phone keyboard).
- [upcoming] Music: the final fight (soft, sad, building) and a gentle sunrise theme for the True Ending.
- School chair, low-poly, 3D (the Examiner throws chairs as well as desks; now built from boxes in thrown_desk.gd)
- Porcelain crack texture (dark hairline cracks on transparent, tileable) for the Hall of Masks; the masks now reuse `assets/town/glass_cracks.png`.
