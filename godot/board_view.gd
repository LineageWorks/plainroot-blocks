extends Control

const Art := preload("res://art.gd")

var simulation: BlocksSimulation
var art: Art
var pulse_elapsed := 0.0
var preview := false

func _draw() -> void:
	if art == null or art.textures.is_empty():
		return
	if preview:
		_draw_next()
	else:
		_draw_board()

func _draw_board() -> void:
	var extent := Vector2(simulation.board_size())
	var cell := floorf(minf(size.x / extent.x, size.y / extent.y))
	if cell < 1.0:
		return
	var start := ((size - extent * cell) / 2.0).floor()
	var tile_size := Vector2.ONE * cell
	var locked := simulation.tiles()
	for y in int(extent.y):
		for x in int(extent.x):
			var rect := Rect2(start + Vector2(x, y) * cell, tile_size)
			draw_texture_rect(art.textures[art.board_cell], rect, false)
			if not locked.is_empty():
				var tile := locked[y * int(extent.x) + x]
				if tile >= 0:
					@warning_ignore("integer_division")
					art.draw_tile(self, tile / 16, (tile / 4) % 4, tile % 4, rect)
	var piece := simulation.piece()
	if piece >= 0:
		var cells := simulation.active_cells()
		var distance := simulation.landing_distance()
		for index in cells.size():
			var pos := start + cells[index] * cell
			if distance > 0:
				var landing := pos + Vector2(0, distance * cell)
				draw_texture_rect(art.textures[art.landing_tile], Rect2(landing, tile_size), false)
			art.draw_tile(self, piece, index, simulation.turns(), Rect2(pos, tile_size))
	for row in simulation.clearing_rows():
		var rect := Rect2(start + Vector2(0, row * cell), Vector2(extent.x * cell, cell))
		draw_texture_rect(art.pulse_frame(pulse_elapsed), rect, false)

func _draw_next() -> void:
	var piece := simulation.next_piece()
	if piece < 0:
		return
	var cells := art.definitions[piece]
	var extent := Vector2.ONE
	for point in cells:
		extent = extent.max(point + Vector2.ONE)
	var cell := floorf(minf(minf(size.x / extent.x, size.y / extent.y), 32.0))
	if cell < 1.0:
		return
	var start := ((size - extent * cell) / 2.0).floor()
	for index in cells.size():
		var rect := Rect2(start + cells[index] * cell, Vector2.ONE * cell)
		art.draw_tile(self, piece, index, 0, rect)
