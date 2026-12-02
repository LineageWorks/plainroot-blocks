extends RefCounted

const ROOT := "res://assets/"
const MANIFEST := ROOT + "assets.json"

var definitions: Array[PackedVector2Array] = []
var piece_tiles: Array[PackedStringArray] = []
var pulse_frames := PackedStringArray()
var pulse_ends := PackedFloat64Array()
var pulse_duration := 0.0
var board_cell: String
var landing_tile: String
var textures: Dictionary[String, Texture2D] = {}
var icon: Texture2D

func _init() -> void:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	board_cell = manifest.boardCell
	landing_tile = manifest.landingTile
	for piece: Dictionary in manifest.pieces.values():
		var cells := PackedVector2Array()
		for cell: Array in piece.cells:
			cells.append(Vector2(cell[0], cell[1]))
		definitions.append(cells)
		piece_tiles.append(PackedStringArray(piece.tiles))
	for frame: Dictionary in manifest.rowClear:
		pulse_frames.append(frame.frame)
		pulse_duration += float(frame.durationMs) / 1000.0
		pulse_ends.append(pulse_duration)

func set_dark(dark: bool) -> void:
	var folder := ROOT + ("dark/" if dark else "light/")
	var names := PackedStringArray([board_cell, landing_tile])
	names.append_array(pulse_frames)
	for tiles in piece_tiles:
		names.append_array(tiles)
	for name in names:
		textures[name] = load(folder + "png-64/" + name + ".png")
	icon = load(folder + "png-256/launcher.png")

func pulse_frame(elapsed: float) -> Texture2D:
	for index in pulse_ends.size():
		if elapsed < pulse_ends[index]:
			return textures[pulse_frames[index]]
	return textures[pulse_frames[-1]]

func draw_tile(canvas: CanvasItem, piece: int, index: int, turns: int, rect: Rect2) -> void:
	canvas.draw_set_transform(rect.get_center(), float(turns) * PI / 2.0)
	canvas.draw_texture_rect(textures[piece_tiles[piece][index]], Rect2(-rect.size / 2.0, rect.size), false)
	canvas.draw_set_transform(Vector2.ZERO)
