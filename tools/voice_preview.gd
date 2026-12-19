extends SceneTree
## Writes every speaker's babble voice saying the same sample line to WAV files, so the
## voices can be compared by ear (and tuned in BabbleVoice.VOICES) without playing.
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tools/voice_preview.gd -- <folder>

const LINE := "Hello? Is anyone there... I think I'm dreaming, but it feels so real!"
## Same speed as the dialogue box (pauses after punctuation are left out here).
const CHARACTERS_PER_SECOND := 45.0


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else "voice_preview"
	DirAccess.make_dir_recursive_absolute(folder)
	# Keep Godot from importing the previews if the folder is inside the project.
	FileAccess.open(folder.path_join(".gdignore"), FileAccess.WRITE)
	for speaker in BabbleVoice.VOICES:
		var mix := PackedFloat32Array()
		mix.resize(int((LINE.length() / CHARACTERS_PER_SECOND + 1.0) * BabbleVoice.MIX_RATE))
		for s in BabbleVoice.plan(speaker, LINE):
			var wav := BabbleVoice.syllable(speaker, s["semitone"], s["vowel"])
			var start := int(s["at"] / CHARACTERS_PER_SECOND * BabbleVoice.MIX_RATE)
			var gain := db_to_linear(s["volume_db"])
			for i in mini(wav.data.size() / 2, mix.size() - start):
				mix[start + i] += wav.data.decode_s16(i * 2) / 32767.0 * gain
		var path := folder.path_join(speaker.to_lower().replace(" ", "_") + ".wav")
		PlaceholderSounds._to_wav(mix).save_to_wav(path)
		print("wrote ", path)
	quit()
