extends SceneTree
## Compares how bright the same screenshots are before and after a change (for example new
## textures). Prints each shot's average brightness and flags the ones that got more than
## 15% darker. Make the screenshots with tests/screenshots.gd into two folders first.
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tools/brightness.gd -- <before folder> <after folder>

const DARKER_LIMIT := 0.85


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		printerr("usage: -- <before folder> <after folder>")
		quit(2)
		return
	var flagged := 0
	var files := Array(DirAccess.get_files_at(args[0])).filter(func(f: String): return f.ends_with(".png"))
	files.sort()
	for file: String in files:
		var after_path: String = args[1].path_join(file)
		if not FileAccess.file_exists(after_path):
			print("%-36s missing in the after folder" % file)
			continue
		var before := brightness_of(args[0].path_join(file))
		var after := brightness_of(after_path)
		var ratio := after / maxf(before, 0.0001)
		var too_dark := ratio < DARKER_LIMIT
		flagged += int(too_dark)
		print("%-36s before %.3f  after %.3f  %3d%%%s" % [file, before, after, roundi(ratio * 100.0), "  TOO DARK" if too_dark else ""])
	print("brightness: %d shots, %d too dark" % [files.size(), flagged])
	quit(1 if flagged > 0 else 0)


## Average perceived brightness (0..1) of an image file.
static func brightness_of(path: String) -> float:
	var image := Image.load_from_file(path)
	image.convert(Image.FORMAT_RGB8)
	image.resize(64, 36, Image.INTERPOLATE_LANCZOS)
	var sum := 0.0
	for y in image.get_height():
		for x in image.get_width():
			var c := image.get_pixel(x, y)
			sum += 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
	return sum / (image.get_width() * image.get_height())
