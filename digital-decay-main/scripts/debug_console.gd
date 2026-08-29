extends CanvasLayer

@onready var panel_container: PanelContainer = $PanelContainer
@onready var skip_day_button: Button = %SkipDayButton
@onready var status_label: Label = %CommandStatusLabel

# 控制面板显示状态
var is_console_open: bool = false

func _ready():
	# 默认隐藏面板
	panel_container.hide()
	is_console_open = false
	
	# 绑定按钮事件
	if skip_day_button:
		skip_day_button.pressed.connect(_on_skip_day_pressed)

func _input(event: InputEvent):
	# 检测 ~ 键 (KEY_QUOTELEFT 即波浪线/反引号键)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_QUOTELEFT:
			toggle_console()

## 切换控制台显隐
func toggle_console():
	is_console_open = !is_console_open
	panel_container.visible = is_console_open
	
	if is_console_open:
		update_status("Console Opened. Game Calendar Day: %d" % GameCalendar.current_day)

## 更新状态栏文本
func update_status(msg: String):
	if status_label:
		status_label.text = msg
	print("[DEBUG CONSOLE] ", msg)

# --- DEBUG 命令列表 (后续新增调试功能都在这里扩展) ---

# 1. 快捷跳日
func _on_skip_day_pressed():
	if is_instance_valid(GameCalendar):
		GameCalendar.advance_to_next_day()
		update_status("Advanced to Day %d!" % GameCalendar.current_day)
