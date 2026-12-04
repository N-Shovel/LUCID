class_name BabbleVoice
## Gibberish "babble" voices: while a subtitle types out, each speaker makes short
## syllable sounds in their own pitch and tone, so you can tell who is talking by ear.
##
## Everything is synthesized here (no sound files). A line always sounds the same,
## because its syllables are picked with a random generator seeded by the line's text.
##
## plan(speaker, text) says which letters get a syllable and how each one sounds;
## syllable(speaker, semitone, vowel) builds (and caches) that syllable's sound.

const MIX_RATE := PlaceholderSounds.MIX_RATE
## How fast a syllable reaches full volume (seconds). Short = a crisp start, like a consonant.
const ATTACK := 0.012
## Delay between repeats for voices with `echo` (seconds).
const ECHO_DELAY := 0.09
## How many semitones the last syllable of a sentence moves: up for "?", down for ".".
const QUESTION_RISE := 4
const STATEMENT_FALL := -2
## "!" syllables are louder, "..." syllables quieter (dB).
const EXCLAIM_DB := 4.0
const TRAIL_OFF_DB := -6.0
## Brightness of the three "vowels" (how strong the upper harmonics are): oo, ah, ee.
## Switching between them from syllable to syllable is what makes it sound like words.
const VOWEL_BRIGHTNESS := [0.5, 1.0, 1.6]

## One voice per speaker (the names in data/dialogue/*.json). Fields:
##   pitch      base pitch in Hz
##   spread     random pitch change per syllable, +/- this many semitones
##   seconds    length of one syllable
##   every      one syllable per this many letters (bigger = slower, heavier speech)
##   harmonics  loudness of the 1st, 2nd, 3rd... harmonic: [1] = pure and soft,
##              odd ones only = hollow, many = buzzy
##   glide      pitch slide during a syllable, in semitones (whale song)
##   vibrato    pitch wobble in semitones (old, shaky voices)
##   noise      0..1 mix of breath/paper noise into the tone (1 = pure whisper)
##   noise_tone 0..1 how bright the noise is (small = soft hiss, big = crackle)
##   ring       a faint high ring in Hz on top (the Lamplighter's lantern glass), 0 = none
##   echo       true = each syllable repeats, fading (the Somnarch, the masks)
##   reverse    true = syllables swell in and cut off, like a sound played backwards
##   volume_db  loudness of the whole voice
const VOICES := {
	"MOTE": {"pitch": 620.0, "spread": 5, "seconds": 0.06, "every": 2, "harmonics": [1.0, 0.0, 0.3],
			"noise": 0.25, "noise_tone": 0.7},
	"REN": {"pitch": 250.0, "spread": 3, "seconds": 0.08, "every": 3, "harmonics": [1.0, 0.25],
			"noise": 0.12, "noise_tone": 0.2},
	"MARA": {"pitch": 215.0, "spread": 3, "seconds": 0.09, "every": 3, "harmonics": [1.0, 0.45, 0.15]},
	"LAMPLIGHTER": {"pitch": 105.0, "spread": 2, "seconds": 0.13, "every": 4, "harmonics": [1.0, 0.0, 0.5, 0.0, 0.25],
			"ring": 1800.0},
	"EXAMINER": {"pitch": 150.0, "spread": 7, "seconds": 0.05, "every": 2,
			"harmonics": [1.0, 0.0, 0.33, 0.0, 0.2, 0.0, 0.14], "volume_db": -3.0},
	"TIDE KEEPER": {"pitch": 70.0, "spread": 4, "seconds": 0.26, "every": 5, "harmonics": [1.0, 0.3],
			"glide": 5.0, "volume_db": 2.0},
	"SOMNARCH": {"pitch": 150.0, "spread": 3, "seconds": 0.11, "every": 3, "harmonics": [1.0, 0.25],
			"noise": 0.1, "noise_tone": 0.2, "echo": true},
	"ECHO": {"pitch": 200.0, "spread": 0, "seconds": 0.13, "every": 3, "harmonics": [1.0],
			"noise": 1.0, "noise_tone": 0.35, "reverse": true},
	"MASK": {"pitch": 330.0, "spread": 3, "seconds": 0.08, "every": 3, "harmonics": [1.0, 0.0, 0.6, 0.0, 0.4],
			"echo": true, "volume_db": -4.0},
	"GRANDMA": {"pitch": 300.0, "spread": 3, "seconds": 0.1, "every": 3, "harmonics": [1.0, 0.3],
			"vibrato": 0.6},
	"OLD WOMAN": {"pitch": 270.0, "spread": 4, "seconds": 0.12, "every": 3, "harmonics": [1.0, 0.0, 0.3],
			"vibrato": 1.0, "noise": 0.1, "noise_tone": 0.3},
	"PARENTS": {"pitch": 175.0, "spread": 2, "seconds": 0.08, "every": 3, "harmonics": [1.0, 0.5, 0.33, 0.25]},
	"CLASSMATE": {"pitch": 380.0, "spread": 4, "seconds": 0.06, "every": 2, "harmonics": [1.0, 0.0, 0.11]},
	"BAKER": {"pitch": 135.0, "spread": 3, "seconds": 0.1, "every": 3, "harmonics": [1.0, 0.6, 0.2]},
	"CHILD": {"pitch": 520.0, "spread": 5, "seconds": 0.05, "every": 2, "harmonics": [1.0, 0.15]},
}
## Anyone not in VOICES (a speaker added later) gets this one.
const DEFAULT_VOICE := {"pitch": 240.0, "spread": 3, "seconds": 0.08, "every": 3, "harmonics": [1.0, 0.3]}

## Syllables built so far ("speaker|semitone|vowel" -> AudioStreamWAV).
static var _cache: Dictionary = {}


## The voice settings for a speaker, with every field filled in.
static func voice_for(speaker: String) -> Dictionary:
	var voice := {"glide": 0.0, "vibrato": 0.0, "noise": 0.0, "noise_tone": 0.5, "ring": 0.0,
			"echo": false, "reverse": false, "volume_db": 0.0}
	voice.merge(VOICES.get(speaker, DEFAULT_VOICE), true)
	return voice


## Which letters of `text` get a syllable, and how each sounds. One Dictionary per
## syllable: at (letter index), semitone, vowel (0-2), volume_db, rise (the sentence-end
## pitch change already added to semitone). Same speaker + text = same plan, every time.
static func plan(speaker: String, text: String) -> Array[Dictionary]:
	var voice := voice_for(speaker)
	var every: int = voice["every"]
	var spread: int = voice["spread"]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(speaker + "|" + text)
	var syllables: Array[Dictionary] = []
	var letters_since := every  # so the first letter speaks
	for i in text.length():
		if not _is_letter(text[i]):
			if text[i] in ".!?,;:":
				letters_since = every  # a new phrase starts on its first letter
			continue
		letters_since += 1
		if letters_since < every:
			continue
		letters_since = 0
		var ending := _phrase_end(text, i, every)
		var rise := 0
		var volume: float = voice["volume_db"]
		match ending:
			"?": rise = QUESTION_RISE
			".": rise = STATEMENT_FALL
			"!": volume += EXCLAIM_DB
			"...": volume += TRAIL_OFF_DB
		syllables.append({
			"at": i,
			"semitone": rng.randi_range(-spread, spread) + rise,
			"vowel": rng.randi_range(0, VOWEL_BRIGHTNESS.size() - 1),
			"volume_db": volume,
			"rise": rise,
		})
	return syllables


## The sound of one syllable (built once, then cached).
static func syllable(speaker: String, semitone: int, vowel: int) -> AudioStreamWAV:
	var key := "%s|%d|%d" % [speaker, semitone, vowel]
	if not _cache.has(key):
		_cache[key] = _build(voice_for(speaker), semitone, vowel, hash(key))
	return _cache[key]


static func _build(voice: Dictionary, semitone: int, vowel: int, noise_seed: int) -> AudioStreamWAV:
	var count := int(voice["seconds"] * MIX_RATE)
	var echo_gap := int(ECHO_DELAY * MIX_RATE) if voice["echo"] else 0
	var samples := PackedFloat32Array()
	samples.resize(count + echo_gap * 3)  # room for the echo's tail
	var hz: float = voice["pitch"] * pow(2.0, semitone / 12.0)
	var harmonics: Array = voice["harmonics"]
	var brightness: float = VOWEL_BRIGHTNESS[vowel]
	# Vowels also decide which way a gliding voice slides: down, up, or a little up.
	var glide: float = voice["glide"] * [-1.0, 1.0, 0.5][vowel]
	var rng := RandomNumberGenerator.new()
	rng.seed = noise_seed
	var phase := 0.0
	var noise := 0.0
	for i in count:
		var progress := float(i) / count
		var t := float(i) / MIX_RATE
		var bend: float = glide * progress + voice["vibrato"] * sin(TAU * 6.0 * t)
		phase += TAU * hz * pow(2.0, bend / 12.0) / MIX_RATE
		# Add up the harmonics; brighter vowels lift the upper ones.
		var tone := 0.0
		var total := 0.0
		for h in harmonics.size():
			var amp: float = harmonics[h] * pow(brightness, h)
			tone += amp * sin(phase * (h + 1))
			total += amp
		tone /= maxf(total, 0.001)
		# Smoothed random noise: small noise_tone = soft breath, big = paper crackle.
		noise = lerpf(noise, rng.randf_range(-1.0, 1.0), voice["noise_tone"])
		var s := lerpf(tone, noise * 2.0, voice["noise"])
		if voice["ring"] > 0.0:
			s += 0.15 * sin(TAU * voice["ring"] * t) * exp(-8.0 * progress)
		var envelope: float
		if voice["reverse"]:
			envelope = pow(progress, 1.5) * minf((1.0 - progress) / 0.08, 1.0)  # swell, then cut
		else:
			envelope = minf(t / ATTACK, 1.0) * pow(1.0 - progress, 1.3)  # quick start, fade
		samples[i] = s * envelope * 0.5
	# Echo: every sample also comes back ECHO_DELAY later, quieter (and its echo too).
	if echo_gap > 0:
		for i in range(echo_gap, samples.size()):
			samples[i] += samples[i - echo_gap] * 0.45
	return PlaceholderSounds._to_wav(samples)


static func _is_letter(c: String) -> bool:
	return c.to_upper() != c.to_lower() or c.is_valid_int()


## What ends the phrase this syllable belongs to, if it is the phrase's last syllable:
## "?", "!", ".", "..." or "" (more syllables come first, or it ends on a comma / nothing).
static func _phrase_end(text: String, from: int, every: int) -> String:
	var letters := 0
	for j in range(from + 1, text.length()):
		var c := text[j]
		if _is_letter(c):
			letters += 1
			if letters >= every:
				return ""  # another syllable comes before the phrase ends
		elif c == ".":
			return "..." if text.substr(j, 3) == "..." else "."
		elif c in "?!":
			return c
		elif c in ",;:":
			return ""
	return ""
