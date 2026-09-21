extends PanelContainer

@onready var drop_zone_ui = $DropZoneUI
@onready var inspector_ui = $InspectorUI
@onready var file_title_label = $InspectorUI/FileTitleLabel
@onready var file_info_label = $InspectorUI/FileInfoLabel

# 按钮引用
@onready var verify_button = %Verify
# @onready var backup_button = %Backup # 未来解除注释即可
@onready var repair_button = %Repair
@onready var repair_dialog = %UACRepairDialog
@onready var storage_dialog = %StorageDialog
@onready var storage_button = %Storage

# 通用弹窗引用
@onready var progress_dialog: ActionProgressDialog = %AcceptDialog

var current_inspecting_file: FileItem

func _ready():
	reset_to_drop_zone()
	
	if verify_button:
		verify_button.pressed.connect(_on_verify_pressed)
	# if backup_button:
	# 	backup_button.pressed.connect(_on_backup_pressed)
		
	# 监听弹窗取消事件，恢复界面按钮禁用状态
	if progress_dialog:
		progress_dialog.action_cancelled.connect(_on_action_cancelled)
		
	if repair_button:
		repair_button.pressed.connect(_on_repair_pressed)
		
	if repair_dialog:
		repair_dialog.repair_finished.connect(_on_repair_finished)
	if storage_button:
		storage_button.pressed.connect(_on_storage_button_pressed)
	if storage_dialog:
		storage_dialog.storage_completed.connect(_on_storage_completed)


# --- DRAG AND DROP ---

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.get("type") == "file_item"

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var file: FileItem = data.get("file_resource")
	if file == null: return
	
	var source_node = data.get("source_node")
	if is_instance_valid(source_node):
		source_node.queue_free()
		
	load_file_to_inspector(file)

func load_file_to_inspector(file: FileItem):
	current_inspecting_file = file
	drop_zone_ui.hide()
	inspector_ui.show()
	
	if file_title_label:
		file_title_label.text = "File: " + file.title
		
	_update_display_info()

func _update_display_info():
	if current_inspecting_file == null or file_info_label == null: return
	
	var file = current_inspecting_file
	if file.is_verified:
		file_info_label.text = _format_verify_report(file)
	else:
		file_info_label.text = "Name: %s\nType: %s\nSize: %s\nCreated: %s\nReceived: Day %d\nDescription: %s" % [
			file.title, file.file_type, file.get_formatted_size(), file.created_date, file.day_received, file.content_description
		]

# --- 1. VERIFY 按钮逻辑 ---

func _on_verify_pressed():
	if current_inspecting_file == null or progress_dialog == null:
		return
		
	var file = current_inspecting_file
	_set_all_buttons_disabled(true)
	
	progress_dialog.start_task(
		"verify",
		"System Verification - " + file.title,
		"Verifying integrity and sector consistency...\nPlease wait.",
		file.size_in_bytes,
		func() -> String:
			# 1. 后台更新数据
			if not file.is_verified:
				file.initialize_verification(GameCalendar.current_day)
			else:
				file.last_verified_day = GameCalendar.current_day
				
			_set_all_buttons_disabled(false)
			
			# 2. 不更新 Workspace 上的 file_info_label，直接返回结果由弹窗呈现
			return _format_verify_report(file)
	)

# --- 2. 未来 Backup 按钮示例 (直接复用！) ---

func _on_backup_pressed():
	if current_inspecting_file == null: return
	
	var file = current_inspecting_file
	_set_all_buttons_disabled(true)
	
	progress_dialog.start_task(
		"backup",
		"Creating Backup - " + file.title,
		"Duplicating file clusters to secondary drive...\nPlease wait.",
		file.size_in_bytes,
		func() -> String:
			file.backups += 1 # 增加备份数量
			var report = _format_verify_report(file)
			if file_info_label: file_info_label.text = report
			_set_all_buttons_disabled(false)
			return "%s\n\n[SUCCESS] Backup successfully created! Total Backups: %d" % [file.title, file.backups]
	)

func _on_action_cancelled(_task_id: String):
	_set_all_buttons_disabled(false)

func _set_all_buttons_disabled(disabled: bool):
	if verify_button: verify_button.disabled = disabled
	# if backup_button: backup_button.disabled = disabled

func _format_verify_report(file: FileItem) -> String:
	return """%s
Integrity: %.0f%% 
Format: %s
Backups: %d
Last Verified: Day %d

Status: %s""" % [
		file.title, file.integrity, file.format_status, file.backups, file.last_verified_day, file.get_risk_status()
	]

func reset_to_drop_zone():
	current_inspecting_file = null
	if inspector_ui: inspector_ui.hide()
	if drop_zone_ui: drop_zone_ui.show()

# 点击 Repair 按钮发起 UAC 弹窗
func _on_repair_pressed():
	if current_inspecting_file == null or repair_dialog == null:
		return
		
	repair_dialog.open_uac_dialog(current_inspecting_file)

# 修复完成后的主界面逻辑回调
func _on_repair_finished(file: FileItem, _status: String):
	# 刷新当前检查面板上显示的文本/风险状态
	if current_inspecting_file == file:
		_update_display_info()
		
func _on_storage_button_pressed():
	if current_inspecting_file:
		storage_dialog.open_storage_dialog(current_inspecting_file)
		
# 完成存入后的通知
func _on_storage_completed(file: FileItem, target_drive_type: String):
	# 通知右侧 StoragePanel 把文件添加进对应 drive 的列表里
	var right_panel = get_node_or_null("%RightStorageNetworkPanel")
	if right_panel:
		right_panel.add_file_to_drive(target_drive_type, file)
