class_name RepairDialog
extends Control

signal repair_finished(file: FileItem, status: String)

@onready var panel_container: PanelContainer = $PanelContainer
@onready var title_label: Label = $PanelContainer/VBoxContainer/TitleBar/TitleLabel
@onready var result_icon: TextureRect = $PanelContainer/VBoxContainer/StatusContainer/HeaderHBox/ResultIcon
@onready var message_label: Label = $PanelContainer/VBoxContainer/StatusContainer/HeaderHBox/MainMessageLabel
@onready var publisher_label: Label = $PanelContainer/VBoxContainer/StatusContainer/PublisherLabel
@onready var details_button: LinkButton = %LinkButton
@onready var progress_bar: ProgressBar = $PanelContainer/VBoxContainer/ProgressBar

@onready var yes_button: Button = %YesButton
@onready var no_button: Button = %NoButton
@onready var close_button: Button = $PanelContainer/VBoxContainer/TitleBar/CloseButton

# --- 自定义图标纹理资源预加载 (根据你的实际路径替换) ---
@export var icon_success: Texture2D
@export var icon_partial: Texture2D
@export var icon_failed: Texture2D
@export var icon_uac_shield: Texture2D

var current_file: FileItem = null
var current_tween: Tween = null

func _ready():
	hide()
	no_button.pressed.connect(_on_no_pressed)
	close_button.pressed.connect(_on_no_pressed)
	yes_button.pressed.connect(_on_yes_pressed)

# 1. 打开 UAC 授权弹窗
func open_uac_dialog(file: FileItem):
	current_file = file
	title_label.text = "Repair"
	
	# 重置为 UAC 提示样式
	if icon_uac_shield:
		result_icon.texture = icon_uac_shield
		result_icon.show()
	else:
		result_icon.hide()
		
	message_label.text = "Do you want to allow this app to make changes to your device?\n\n[ Command Processor ]"
	publisher_label.text = "Verified publisher: HexaCore Defense Systems"
	publisher_label.show()
	details_button.show()
	
	progress_bar.hide()
	yes_button.text = "Yes"
	no_button.text = "No"
	yes_button.show()
	no_button.show()
	
	show()

# 点击 No 或 X 退出
func _on_no_pressed():
	if current_tween and current_tween.is_running():
		current_tween.kill()
	hide()

# 点击 Yes 开始修复并判定结果
func _on_yes_pressed():
	if current_file == null:
		return
		
	# 进入加载状态，隐藏确认按钮和 UAC 详情
	publisher_label.hide()
	details_button.hide()
	yes_button.hide()
	no_button.hide()
	
	message_label.text = "Attempting memory sector patch and registry repair...\nPlease do not turn off your device."
	progress_bar.value = 0.0
	progress_bar.show()
	
	# 根据文件大小确定修复时长
	var size_mb = current_file.size_in_bytes / (1024.0 * 1024.0)
	var duration = clampf(0.8 + size_mb * 0.08, 0.8, 3.5)
	
	if current_tween and current_tween.is_running():
		current_tween.kill()
		
	current_tween = create_tween()
	current_tween.tween_property(progress_bar, "value", 100.0, duration)
	
	current_tween.finished.connect(func():
		_execute_repair_logic()
	)

# 2. 根据 Integrity 概率计算修复结果
func _execute_repair_logic():
	progress_bar.hide()
	
	# 获取当前文件的完整度 (假设 integrity 范围为 0.0 - 100.0)
	var current_integrity = current_file.integrity
	var roll = randf() * 100.0 # 生成 0-100 的随机数
	
	var status = ""
	
	if current_integrity < 30.0:
		# 0-30: 大概率 Fail (80% Fail, 15% Partial, 5% Success)
		if roll < 80.0:
			status = "FAILED"
		elif roll < 95.0:
			status = "PARTIAL"
		else:
			status = "SUCCESS"
			
	elif current_integrity <= 60.0:
		# 30-60: 大概率 Partially Repaired (70% Partial, 15% Fail, 15% Success)
		if roll < 70.0:
			status = "PARTIAL"
		elif roll < 85.0:
			status = "FAILED"
		else:
			status = "SUCCESS"
			
	else:
		# 60-100: 大概率 Success (80% Success, 15% Partial, 5% Fail)
		if roll < 80.0:
			status = "SUCCESS"
		elif roll < 95.0:
			status = "PARTIAL"
		else:
			status = "FAILED"
			
	# 根据判定结果更新文件数值与弹窗界面
	_apply_repair_result(status)

# 3. 展示修复结果弹窗并应用数值变化
func _apply_repair_result(status: String):
	result_icon.show()
	
	match status:
		"SUCCESS":
			title_label.text = "Repair - Completed"
			message_label.text = "Successfully Repaired.\nAll system integrity checks passed."
			result_icon.texture = icon_success
			current_file.integrity = 100.0 # 修复到满值，risk_status 会根据 integrity 自动变好
			
		"PARTIAL":
			title_label.text = "Repair - Warning"
			message_label.text = "Partially Repaired.\nSome damaged sectors could not be fully recovered."
			result_icon.texture = icon_partial
			current_file.integrity = clampf(current_file.integrity + 30.0, 0.0, 85.0)
			
		"FAILED":
			title_label.text = "Repair - Critical Error"
			message_label.text = "Repair Failed.\nFile corruption exceeds maximum recoverable threshold."
			result_icon.texture = icon_failed
			# 失败保持原完整度或轻微受损
			
	# 改变按钮为单独的 "OK" 确认按钮
	no_button.text = "Close"
	no_button.show()
	
	emit_signal("repair_finished", current_file, status)
