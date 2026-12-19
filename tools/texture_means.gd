extends SceneTree
## Prints the average colour of every albedo texture (`*_diff.jpg`) in assets/textures.
## surface.gdshader needs it as `<slot>_mean` (see the shader's header comment).
## Run: Godot_v4.7.2-stable_win64_console.exe --headless --path . -s res://tools/texture_means.gd

const TEXTURES_DIR := "res://assets/textures"


func _init() -> void:
	for folder in DirAccess.get_directories_at(TEXTURES_DIR):
		for file in DirAccess.get_files_at(TEXTURES_DIR.path_join(folder)):
			if file.ends_with("_diff.jpg"):
				var path := TEXTURES_DIR.path_join(folder).path_join(file)
				var mean := mean_of(path)
				print("%s = Color(%.4f, %.4f, %.4f, 1)" % [path, mean.r, mean.g, mean.b])
	quit()


## Average colour of an image file, averaged in linear light and given back in sRGB
## (the space a Color typed into a material is in).
static func mean_of(path: String) -> Color:
	var image := Image.load_from_file(ProjectSettings.globalize_path(path))
	image.convert(Image.FORMAT_RGB8)
	image.resize(64, 64, Image.INTERPOLATE_LANCZOS)
	var sum := Color(0, 0, 0)
	for y in 64:
		for x in 64:
			var c := image.get_pixel(x, y).srgb_to_linear()
			sum += Color(c.r, c.g, c.b)
	return Color(sum.r / 4096.0, sum.g / 4096.0, sum.b / 4096.0).linear_to_srgb()
