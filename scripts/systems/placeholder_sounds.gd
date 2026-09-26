class_name PlaceholderSounds
## Generates simple synthesized beeps so every system has audible feedback before
## real sound files exist. AudioManager uses these only when the real file for a
## sound name is missing, so dropping in real files needs no code changes.
## (AudioManager keeps the generated sounds, so each is only built once.)

const MIX_RATE := 22050


## Returns a new generated sound, or null if there's no placeholder with that name.
static func create(sound_name: String) -> AudioStream:
	var stream: AudioStream
	match sound_name:
		"chime":      stream = _tones([880.0, 1318.5], 0.9)       # noticing a dream error
		"bend":       stream = _sweep(260.0, 820.0, 0.45)          # a Bend completes
		"fail":       stream = _tones([164.0, 174.0], 0.25)        # can't afford / not allowed
		"pulse":      stream = _noise_burst(0.28)                  # Pulse whoosh
		"pickup":     stream = _tones([659.3, 987.8, 1318.5], 0.8) # memory fragment
		"checkpoint": stream = _tones([523.3, 784.0], 0.7)
		"bubble":     stream = _sweep(500.0, 1300.0, 0.18)         # air bubble popped
		"tick":       stream = _tones([2200.0], 0.05)              # clock tick
		"yawn":       stream = _sweep(330.0, 150.0, 0.9)           # a Drowser yawns
		"blow_out":   stream = _noise_burst(0.7)                   # lanterns blown out
		"whoosh":     stream = _noise_burst(0.45)                  # a pendulum swings past
		"gear":       stream = _tones([98.0, 103.0], 0.35)         # gears clunk into reverse
		"unfold":     stream = _sweep(700.0, 1500.0, 0.35)         # Mote unfolds
		"snap":       stream = _tones([1400.0], 0.08)              # clock hands click to an hour
		"door":       stream = _sweep(120.0, 60.0, 1.2)            # something heavy opens
		"lens":       stream = _sweep(900.0, 1200.0, 0.12)         # the Dream Lens is raised
		"dawnbreak":  stream = _tones([523.3, 659.3, 784.0, 1046.5], 1.2) # Dawnbreak light burst
		"ember":      stream = _sweep(200.0, 420.0, 0.3)           # the Lamplighter throws a wisp
		"hurt":       stream = _tones([140.0, 147.0], 0.35)        # hit by a wisp or a swing
		"boss_hit":   stream = _sweep(600.0, 180.0, 0.4)           # the boss takes a hit
		"clink":      stream = _tones([1800.0, 2400.0], 0.15)      # a hit that does nothing
		"snuff":      stream = _noise_burst(0.5)                   # a big lantern goes out
		"swing":      stream = _noise_burst(1.0)                   # 1 s warning before a swing
		"crack":      stream = _sweep(1200.0, 300.0, 0.25)         # glass or stone cracking
		"shatter":    stream = _noise_burst(1.1)                   # a lantern shatters
		"alarm":      stream = _tones([1318.5, 1567.98], 0.5)      # the alarm clock rings
		"rumble":     stream = _tones([55.0, 58.0, 61.0], 2.0)     # the tower starts to crack
		"bell":       stream = _tones([880.0, 1108.7, 1320.0], 2.5) # a school bell rings
		"thud":       stream = _tones([70.0, 82.0], 0.4)           # Ren lands hard on the floor
		"hum":        stream = _tones([120.0, 240.0], 0.9)         # something humming inside a locker
		"locker":     stream = _sweep(500.0, 260.0, 0.3)           # a locker door swings open
		"locked":     stream = _tones([300.0, 310.0], 0.15)        # a locked door rattles
		"door_creak": stream = _sweep(260.0, 420.0, 0.6)           # a classroom door creaks open
		"slam":       stream = _noise_burst(0.4)                   # a door slams shut
		"flicker":    stream = _tones([60.0, 120.0], 0.5)          # the lights buzz and flicker
		"whisper":    stream = _noise_burst(0.8)                   # an Echo whispers
		"crumble":    stream = _noise_burst(0.7)                   # a grade step crumbles
		"rise":       stream = _sweep(300.0, 900.0, 0.5)           # a grade step shoots up
		_:
			return null
	return stream


# A few sine tones at once, fading out (a soft bell).
static func _tones(frequencies: Array, seconds: float) -> AudioStreamWAV:
	var count := int(seconds * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i) / MIX_RATE
		var fade := exp(-4.0 * t / seconds)
		var s := 0.0
		for f in frequencies:
			s += sin(TAU * f * t)
		samples[i] = s / frequencies.size() * fade * 0.5
	return _to_wav(samples)


# One tone sliding from one pitch to another.
static func _sweep(from_hz: float, to_hz: float, seconds: float) -> AudioStreamWAV:
	var count := int(seconds * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var phase := 0.0
	for i in count:
		var progress := float(i) / count
		phase += TAU * lerpf(from_hz, to_hz, progress) / MIX_RATE
		samples[i] = sin(phase) * (1.0 - progress) * 0.4
	return _to_wav(samples)


# Filtered noise that fades out (a whoosh).
static func _noise_burst(seconds: float) -> AudioStreamWAV:
	var count := int(seconds * MIX_RATE)
	var samples := PackedFloat32Array()
	samples.resize(count)
	var smoothed := 0.0
	for i in count:
		var progress := float(i) / count
		smoothed = lerpf(smoothed, randf_range(-1.0, 1.0), 0.15)
		samples[i] = smoothed * sin(PI * progress) * 0.9
	return _to_wav(samples)


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = bytes
	return wav
