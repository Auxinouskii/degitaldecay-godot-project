class_name ActionProgressDialog
extends Control

signal action_completed(task_id: String)
signal action_cancelled(task_id: String)

# UI 节点引用
@onready var panel_container: PanelContainer = $PanelContainer
@onready var title_bar: Control = $PanelContainer/VBoxContainer/TitleBar
@onready var title_label: Label = $PanelContainer/VBoxContainer/TitleBar/TitleLabel
@onready var dialog_label: Label = $PanelContainer/VBoxContainer/DialogLabel
@onready var progress_bar: ProgressBar = $PanelContainer/VBoxContainer/ProgressBar
@onready var confirm_button: Button = $PanelContainer/VBoxContainer/ConfirmButton
@onready var close_button: Button = $PanelContainer/VBoxContainer/TitleBar/CloseButton

var current_task_id: String = ""
var current_tween: Tween = null
var is_running: bool = false

# --- 窗口拖拽变量 ---
var is_dragging: bool = false
var drag_offset: Vector2 = Vector2.ZERO

func _ready():
	hide() # 默认隐藏
	
	# 绑定 X 关闭按钮
	if close_button:
		close_button.pressed.connect(_on_close_pressed)
		
	# 绑定 OK 确认按钮
	if confirm_button:
		confirm_button.pressed.connect(_on_confirm_pressed)
		
	# 绑定标题栏鼠标拖拽事件
	if title_bar:
		title_bar.gui_input.connect(_on_title_bar_gui_input)

# --- 标题栏拖拽逻辑 ---

func _on_title_bar_gui_input(event: InputEvent):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_dragging = true
				# 记录鼠标相对于整个 PanelContainer 窗口左上角的偏移
				drag_offset = panel_container.global_position - get_global_mouse_position()
			else:
				is_dragging = false

	elif event is InputEventMouseMotion and is_dragging:
		# 移动整个 PanelContainer 窗口（全屏 ColorRect 不受影响，稳稳留在大背景底层）
		panel_container.global_position = get_global_mouse_position() + drag_offset

# --- 任务启动与处理 ---

func start_task(task_id: String, title_text: String, start_msg: String, file_size_bytes: int, on_complete_callback: Callable):
	current_task_id = task_id
	is_running = true
	
	title_label.text = title_text
	dialog_label.text = start_msg
	
	var size_mb = file_size_bytes / (1024.0 * 1024.0)
	var duration = clampf(0.5 + size_mb * 0.05, 0.5, 3.0)
	
	progress_bar.value = 0.0
	progress_bar.show()
	confirm_button.hide() # 加载中隐藏确认按钮
	
	show()
	_center_container() # 每次弹出时居中显示
	
	if current_tween and current_tween.is_running():
		current_tween.kill()
		
	current_tween = create_tween()
	current_tween.tween_property(progress_bar, "value", 100.0, duration)
	
	current_tween.finished.connect(func():
		is_running = false
		progress_bar.hide()
		confirm_button.show() # 加载完显示 OK 按钮
		
		# 执行更新数据逻辑，并将结果文字展示在弹窗里
		if on_complete_callback.is_valid():
			dialog_label.text = on_complete_callback.call()
			
		emit_signal("action_completed", current_task_id)
	)

# 居中 PanelContainer 弹窗位置
func _center_container():
	if panel_container:
		panel_container.anchor_left = 0.5
		panel_container.anchor_top = 0.5
		panel_container.anchor_right = 0.5
		panel_container.anchor_bottom = 0.5
		panel_container.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel_container.grow_vertical = Control.GROW_DIRECTION_BOTH

func _on_close_pressed():
	if is_running:
		is_running = false
		if current_tween and current_tween.is_running():
			current_tween.kill() # 中断进度条
		emit_signal("action_cancelled", current_task_id)
	hide()

func _on_confirm_pressed():
	hide()
