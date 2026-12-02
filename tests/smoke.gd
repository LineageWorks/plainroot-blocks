extends SceneTree

const Game := preload("res://game.gd")

func _initialize() -> void:
	run.call_deferred()

func expect(condition: bool, message: String) -> bool:
	if not condition:
		push_error(message)
		quit(1)
	return condition

func check_rules(game: Game) -> bool:
	var model := game.simulation
	var bar := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(2, 0), Vector2(3, 0)])
	var pieces: Array[PackedVector2Array] = [bar, bar, bar, bar, bar, bar, bar]
	if not expect(model.reset(pieces, 42), "Set up a deterministic row clear"):
		return false
	while model.shift(-1):
		pass
	if not expect(model.active_cells()[0] == Vector2.ZERO and model.landing_distance() == 13,
			"The first bar stops at the wall and its landing is the last row"):
		return false
	model.drop()
	while model.shift(1):
		pass
	model.shift(-1)
	model.drop()
	if not expect(model.rotate(1) and model.turns() == 1,
			"Rotate the third bar, keeping texture order"):
		return false
	while model.shift(1):
		pass
	if not expect(model.active_cells() == PackedVector2Array([
			Vector2(8, 0), Vector2(8, 1), Vector2(8, 2), Vector2(8, 3)]),
			"The third bar fits vertically in the last column"):
		return false
	if not expect(model.rotate(-1) and model.active_cells()[3] == Vector2(8, 0),
			"A bar can rotate back at the right wall"):
		return false
	model.rotate(1)
	while model.shift(1):
		pass
	model.drop()
	if not expect(model.clearing_rows() == PackedInt32Array([13]) and model.cleared() == 0
			and model.piece() == -1 and not model.shift(-1) and not model.drop(),
			"A full row stays in place and blocks input during the pulse"):
		return false
	var score := model.score()
	game._physics_process(game.art.pulse_duration / 2.0)
	if not expect(model.cleared() == 0, "The pulse has time to animate before the row clears"):
		return false
	game._physics_process(game.art.pulse_duration / 2.0)
	if not expect(model.cleared() == 1 and model.score() == score + 100
			and model.clearing_rows().is_empty() and model.piece() >= 0,
			"The pulse clears the row, scores it, and spawns a new piece"):
		return false
	var bottom := model.tiles().slice(13 * 9)
	return expect(bottom.slice(0, 8).count(-1) == 8 and bottom[8] % 4 == 1,
		"Surviving tiles fall and retain their rotated textures")

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event)

func run() -> void:
	var game: Game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	if not expect(game.screen == Game.Screen.TITLE and game.menu_primary.has_focus(),
			"The title screen has a keyboard-focused Start button"):
		return
	var locale := TranslationServer.get_locale()
	var starts := {"en": "Start", "de": "Starten", "ru": "Начать", "ar": "ابدأ", "he": "התחלה"}
	var direction := locale in ["ar", "he"]
	if not expect(game.menu_primary.tr("Start") == starts[locale] and game.is_layout_rtl() == direction
			and not game.board_view.is_layout_rtl(), "Translate the menu and preserve board coordinates"):
		return
	for profile in [Vector2i(390, 844), Vector2i(768, 1024), Vector2i(1366, 768)]:
		root.size = profile
		await process_frame
		await process_frame
		if not expect(game.menu_card.size.x < profile.x and game.board_view.size.x > 200.0
				and game.board_view.size.y > 350.0 and game.layout.vertical == (profile.x < 580),
				"Menu and board fit at %s" % str(profile)):
			return
		if not game.layout.vertical:
			var group := game.board_view.get_rect().merge(game.hud.get_rect())
			if not expect(absf(group.get_center().x - game.layout.size.x / 2.0) <= 1.0,
					"The playfield and HUD are centered together on wide screens"):
				return
	press(KEY_ENTER)
	if not expect(game.screen == Game.Screen.PLAYING, "Enter starts the game"):
		return
	var original := game.simulation.active_cells()
	press(KEY_LEFT)
	if not expect(game.simulation.active_cells()[0].x == original[0].x - 1,
			"The left arrow moves left, including in RTL menus"):
		return
	press(KEY_ESCAPE)
	var before := game.simulation.active_cells()
	game._physics_process(2.0)
	if not expect(game.screen == Game.Screen.PAUSED and game.simulation.active_cells() == before,
			"Pause freezes gravity"):
		return
	press(KEY_ESCAPE)
	if not expect(game.screen == Game.Screen.PLAYING and game.simulation.active_cells() == before,
			"Escape resumes without altering the board"):
		return
	if not check_rules(game):
		return
	for _piece in 24:
		game.simulation.drop()
		if game.simulation.finished():
			break
	game._refresh()
	if not expect(game.screen == Game.Screen.FINISHED and game.menu_primary.text == "Play again",
			"A blocked spawn opens the restart menu"):
		return
	press(KEY_ENTER)
	if not expect(game.screen == Game.Screen.PLAYING and game.simulation.score() == 0
			and game.simulation.cleared() == 0 and game.simulation.tiles().count(-1) == 126,
			"Restart clears the board and score"):
		return
	for dark in [true, false]:
		game.art.set_dark(dark)
		if not expect(game.art.textures.size() == 36 and game.art.icon != null
				and game.art.pulse_frame(0.0) != game.art.pulse_frame(game.art.pulse_duration),
				"Both asset palettes load distinct pulse frames and a launcher icon"):
			return
	print("Plainroot Blocks smoke passed (%s)." % locale)
	quit()
