extends Control

const CALENDAR_BASE = preload("res://assets/final/calendar/calendar_base.png")
const SELECTED_TEXTURES = [
	preload("res://assets/final/calendar/Days_Selected/Hover01.png"),
	preload("res://assets/final/calendar/Days_Selected/Hover02.png"),
	preload("res://assets/final/calendar/Days_Selected/Hover03.png"),
	preload("res://assets/final/calendar/Days_Selected/Hover04.png"),
	preload("res://assets/final/calendar/Days_Selected/Hover05.png"),
	preload("res://assets/final/calendar/Days_Selected/Hover06.png")
]
const UNSELECTED_TEXTURES = [
	preload("res://assets/final/calendar/Days_Unselected01.png"),
	preload("res://assets/final/calendar/Days_Unselected02.png"),
	preload("res://assets/final/calendar/Days_Unselected03.png"),
	preload("res://assets/final/calendar/Days_Unselected04.png"),
	preload("res://assets/final/calendar/Days_Unselected05.png"),
	preload("res://assets/final/calendar/Days_Unselected06.png")
]
const CURRENT_TEXTURES = [
	preload("res://assets/final/calendar/Days_Currentday01.png"),
	preload("res://assets/final/calendar/Days_Currentday02.png"),
	preload("res://assets/final/calendar/Days_Currentday03.png"),
	preload("res://assets/final/calendar/Days_Currentday04.png"),
	preload("res://assets/final/calendar/Days_Currentday05.png"),
	preload("res://assets/final/calendar/Days_Currentday06.png")
]

const POPUP_SIZE := Vector2(400, 552)
const BASE_SCALE := POPUP_SIZE.x / 877.0
const TEXT_COLOR := Color("#25232c")

var popup_panel: Panel
var day_title: Label
var weekday_title: Label
var day_buttons: Dictionary = {}
var selected_day: int = -1
var current_day_number: int = 1
var popup_anchor: Control

func _ready():
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_popup()
	if GameCalendar.day_changed.is_connected(_on_day_changed) == false:
		GameCalendar.day_changed.connect(_on_day_changed)
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_update_current_day()

func toggle_for(anchor_button: Control):
	if visible:
		hide()
		return
	popup_anchor = anchor_button
	_update_current_day()
	_position_popup(anchor_button)
	show()
	move_to_front()

func _build_popup():
	popup_panel = Panel.new()
	popup_panel.custom_minimum_size = POPUP_SIZE
	popup_panel.size = POPUP_SIZE
	popup_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color.WHITE
	panel_style.corner_radius_top_left = 16
	panel_style.corner_radius_top_right = 16
	panel_style.corner_radius_bottom_left = 16
	panel_style.corner_radius_bottom_right = 16
	panel_style.shadow_color = Color(0, 0, 0, 0.42)
	panel_style.shadow_size = 14
	panel_style.shadow_offset = Vector2(0, 5)
	popup_panel.add_theme_stylebox_override("panel", panel_style)
	popup_panel.gui_input.connect(_on_popup_panel_input)
	add_child(popup_panel)

	var base = TextureRect.new()
	base.texture = CALENDAR_BASE
	base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base.stretch_mode = TextureRect.STRETCH_SCALE
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup_panel.add_child(base)

	day_title = _make_label("Day 1", 28, TEXT_COLOR)
	day_title.position = Vector2(56, 98) * BASE_SCALE
	day_title.size = Vector2(360, 48)
	popup_panel.add_child(day_title)
	weekday_title = _make_label("Monday", 11, Color("#686672"))
	weekday_title.position = Vector2(58, 180) * BASE_SCALE
	weekday_title.size = Vector2(250, 24)
	popup_panel.add_child(weekday_title)

	_build_day_buttons()

func _build_day_buttons():
	# Place the supplied 1-6 sprites over the matching weekday/date positions in the base artwork.
	var date_centers = [
		Vector2(284, 332), Vector2(381, 332), Vector2(478, 332),
		Vector2(576, 332), Vector2(673, 332), Vector2(284, 410)
	]
	for date in range(1, 7):
		var texture_button = TextureButton.new()
		texture_button.ignore_texture_size = true
		texture_button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		texture_button.custom_minimum_size = Vector2(28, 28)
		texture_button.size = Vector2(28, 28)
		var center = date_centers[date - 1] * BASE_SCALE
		texture_button.position = center - texture_button.size / 2.0
		texture_button.texture_normal = UNSELECTED_TEXTURES[date - 1]
		texture_button.texture_hover = SELECTED_TEXTURES[date - 1]
		texture_button.texture_pressed = SELECTED_TEXTURES[date - 1]
		texture_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_button.pressed.connect(_on_day_selected.bind(date))
		popup_panel.add_child(texture_button)
		day_buttons[date] = texture_button
	_update_day_sprites()

func _on_day_selected(date: int):
	selected_day = date
	_update_day_sprites()

func _on_day_changed(_day: int, _week: int, _day_in_week: int):
	_update_current_day()

func _update_current_day():
	current_day_number = GameCalendar.current_day
	_update_header()
	_update_day_sprites()

func _update_day_sprites():
	for day in range(1, 7):
		var button: TextureButton = day_buttons[day]
		if day == current_day_number:
			button.texture_normal = CURRENT_TEXTURES[day - 1]
		else:
			button.texture_normal = SELECTED_TEXTURES[day - 1] if day == selected_day else UNSELECTED_TEXTURES[day - 1]

func _update_header():
	var weekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]
	day_title.text = "Day %d" % GameCalendar.current_day
	weekday_title.text = weekdays[clampi(GameCalendar.day_in_week - 1, 0, weekdays.size() - 1)]

func _position_popup(anchor_button: Control):
	var anchor_rect = anchor_button.get_global_rect()
	var screen_size = get_viewport_rect().size
	var scale_factor = minf(1.0, minf((screen_size.x - 24.0) / POPUP_SIZE.x, (screen_size.y - 80.0) / POPUP_SIZE.y))
	scale_factor = maxf(scale_factor, 0.1)
	popup_panel.scale = Vector2.ONE * scale_factor
	var displayed_size = POPUP_SIZE * scale_factor
	var target_x = anchor_rect.end.x - displayed_size.x
	var target_y = anchor_rect.position.y - displayed_size.y - 10.0
	var max_x = maxf(8.0, screen_size.x - displayed_size.x - 8.0)
	var max_y = maxf(8.0, screen_size.y - displayed_size.y - 8.0)
	popup_panel.position = Vector2(clampf(target_x, 8.0, max_x), clampf(target_y, 8.0, max_y))

func _on_viewport_size_changed():
	if visible and is_instance_valid(popup_anchor):
		_reposition_after_resize()

func _reposition_after_resize():
	await get_tree().process_frame
	if visible and is_instance_valid(popup_anchor):
		_position_popup(popup_anchor)

func _on_popup_panel_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hide()

func _gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var popup_rect = popup_panel.get_global_rect()
		if not popup_rect.has_point(event.global_position):
			hide()
			accept_event()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		hide()
		accept_event()

func _make_label(text: String, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
