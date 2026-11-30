extends PanelContainer

@onready var drop_zone_ui = $DropZoneUI
@onready var inspector_ui = $InspectorUI
@onready var file_title_label = $InspectorUI/FileTitleLabel
@onready var file_info_label = $InspectorUI/FileInfoLabel

# 按钮引用
@onready var verify_button = %Verify
@onready var backup_button: Button = $InspectorUI/ActionsGrid.get_node("Create Backup") as Button
@onready var repair_button = %Repair
@onready var repair_dialog = %UACRepairDialog
@onready var storage_dialog = %StorageDialog
@onready var storage_button = %Storage
@onready var delete_button: Button = $InspectorUI/ActionsGrid/Delete
@onready var delete_confirmation_dialog = %DeleteConfirmationDialog

# 通用弹窗引用
@onready var progress_dialog: ActionProgressDialog = %AcceptDialog

var current_inspecting_file: FileItem
var pending_delete_file: FileItem

func _ready():
	reset_to_drop_zone()
	
	if verify_button:
		verify_button.pressed.connect(_on_verify_pressed)
	if backup_button:
		backup_button.pressed.connect(_on_backup_pressed)
		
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
		storage_dialog.backup_completed.connect(_on_backup_completed)
	if delete_button:
		delete_button.pressed.connect(_on_delete_pressed)
	if delete_confirmation_dialog:
		delete_confirmation_dialog.confirmed.connect(_on_delete_confirmed)


# --- DRAG AND DROP ---

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data.get("type") == "file_item"

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var file: FileItem = data.get("file_resource")
	if file == null: return
	var previous_file = current_inspecting_file
	var source_location: String = data.get("from_location", "")
	var right_storage_panel = get_node_or_null("../../RightPanel/StorageNetworkPanel")
	
	# 返回上一个仍未存储的文件，并从左侧待处理列表移除新文件。
	FileManager.replace_workspace_file(previous_file, file)
	
	var source_node = data.get("source_node")
	if is_instance_valid(source_node):
		source_node.queue_free()

	if right_storage_panel and not source_location.is_empty():
		right_storage_panel.remove_file_from_drive(source_location, file)

	if right_storage_panel and previous_file != null and previous_file != file and not previous_file.stored_location.is_empty():
		right_storage_panel.restore_file_to_drive(previous_file.stored_location, previous_file)
		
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

func _on_backup_pressed():
	if current_inspecting_file == null or storage_dialog == null:
		return
	storage_dialog.open_backup_dialog(current_inspecting_file)

func _on_backup_completed(file: FileItem):
	if current_inspecting_file == file:
		_update_display_info()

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
Last Verified: Day %d""" % [
		file.title, file.integrity, file.format_status, file.backups, file.last_verified_day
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
	var right_panel = get_node_or_null("../../RightPanel/StorageNetworkPanel")
	if right_panel:
		right_panel.add_file_to_drive(target_drive_type, file)

func _on_delete_pressed():
	if current_inspecting_file == null or delete_confirmation_dialog == null:
		return

	pending_delete_file = current_inspecting_file
	delete_confirmation_dialog.open_dialog()

func _on_delete_confirmed():
	if pending_delete_file == null:
		return

	if FileManager.delete_file(pending_delete_file):
		reset_to_drop_zone()

	pending_delete_file = null
