extends Control

const Art := preload("res://art.gd")
const BoardView := preload("res://board_view.gd")
const GameTheme := preload("res://game_theme.gd")
const RoundMenu := preload("res://round_menu.gd")
const GAME_ID := "blocks"
const LANGUAGES := ["system", "en", "de", "it", "ru", "ar", "he"]

enum Screen { TITLE, PLAYING, PAUSED, OPTIONS, FINISHED, HIGH_SCORES }
enum Move { LEFT, RIGHT, SOFT_DROP, ROTATE, REVERSE, DROP }

const ARROW_KEYS := {
	KEY_LEFT: Move.LEFT, KEY_RIGHT: Move.RIGHT, KEY_DOWN: Move.SOFT_DROP, KEY_UP: Move.ROTATE,
}
const WASD_KEYS := {
	KEY_A: Move.LEFT, KEY_D: Move.RIGHT, KEY_S: Move.SOFT_DROP, KEY_W: Move.ROTATE,
}
const COMMON_KEYS := {KEY_X: Move.ROTATE, KEY_Z: Move.REVERSE, KEY_SPACE: Move.DROP}

var simulation := BlocksSimulation.new()
var art := Art.new()
var preferences := PlainrootGamePreferences.new()
var score_table := PlainrootScoreTable.new()
var theme_source := PlainrootTheme.new()
var screen := Screen.TITLE
var gravity := 0.0
var pulse := 0.0
var portal_dark := true
var options_origin := Screen.TITLE
var controls := "arrows"
var language := "system"
var system_locale := ""
var round_id := ""
var scores_from_round := false
var scores_notice := ""

var margin: MarginContainer
var content: VBoxContainer
var layout: BoxContainer
var hud: BoxContainer
var board_view: BoardView
var next_view: BoardView
var score_value: Label
var rows_value: Label
var pause_button: Button
var menu: RoundMenu
var menu_primary: Button
var movement_choice: OptionButton
var language_choice: OptionButton
var save_status: Label
var name_input: LineEdit
var save_score_button: Button
var score_feedback: Label

func _ready() -> void:
	system_locale = TranslationServer.get_locale()
	var stored := preferences.read(GAME_ID, {"controls": "arrows", "language": "system"})
	controls = "wasd" if stored.controls == "wasd" else "arrows"
	language = stored.language if stored.language in LANGUAGES else "system"
	_apply_language()
	layout_direction = LAYOUT_DIRECTION_LOCALE
	_build_game()
	theme_source.follow_system_theme()
	portal_dark = _portal_prefers_dark()
	_apply_theme()
	var poll := Timer.new()
	poll.wait_time = 0.25
	poll.timeout.connect(_check_theme)
	add_child(poll)
	poll.start()
	resized.connect(_resize_layout)
	get_window().focus_exited.connect(_pause)
	_resize_layout()
	_refresh()
	_show(Screen.TITLE)

func _build_game() -> void:
	margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	content = VBoxContainer.new()
	content.add_theme_constant_override(&"separation", 12)
	margin.add_child(content)

	var header := HBoxContainer.new()
	var title := _label("Plainroot Blocks", 24)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	pause_button = Button.new()
	pause_button.text = "Pause"
	pause_button.custom_minimum_size.y = 44
	pause_button.pressed.connect(_pause)
	header.add_child(pause_button)
	content.add_child(header)

	layout = BoxContainer.new()
	layout.add_theme_constant_override(&"separation", 12)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(layout)
	board_view = _board(false)
	board_view.size_flags_horizontal = SIZE_EXPAND_FILL
	board_view.size_flags_vertical = SIZE_EXPAND_FILL
	layout.add_child(board_view)

	hud = BoxContainer.new()
	hud.add_theme_constant_override(&"separation", 8)
	layout.add_child(hud)

	var stats := _card(hud)
	var score := HBoxContainer.new()
	stats.add_child(score)
	var score_caption := _label("Score", 16)
	score_caption.size_flags_horizontal = SIZE_EXPAND_FILL
	score.add_child(score_caption)
	score_value = _label("0", 18)
	score.add_child(score_value)
	var lines := HBoxContainer.new()
	stats.add_child(lines)
	var rows_caption := _label("Rows cleared", 16)
	rows_caption.size_flags_horizontal = SIZE_EXPAND_FILL
	lines.add_child(rows_caption)
	rows_value = _label("0", 18)
	lines.add_child(rows_value)

	var next := _card(hud)
	next.add_child(_label("Next", 16))
	next_view = _board(true)
	next_view.custom_minimum_size = Vector2(0, 42)
	next.add_child(next_view)
	layout.resized.connect(_fit_board)
	hud.minimum_size_changed.connect(_fit_board)

	menu = RoundMenu.new()
	add_child(menu)
	menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _card(parent: Control) -> VBoxContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(card)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 4)
	card.add_child(stack)
	return stack

func _board(is_preview: bool) -> BoardView:
	var view := BoardView.new()
	view.art = art
	view.simulation = simulation
	view.preview = is_preview
	view.layout_direction = LAYOUT_DIRECTION_LTR
	view.mouse_filter = MOUSE_FILTER_IGNORE
	view.resized.connect(view.queue_redraw)
	return view

func _label(message: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = message
	label.add_theme_font_size_override(&"font_size", font_size)
	return label

func _resize_layout() -> void:
	var compact := size.x < 580.0
	layout.vertical = compact
	layout.move_child(hud, 0 if compact else 1)
	hud.vertical = not compact
	hud.custom_minimum_size.x = 0.0 if compact else 168.0
	_fit_board()

func _fit_board() -> void:
	if layout.vertical:
		board_view.custom_minimum_size.x = 0.0
		board_view.size_flags_horizontal = SIZE_EXPAND_FILL
		return
	# Center the playfield and HUD as a group on wide screens.
	var extent := Vector2(simulation.board_size())
	var insets := 2 * margin.get_theme_constant(&"margin_left") + layout.get_theme_constant(&"separation")
	var available := margin.size.x - insets - hud.get_combined_minimum_size().x
	var cell := maxf(0.0, floorf(minf(available / extent.x, layout.size.y / extent.y)))
	board_view.custom_minimum_size.x = cell * extent.x
	board_view.size_flags_horizontal = SIZE_FILL

func _portal_prefers_dark() -> bool:
	return not DisplayServer.is_dark_mode_supported() or DisplayServer.is_dark_mode()

func _check_theme() -> void:
	var dark := _portal_prefers_dark()
	if theme_source.dispatch_system_theme() or dark != portal_dark:
		portal_dark = dark
		_apply_theme()

func _apply_theme() -> void:
	var tokens := theme_source.get_system_tokens(portal_dark)
	var styles := GameTheme.new()
	styles.apply(tokens)
	theme = styles
	menu.theme = styles
	RenderingServer.set_default_clear_color(tokens.surface)
	art.set_dark(tokens.dark)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, roundi(tokens.space_3))
	if DisplayServer.has_feature(DisplayServer.FEATURE_ICON):
		DisplayServer.window_set_icon(art.icon.get_image())
	board_view.queue_redraw()
	next_view.queue_redraw()

func _show(next: Screen) -> void:
	screen = next
	menu.visible = screen != Screen.PLAYING
	pause_button.disabled = menu.visible
	pause_button.visible = not menu.visible
	menu.clear()
	menu_primary = null
	match screen:
		Screen.TITLE:
			menu.heading("Connect the circuit")
			menu.message("Fill a row to send a pulse and clear it.").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			menu.key_hint(controls)
			menu_primary = menu.action("Start", _start, true)
			menu.action("Options", _open_options)
			menu.action("High scores", func() -> void: _open_scores(false))
			menu.action("Exit", get_tree().quit)
		Screen.PAUSED:
			menu.heading("Paused")
			menu.key_hint(controls)
			menu_primary = menu.action("Resume", _resume, true)
			menu.action("Options", _open_options)
			menu.action("Exit", get_tree().quit)
		Screen.OPTIONS:
			_show_options()
		Screen.FINISHED:
			_show_score_prompt()
		Screen.HIGH_SCORES:
			_show_high_scores()
	if menu_primary != null:
		menu_primary.grab_focus()

func _start() -> void:
	simulation.reset(art.definitions, randi())
	round_id = Crypto.new().generate_random_bytes(16).hex_encode()
	gravity = 0.0
	pulse = 0.0
	board_view.pulse_elapsed = 0.0
	_show(Screen.PLAYING)
	_refresh()

func _resume() -> void:
	_show(Screen.PLAYING)

func _open_options() -> void:
	options_origin = screen
	_show(Screen.OPTIONS)

func _show_options() -> void:
	menu.heading("Options")
	movement_choice = menu.choice("Movement keys", ["Arrow keys", "WASD"], int(controls == "wasd"))
	movement_choice.item_selected.connect(_change_controls)
	language_choice = menu.choice("Language",
		["System default", "English", "Deutsch", "Italiano", "Русский", "العربية", "עברית"],
		LANGUAGES.find(language))
	language_choice.item_selected.connect(_change_language)
	save_status = menu.message("Unable to save options.")
	save_status.hide()
	menu.action("Back", func() -> void: _show(options_origin))
	movement_choice.grab_focus()

func _change_controls(index: int) -> void:
	var next := "wasd" if index == 1 else "arrows"
	if preferences.write(GAME_ID, {"controls": next, "language": language}):
		controls = next
		save_status.hide()
	else:
		movement_choice.select(int(controls == "wasd"))
		save_status.show()

func _change_language(index: int) -> void:
	var next: String = LANGUAGES[index]
	if preferences.write(GAME_ID, {"controls": controls, "language": next}):
		language = next
		_apply_language()
		_refresh()
		_show(Screen.OPTIONS)
		language_choice.grab_focus()
	else:
		language_choice.select(LANGUAGES.find(language))
		save_status.show()

func _apply_language() -> void:
	TranslationServer.set_locale(system_locale if language == "system" else language)

func _show_score_prompt() -> void:
	menu.heading("Board full")
	var final_score := menu.message(tr("Final score: %s") % _number(simulation.score()))
	final_score.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	name_input = menu.player_name()
	score_feedback = menu.message("")
	score_feedback.hide()
	save_score_button = menu.action("Save score", _save_score, true)
	save_score_button.disabled = true
	name_input.text_changed.connect(func(value: String) -> void:
		save_score_button.disabled = value.strip_edges().is_empty()
		score_feedback.hide()
	)
	name_input.text_submitted.connect(func(_text: String) -> void: _save_score())
	_round_actions()
	name_input.grab_focus()

func _save_score() -> void:
	if screen != Screen.FINISHED or name_input.text.strip_edges().is_empty():
		return
	match score_table.submit(GAME_ID, name_input.text, simulation.score(), round_id):
		PlainrootScoreTable.SAVED:
			_open_scores(true)
		PlainrootScoreTable.BELOW_CUTOFF:
			_open_scores(true, "This score did not make the top 10.")
		PlainrootScoreTable.INVALID_NAME:
			_score_error("Enter a valid player name.")
			name_input.grab_focus()
		_:
			_score_error("Unable to save the score.")

func _score_error(message: String) -> void:
	score_feedback.text = message
	score_feedback.show()

func _open_scores(from_round: bool, notice: String = "") -> void:
	scores_from_round = from_round
	scores_notice = notice
	_show(Screen.HIGH_SCORES)

func _show_high_scores() -> void:
	menu.heading("High scores")
	if not scores_notice.is_empty():
		menu.message(scores_notice)
	var entries: Variant = score_table.read(GAME_ID)
	if entries == null:
		menu.message("Unable to load scores.")
	elif entries.is_empty():
		menu.message("No scores yet.")
	else:
		menu.show_scores(entries)
	if scores_from_round:
		_round_actions(true)
	else:
		menu_primary = menu.action("Back", func() -> void: _show(Screen.TITLE), true)

func _round_actions(primary: bool = false) -> void:
	var replay := menu.action("Play again", _start, primary)
	menu.action("Main menu", func() -> void: _show(Screen.TITLE))
	if primary:
		menu_primary = replay

func _pause() -> void:
	if screen == Screen.PLAYING:
		_show(Screen.PAUSED)

func _physics_process(delta: float) -> void:
	if screen != Screen.PLAYING:
		return
	if not simulation.clearing_rows().is_empty():
		pulse += delta
		board_view.pulse_elapsed = pulse
		if pulse >= art.pulse_duration:
			simulation.finish_clear()
			pulse = 0.0
			gravity = 0.0
			board_view.pulse_elapsed = 0.0
			_refresh()
		else:
			board_view.queue_redraw()
		return
	gravity += delta
	var interval := maxf(0.12, 0.72 * pow(0.9, float(simulation.cleared()) / 4.0))
	if gravity >= interval:
		gravity -= interval
		simulation.step(false)
		_refresh()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if key == KEY_ESCAPE and not event.echo:
		match screen:
			Screen.PLAYING: _pause()
			Screen.PAUSED: _resume()
			Screen.OPTIONS: _show(options_origin)
			Screen.HIGH_SCORES: _show(Screen.TITLE)
			_: return
		get_viewport().set_input_as_handled()
		return
	if screen != Screen.PLAYING:
		return
	var scheme := WASD_KEYS if controls == "wasd" else ARROW_KEYS
	var action: int = scheme.get(key, COMMON_KEYS.get(key, -1))
	var changed := false
	match action:
		Move.LEFT: changed = simulation.shift(-1)
		Move.RIGHT: changed = simulation.shift(1)
		Move.SOFT_DROP:
			changed = simulation.step(true)
			gravity = 0.0
		Move.ROTATE: changed = not event.echo and simulation.rotate(1)
		Move.REVERSE: changed = not event.echo and simulation.rotate(-1)
		Move.DROP:
			if not event.echo and simulation.drop():
				gravity = 0.0
				changed = true
		_: return
	get_viewport().set_input_as_handled()
	if changed:
		_refresh()

func _number(value: int) -> String:
	return TextServerManager.get_primary_interface().format_number(str(value), TranslationServer.get_locale())

func _refresh() -> void:
	score_value.text = _number(simulation.score())
	rows_value.text = _number(simulation.cleared())
	board_view.queue_redraw()
	next_view.queue_redraw()
	if screen == Screen.PLAYING and simulation.finished():
		_show(Screen.FINISHED)
