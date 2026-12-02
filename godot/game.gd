extends Control

const Art := preload("res://art.gd")
const BoardView := preload("res://board_view.gd")
const GameTheme := preload("res://game_theme.gd")

enum Screen { TITLE, PLAYING, PAUSED, FINISHED }

var simulation := BlocksSimulation.new()
var art := Art.new()
var theme_source := PlainrootTheme.new()
var screen := Screen.TITLE
var gravity := 0.0
var pulse := 0.0
var portal_dark := true

var margin: MarginContainer
var content: VBoxContainer
var layout: BoxContainer
var hud: BoxContainer
var board_view: BoardView
var next_view: BoardView
var score_value: Label
var rows_value: Label
var pause_button: Button
var overlay: ColorRect
var menu_card: PanelContainer
var menu_title: Label
var menu_note: Label
var menu_primary: Button
var exit_button: Button

func _ready() -> void:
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
	pause_button = _button("Pause", false)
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

	overlay = ColorRect.new()
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	menu_card = PanelContainer.new()
	center.add_child(menu_card)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override(&"separation", 8)
	menu_card.add_child(menu)
	menu_title = _label("", 26)
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(menu_title)
	menu_note = _label("", 16)
	menu_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu.add_child(menu_note)
	var hints := VBoxContainer.new()
	hints.add_theme_constant_override(&"separation", 4)
	menu.add_child(hints)
	_key_hint(hints, "Move", "← / →")
	_key_hint(hints, "Soft drop", "↓")
	_key_hint(hints, "Rotate", "↑ / X")
	_key_hint(hints, "Rotate counterclockwise", "Z")
	_key_hint(hints, "Drop", "Space")
	menu_primary = _button("", true)
	menu_primary.pressed.connect(_activate_menu)
	menu.add_child(menu_primary)
	exit_button = _button("Exit", false)
	exit_button.pressed.connect(get_tree().quit)
	menu.add_child(exit_button)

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

func _key_hint(parent: VBoxContainer, action: String, key: String) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var description := _label(action, 14)
	description.size_flags_horizontal = SIZE_EXPAND_FILL
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(description)
	var shortcut := _label(key, 14)
	shortcut.layout_direction = LAYOUT_DIRECTION_LTR
	shortcut.text_direction = TEXT_DIRECTION_LTR
	row.add_child(shortcut)

func _button(message: String, filled: bool) -> Button:
	var button := Button.new()
	button.text = message
	button.custom_minimum_size.y = 44
	if filled:
		button.theme_type_variation = &"FilledButton"
	return button

func _resize_layout() -> void:
	var compact := size.x < 580.0
	layout.vertical = compact
	layout.move_child(hud, 0 if compact else 1)
	hud.vertical = not compact
	hud.custom_minimum_size.x = 0.0 if compact else 168.0
	menu_card.custom_minimum_size.x = minf(364.0, maxf(0.0, size.x - 32.0))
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
	RenderingServer.set_default_clear_color(tokens.surface)
	art.set_dark(tokens.dark)
	overlay.color = Color(0, 0, 0, 0.48)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, roundi(tokens.space_3))
	if DisplayServer.has_feature(DisplayServer.FEATURE_ICON):
		DisplayServer.window_set_icon(art.icon.get_image())
	board_view.queue_redraw()
	next_view.queue_redraw()

func _show(next: Screen) -> void:
	screen = next
	overlay.visible = screen != Screen.PLAYING
	pause_button.disabled = overlay.visible
	pause_button.visible = not overlay.visible
	match screen:
		Screen.TITLE:
			menu_title.text = "Connect the circuit"
			menu_note.text = "Fill a row to send a pulse and clear it."
			menu_primary.text = "Start"
		Screen.PAUSED:
			menu_title.text = "Paused"
			menu_note.text = ""
			menu_primary.text = "Resume"
		Screen.FINISHED:
			menu_title.text = "Board full"
			menu_note.text = tr("Final score: %s") % str(simulation.score())
			menu_primary.text = "Play again"
	menu_note.visible = not menu_note.text.is_empty()
	if overlay.visible:
		menu_primary.grab_focus()

func _activate_menu() -> void:
	if screen != Screen.PAUSED:
		simulation.reset(art.definitions, randi())
		gravity = 0.0
		pulse = 0.0
		board_view.pulse_elapsed = 0.0
		_refresh()
	_show(Screen.PLAYING)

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
	if event.keycode == KEY_ESCAPE and not event.echo:
		if screen == Screen.PLAYING:
			_pause()
		elif screen == Screen.PAUSED:
			_activate_menu()
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if screen != Screen.PLAYING:
		return
	var changed := false
	match event.keycode:
		KEY_LEFT: changed = simulation.shift(-1)
		KEY_RIGHT: changed = simulation.shift(1)
		KEY_DOWN:
			changed = simulation.step(true)
			gravity = 0.0
		KEY_UP, KEY_X: changed = not event.echo and simulation.rotate(1)
		KEY_Z: changed = not event.echo and simulation.rotate(-1)
		KEY_SPACE:
			if not event.echo and simulation.drop():
				gravity = 0.0
				changed = true
		_: return
	get_viewport().set_input_as_handled()
	if changed:
		_refresh()

func _refresh() -> void:
	score_value.text = str(simulation.score())
	rows_value.text = str(simulation.cleared())
	board_view.queue_redraw()
	next_view.queue_redraw()
	if simulation.finished():
		_show(Screen.FINISHED)
