extends Theme

func apply(tokens: Dictionary) -> void:
	default_font_size = 16
	set_color(&"font_color", &"Label", tokens.on_surface)
	set_stylebox(&"panel", &"PanelContainer", surface(tokens.surface_container, 20, tokens.space_3))
	set_type_variation(&"FilledButton", &"Button")
	_button(&"Button", tokens.surface_container_high, tokens.on_surface, tokens)
	_button(&"FilledButton", tokens.primary, tokens.on_primary, tokens)

func _button(kind: StringName, fill: Color, label: Color, tokens: Dictionary) -> void:
	set_stylebox(&"normal", kind, surface(fill, 22, tokens.space_3))
	set_stylebox(&"hover", kind, surface(fill.lerp(label, 0.08), 22, tokens.space_3))
	set_stylebox(&"pressed", kind, surface(fill.lerp(label, 0.12), 22, tokens.space_3))
	set_stylebox(&"disabled", kind, surface(tokens.surface_container, 22, tokens.space_3))
	var focus := surface(Color.TRANSPARENT, 22, 0)
	focus.border_color = tokens.primary
	focus.set_border_width_all(2)
	focus.set_expand_margin_all(2)
	set_stylebox(&"focus", kind, focus)
	for state in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		set_color(state, kind, label)

func surface(fill: Color, radius: int, padding: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.content_margin_left = padding
	style.content_margin_top = padding
	style.content_margin_right = padding
	style.content_margin_bottom = padding
	return style
