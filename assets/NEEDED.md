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
- [upcoming] Low-poly town kit: houses, rooftops, benches, lampposts (.glb).
- [upcoming] Clock tower, or clock faces and gears as separate pieces (.glb).
- [upcoming] Lantern-head character (the Lamplighter), low-poly, 3D.
- [upcoming] Blanket-like ghost creature (Drowser), low-poly, 3D. (The test room uses a purple capsule.)
- [upcoming] Simple low-poly villager characters (baker, old woman, child). (The test room uses an orange capsule.)
- [upcoming] Dusk skybox (purple-orange sunset).
- [upcoming] Eerie town music and boss music (.ogg).
