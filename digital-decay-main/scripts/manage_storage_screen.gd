extends Control

signal repair_storage_requested(drive: StorageItemCard)
signal begin_scan_requested

const ACCENT = Color("#5b5cf6")
const ACCENT_LIGHT = Color("#ceccff")
const PAGE_BG = Color("#e8e4f4")
const CARD_BG = Color("#f3f0fb")
const TEXT_COLOR = Color("#191824")
const MUTED_TEXT = Color("#686576")
const TRACK_COLOR = Color("#c8c2d6")

var drive_cards: Array[StorageItemCard] = []
var drive_buttons: Array[Button] = []
var drive_button_cards: Array[StorageItemCard] = []
var score_segments: Dictionary = {}
var selected_drive: StorageItemCard
var stats_page: Control
var scan_page: Control
var drive_list: VBoxContainer
var drive_title_label: Label
var capacity_label: Label
var capacity_bar: ProgressBar
var health_value_label: Label
var wear_value_label: Label
var degradation_value_label: Label
var scan_total_label: Label
var scan_never_label: Label
var scan_stale_label: Label
var scan_selected_label: Label
var scan_estimate_label: Label
var stats_tab: Button
var scan_tab: Button

func _ready():
	visible = false
	_build_interface()

func open_manage_storage(drives: Array[StorageItemCard]):
	drive_cards = drives
	_build_drive_selector()
	_refresh_scan_data()
	_show_stats_page()
	if not drive_cards.is_empty():
		_select_drive(drive_cards[0])
	show()
	move_to_front()

func _build_interface():
	var backdrop = ColorRect.new()
	backdrop.color = PAGE_BG
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_fill(backdrop)
	add_child(backdrop)

	var main_layout = VBoxContainer.new()
	main_layout.add_theme_constant_override("separation", 0)
	_fill(main_layout)
	add_child(main_layout)

	main_layout.add_child(_build_header())
	var page_host = Control.new()
	page_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_layout.add_child(page_host)

	stats_page = _build_stats_page()
	_fill(stats_page)
	page_host.add_child(stats_page)

	scan_page = _build_scan_page()
	scan_page.visible = false
	_fill(scan_page)
	page_host.add_child(scan_page)

func _build_header() -> PanelContainer:
	var header = PanelContainer.new()
	header.custom_minimum_size.y = 56
	header.add_theme_stylebox_override("panel", _panel_style(Color("#f4f0ff"), 0, Color("#d4cfe4"), 1))

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	header.add_child(row)

	var title = _label("Manage Storage", 18, TEXT_COLOR)
	title.custom_minimum_size.x = 230
	row.add_child(title)
	row.add_child(_spacer())

	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 0)
	stats_tab = _tab_button("Storage Stats")
	scan_tab = _tab_button("Full Storage Scan")
	stats_tab.pressed.connect(_show_stats_page)
	scan_tab.pressed.connect(_show_scan_page)
	tabs.add_child(stats_tab)
	tabs.add_child(scan_tab)
	row.add_child(tabs)
	row.add_child(_spacer())

	row.add_child(_label("●", 16, Color("#d7d2e3")))
	row.add_child(_label("●", 16, Color("#d7d2e3")))
	var close_button = Button.new()
	close_button.text = "●"
	close_button.flat = true
	close_button.add_theme_color_override("font_color", Color("#ff0078"))
	close_button.add_theme_color_override("font_hover_color", Color("#ff4d9d"))
	close_button.tooltip_text = "Close Manage Storage"
	close_button.pressed.connect(hide)
	row.add_child(close_button)
	return header

func _build_stats_page() -> Control:
	var margin = MarginContainer.new()
	_set_margins(margin, 12, 12, 12, 12)
	var content = HBoxContainer.new()
	content.add_theme_constant_override("separation", 0)
	margin.add_child(content)

	var sidebar = PanelContainer.new()
	sidebar.custom_minimum_size.x = 265
	sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_theme_stylebox_override("panel", _panel_style(Color("#e2def0"), 0))
	content.add_child(sidebar)
	var sidebar_layout = VBoxContainer.new()
	sidebar_layout.add_theme_constant_override("separation", 8)
	sidebar.add_child(sidebar_layout)
	sidebar_layout.add_child(_label("Storage", 13, MUTED_TEXT))
	drive_list = VBoxContainer.new()
	drive_list.add_theme_constant_override("separation", 5)
	sidebar_layout.add_child(drive_list)

	var right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 14)
	content.add_child(right)
	_set_margins(right, 22, 24, 22, 18)

	var title_row = HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 14)
	right.add_child(title_row)
	var drive_glyph = PanelContainer.new()
	drive_glyph.custom_minimum_size = Vector2(62, 62)
	drive_glyph.add_theme_stylebox_override("panel", _panel_style(ACCENT_LIGHT, 12))
	var glyph_label = _label("▣", 32, ACCENT)
	glyph_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drive_glyph.add_child(glyph_label)
	title_row.add_child(drive_glyph)
	drive_title_label = _label("Drive", 23, TEXT_COLOR)
	drive_title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(drive_title_label)
	title_row.add_child(_spacer())
	capacity_label = _label("", 13, MUTED_TEXT)
	capacity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	capacity_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(capacity_label)

	capacity_bar = ProgressBar.new()
	capacity_bar.custom_minimum_size.y = 22
	capacity_bar.show_percentage = false
	capacity_bar.add_theme_stylebox_override("background", _panel_style(TRACK_COLOR, 8))
	capacity_bar.add_theme_stylebox_override("fill", _panel_style(ACCENT, 8))
	right.add_child(capacity_bar)

	var legend = HBoxContainer.new()
	legend.add_theme_constant_override("separation", 12)
	legend.add_child(_label("●", 12, ACCENT))
	legend.add_child(_label("Used", 12, MUTED_TEXT))
	legend.add_child(_label("●", 12, TRACK_COLOR))
	legend.add_child(_label("Free", 12, MUTED_TEXT))
	right.add_child(legend)

	var metric_row = HBoxContainer.new()
	metric_row.add_theme_constant_override("separation", 12)
	right.add_child(metric_row)
	var health_card = _metric_card("Storage Health", "—")
	health_value_label = health_card.value
	metric_row.add_child(health_card.panel)
	var wear_card = _metric_card("Wear Level", "—")
	wear_value_label = wear_card.value
	metric_row.add_child(wear_card.panel)
	var degradation_card = _metric_card("Daily Degradation Rate", "0.5%")
	degradation_value_label = degradation_card.value
	metric_row.add_child(degradation_card.panel)

	var score_panel = PanelContainer.new()
	score_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	score_panel.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 14))
	right.add_child(score_panel)
	var score_rows = VBoxContainer.new()
	score_rows.add_theme_constant_override("separation", 2)
	score_panel.add_child(score_rows)
	_add_score_row(score_rows, "Capacity", "capacity")
	_add_score_row(score_rows, "Security", "security")
	_add_score_row(score_rows, "Accessibility", "accessibility")
	_add_score_row(score_rows, "Performance", "performance")

	var footer = HBoxContainer.new()
	footer.add_child(_spacer())
	var repair_button = _action_button("Repair Storage")
	repair_button.pressed.connect(func():
		if selected_drive != null:
			repair_storage_requested.emit(selected_drive)
	)
	footer.add_child(repair_button)
	right.add_child(footer)
	return margin

func _build_scan_page() -> Control:
	var margin = MarginContainer.new()
	_set_margins(margin, 28, 30, 28, 26)
	var content = HBoxContainer.new()
	content.add_theme_constant_override("separation", 28)
	margin.add_child(content)

	var left = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.5
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 12)
	content.add_child(left)
	left.add_child(_label("Scan", 13, MUTED_TEXT))

	var summary_panel = PanelContainer.new()
	summary_panel.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 12))
	left.add_child(summary_panel)
	var summary_rows = VBoxContainer.new()
	summary_rows.add_theme_constant_override("separation", 0)
	summary_panel.add_child(summary_rows)
	_add_scan_count_row(summary_rows, "All files", "all")
	_add_scan_count_row(summary_rows, "Never verified", "never")
	_add_scan_count_row(summary_rows, "Not verified in 2+ days", "stale")

	left.add_child(_label("This scan checks for", 13, MUTED_TEXT))
	var checks_panel = PanelContainer.new()
	checks_panel.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 12))
	left.add_child(checks_panel)
	var checks = VBoxContainer.new()
	checks.add_theme_constant_override("separation", 0)
	checks_panel.add_child(checks)
	_add_scan_check_row(checks, "◇", "File Integrity", "Health of each file")
	_add_scan_check_row(checks, "▧", "Format Compatibility", "Whether each file is still supported")
	_add_scan_check_row(checks, "△", "Risk Status", "Current condition of each file")
	_add_scan_check_row(checks, "⌕", "Malicious File", "Files that could harm other data")
	left.add_child(_spacer())

	var right = VBoxContainer.new()
	right.custom_minimum_size.x = 330
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 14)
	content.add_child(right)

	var gauge = PanelContainer.new()
	gauge.custom_minimum_size = Vector2(250, 250)
	gauge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gauge.add_theme_stylebox_override("panel", _panel_style(PAGE_BG, 128, TRACK_COLOR, 16))
	right.add_child(gauge)
	var gauge_content = VBoxContainer.new()
	gauge_content.alignment = BoxContainer.ALIGNMENT_CENTER
	gauge_content.add_theme_constant_override("separation", 0)
	gauge.add_child(gauge_content)
	var marker = _label("●", 20, ACCENT)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gauge_content.add_child(marker)
	scan_selected_label = _label("0", 56, TEXT_COLOR)
	scan_selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gauge_content.add_child(scan_selected_label)
	var selected_caption = _label("Files selected", 16, MUTED_TEXT)
	selected_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gauge_content.add_child(selected_caption)

	var begin_button = _action_button("Begin Scan")
	begin_button.custom_minimum_size.x = 170
	begin_button.pressed.connect(func(): begin_scan_requested.emit())
	right.add_child(begin_button)
	scan_estimate_label = _label("Estimated time: 0 sec", 13, MUTED_TEXT)
	scan_estimate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(scan_estimate_label)
	return margin

func _build_drive_selector():
	for child in drive_list.get_children():
		child.queue_free()
	drive_buttons.clear()
	drive_button_cards.clear()
	for drive in drive_cards:
		if drive == null:
			continue
		var button = Button.new()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text = "%s    %s    %s" % [_drive_glyph(drive.drive_name), drive.drive_name, _format_size(drive.max_capacity_gb)]
		button.custom_minimum_size.y = 38
		button.pressed.connect(_select_drive.bind(drive))
		drive_list.add_child(button)
		drive_buttons.append(button)
		drive_button_cards.append(drive)
	_update_drive_button_styles()

func _select_drive(drive: StorageItemCard):
	selected_drive = drive
	_update_drive_button_styles()
	_update_drive_stats()

func _update_drive_button_styles():
	for i in range(drive_buttons.size()):
		var button = drive_buttons[i]
		var selected = drive_button_cards[i] == selected_drive
		button.add_theme_stylebox_override("normal", _panel_style(Color("#d4d0e2") if selected else Color("#e2def0"), 8))
		button.add_theme_stylebox_override("hover", _panel_style(Color("#d4d0e2"), 8))
		button.add_theme_stylebox_override("pressed", _panel_style(Color("#c8c4dc"), 8))
		button.add_theme_color_override("font_color", TEXT_COLOR)
		button.add_theme_color_override("font_hover_color", TEXT_COLOR)

func _update_drive_stats():
	if selected_drive == null:
		return

	var files = selected_drive.stored_files
	var max_gb = selected_drive.max_capacity_gb
	var used_gb = selected_drive.used_capacity_gb
	var capacity_ratio = clampf(used_gb / max_gb * 100.0, 0.0, 100.0) if max_gb > 0.0 else 0.0
	var integrity_total = 0.0
	var not_corrupted_count = 0
	var verified_count = 0
	for file in files:
		integrity_total += file.integrity
		if not file.is_corrupted:
			not_corrupted_count += 1
		if file.is_verified:
			verified_count += 1
	var average_integrity = integrity_total / files.size() if not files.is_empty() else 100.0
	var security = float(not_corrupted_count) / files.size() * 100.0 if not files.is_empty() else 100.0
	var accessibility = float(verified_count) / files.size() * 100.0 if not files.is_empty() else 100.0
	var wear = 100.0 - average_integrity

	drive_title_label.text = selected_drive.drive_name
	capacity_label.text = "%s of %s used" % [_format_size(used_gb), _format_size(max_gb)]
	capacity_bar.value = capacity_ratio
	health_value_label.text = "%.0f%%" % average_integrity
	wear_value_label.text = "%.0f%%" % wear
	degradation_value_label.text = "0.5% / day"
	_set_segments("capacity", capacity_ratio)
	_set_segments("security", security)
	_set_segments("accessibility", accessibility)
	_set_segments("performance", average_integrity)

func _refresh_scan_data():
	var all_files: Array[FileItem] = FileManager.registered_files
	var never_verified = 0
	var stale_verified = 0
	for file in all_files:
		if not file.is_verified:
			never_verified += 1
		elif GameCalendar.current_day - file.last_verified_day >= 2:
			stale_verified += 1
	if scan_total_label:
		scan_total_label.text = "%d files" % all_files.size()
		scan_never_label.text = "%d files" % never_verified
		scan_stale_label.text = "%d files" % stale_verified
		scan_selected_label.text = str(all_files.size())
		scan_estimate_label.text = "Estimated time: %d sec" % (all_files.size() * 3)

func _add_scan_count_row(parent: VBoxContainer, title: String, kind: String):
	var row = HBoxContainer.new()
	row.custom_minimum_size.y = 48
	row.add_theme_constant_override("separation", 10)
	_set_margins(row, 16, 8, 16, 8)
	var title_label = _label(title, 13, TEXT_COLOR)
	row.add_child(title_label)
	row.add_child(_spacer())
	var value = _label("0 files", 12, MUTED_TEXT)
	row.add_child(value)
	row.add_child(_label("✓", 17, ACCENT))
	parent.add_child(row)
	match kind:
		"all": scan_total_label = value
		"never": scan_never_label = value
		"stale": scan_stale_label = value
	if kind != "stale":
		var separator = HSeparator.new()
		parent.add_child(separator)

func _add_scan_check_row(parent: VBoxContainer, glyph: String, title: String, description: String):
	var row = HBoxContainer.new()
	row.custom_minimum_size.y = 52
	row.add_theme_constant_override("separation", 12)
	_set_margins(row, 14, 6, 14, 6)
	var icon = PanelContainer.new()
	icon.custom_minimum_size = Vector2(32, 32)
	icon.add_theme_stylebox_override("panel", _panel_style(ACCENT_LIGHT, 8))
	var icon_label = _label(glyph, 16, ACCENT)
	icon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_child(icon_label)
	row.add_child(icon)
	var text_column = VBoxContainer.new()
	text_column.add_theme_constant_override("separation", 1)
	text_column.add_child(_label(title, 13, TEXT_COLOR))
	text_column.add_child(_label(description, 11, MUTED_TEXT))
	row.add_child(text_column)
	parent.add_child(row)
	if parent.get_child_count() % 2 == 0:
		parent.add_child(HSeparator.new())

func _add_score_row(parent: VBoxContainer, title: String, key: String):
	var row = HBoxContainer.new()
	row.custom_minimum_size.y = 38
	row.add_theme_constant_override("separation", 12)
	var title_label = _label(title, 13, TEXT_COLOR)
	title_label.custom_minimum_size.x = 130
	row.add_child(title_label)
	var segments = HBoxContainer.new()
	segments.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	segments.add_theme_constant_override("separation", 8)
	row.add_child(segments)
	var segment_list: Array[PanelContainer] = []
	for i in range(5):
		var segment = PanelContainer.new()
		segment.custom_minimum_size = Vector2(48, 14)
		segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		segment.add_theme_stylebox_override("panel", _panel_style(TRACK_COLOR, 8))
		segments.add_child(segment)
		segment_list.append(segment)
	parent.add_child(row)
	score_segments[key] = segment_list
	if key != "performance":
		parent.add_child(HSeparator.new())

func _set_segments(key: String, value: float):
	if not score_segments.has(key):
		return
	var filled = int(ceil(clampf(value, 0.0, 100.0) / 20.0))
	for index in range(score_segments[key].size()):
		var segment: PanelContainer = score_segments[key][index]
		var color = ACCENT if index < filled else TRACK_COLOR
		segment.add_theme_stylebox_override("panel", _panel_style(color, 8))

func _metric_card(title: String, initial_value: String) -> Dictionary:
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size.y = 78
	panel.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 14))
	var column = VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	panel.add_child(column)
	column.add_child(_label(title, 12, MUTED_TEXT))
	var value = _label(initial_value, 25, TEXT_COLOR)
	column.add_child(value)
	return {"panel": panel, "value": value}

func _drive_glyph(drive_name: String) -> String:
	if drive_name.contains("Cloud"):
		return "☁"
	if drive_name == "USB":
		return "▯"
	if drive_name.contains("Server"):
		return "▤"
	return "▣"

func _format_size(gigabytes: float) -> String:
	if gigabytes >= 1000.0:
		return "%.1f TB" % (gigabytes / 1000.0)
	return "%.0f GB" % gigabytes

func _show_stats_page():
	stats_page.visible = true
	scan_page.visible = false
	_update_tab_styles()

func _show_scan_page():
	stats_page.visible = false
	scan_page.visible = true
	_refresh_scan_data()
	_update_tab_styles()

func _update_tab_styles():
	var stats_selected = stats_page.visible
	_style_button(stats_tab, Color("#faf8ff") if stats_selected else Color("#d7d2e3"), Color("#d4cfe4"), 8)
	_style_button(scan_tab, Color("#faf8ff") if not stats_selected else Color("#d7d2e3"), Color("#d4cfe4"), 8)

func _tab_button(text: String) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(140, 34)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", TEXT_COLOR)
	button.add_theme_color_override("font_hover_color", TEXT_COLOR)
	return button

func _action_button(text: String) -> Button:
	var button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 38)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	_style_button(button, ACCENT, Color("#5051e4"), 9)
	return button

func _style_button(button: Button, normal_color: Color, hover_color: Color, radius: int):
	button.add_theme_stylebox_override("normal", _panel_style(normal_color, radius))
	button.add_theme_stylebox_override("hover", _panel_style(hover_color, radius))
	button.add_theme_stylebox_override("pressed", _panel_style(Color("#bdb9d1"), radius))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _label(text: String, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _spacer() -> Control:
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spacer

func _panel_style(background: Color, radius: int = 0, border: Color = Color.TRANSPARENT, border_width: int = 0) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = background
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.content_margin_left = 12
	style.content_margin_top = 8
	style.content_margin_right = 12
	style.content_margin_bottom = 8
	return style

func _set_margins(container: Control, left: int, top: int, right: int, bottom: int):
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_bottom", bottom)

func _fill(control: Control):
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
