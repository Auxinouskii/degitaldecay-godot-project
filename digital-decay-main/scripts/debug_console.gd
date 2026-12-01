extends CanvasLayer

@onready var panel_container: PanelContainer = $PanelContainer
@onready var skip_day_button: Button = %SkipDayButton
@onready var set_4_50_button: Button = %Set450PMButton
@onready var status_label: Label = %CommandStatusLabel
@onready var pause_time_button: Button = %PauseTimeButton
@onready var time_scale_option: OptionButton = %TimeScaleOption

# Debug panel visibility state.
var is_console_open: bool = false

func _ready():
	# Hide the panel by default.
	panel_container.hide()
	is_console_open = false
	
	# Connect button signals.
	if skip_day_button:
		skip_day_button.pressed.connect(_on_skip_day_pressed)
	if set_4_50_button:
		set_4_50_button.pressed.connect(_on_set_4_50_pressed)
	if pause_time_button:
		pause_time_button.pressed.connect(_on_pause_time_pressed)
	if time_scale_option:
		time_scale_option.add_item("1x", 1)
		time_scale_option.add_item("2x", 2)
		time_scale_option.add_item("5x", 5)
		time_scale_option.add_item("10x", 10)
		time_scale_option.item_selected.connect(_on_time_scale_selected)
		_update_time_controls()

func _input(event: InputEvent):
	# Detect the tilde key (KEY_QUOTELEFT, the grave/tilde key).
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_QUOTELEFT:
			toggle_console()

## Toggle the console visibility.
func toggle_console():
	is_console_open = !is_console_open
	panel_container.visible = is_console_open
	
	if is_console_open:
		update_status("Console Opened. Game Calendar Day: %d" % GameCalendar.current_day)

## Update the status text.
func update_status(msg: String):
	if status_label:
		status_label.text = msg
	print("[DEBUG CONSOLE] ", msg)

# --- Debug commands (add future debug actions here) ---

# 1. Quick day advance.
func _on_skip_day_pressed():
	if is_instance_valid(GameCalendar):
		GameCalendar.advance_to_next_day()
		update_status("Advanced to Day %d!" % GameCalendar.current_day)

func _on_set_4_50_pressed():
	GameCalendar.set_time_to_4_50_pm()
	update_status("Set game time to 4:50 PM.")

func _on_pause_time_pressed():
	GameCalendar.set_debug_time_paused(not GameCalendar.is_debug_time_paused)
	_update_time_controls()
	update_status("Game time paused." if GameCalendar.is_debug_time_paused else "Game time resumed.")

func _on_time_scale_selected(index: int):
	var speed = float(time_scale_option.get_item_id(index))
	GameCalendar.set_time_scale(speed)
	update_status("Game time speed set to %sx." % str(speed))

func _update_time_controls():
	if pause_time_button:
		pause_time_button.text = "Resume Time" if GameCalendar.is_debug_time_paused else "Pause Time"
	if time_scale_option:
		for index in range(time_scale_option.item_count):
			if is_equal_approx(float(time_scale_option.get_item_id(index)), GameCalendar.time_scale):
				time_scale_option.select(index)
				break
