extends Control

@onready var day_label: Label = %DayLabel
@onready var time_progress_bar: ProgressBar = %ProgressBar

func _ready():
	if not is_instance_valid(GameCalendar):
		return

	if not GameCalendar.time_updated.is_connected(_on_time_updated):
		GameCalendar.time_updated.connect(_on_time_updated)
	if not GameCalendar.day_changed.is_connected(_on_day_changed):
		GameCalendar.day_changed.connect(_on_day_changed)
		
	_update_day_display(GameCalendar.current_day)

func _on_time_updated(time_left: float, total_time: float):
	if time_progress_bar:
		time_progress_bar.max_value = total_time
		time_progress_bar.value = time_left
	
	var minutes: int = int(time_left / 60.0)
	var seconds: int = int(time_left) % 60
	var time_str = "%02d:%02d" % [minutes, seconds]
	
	if day_label:
		day_label.text = "Day %d  |  %s" % [GameCalendar.current_day, time_str]

func _on_day_changed(new_day: int, _week: int, _day_in_week: int):
	_update_day_display(new_day)

func _update_day_display(day_num: int):
	if day_label:
		day_label.text = "Day %d  |  05:00" % day_num
