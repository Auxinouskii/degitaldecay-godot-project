class_name StorageDialog
extends Control

signal storage_completed(file: FileItem, target_drive_type: String)

@onready var selection_page = %SelectionPage
@onready var saving_page = %SavingPage

# 图1 界面节点
@onready var file_icon: TextureRect = %FileIcon
@onready var file_info_label: Label = %FileInfoLabel
@onready var drive_cards = [%LocalCard, %CloudCard, %USBCard, %ExternalCard]

# 图2 界面节点
@onready var saving_label: Label = %SavingLabel
@onready var progress_bar: ProgressBar = %ProgressBar
@onready var show_details_button: Button = %ShowDetailsButton
@onready var log_text_edit: TextEdit = %LogTextEdit

@onready var confirm_button: Button = %ConfirmationButton
@onready var close_button: Button = %CloseButton

var current_file: FileItem = null
var selected_drive_type: String = "local"
var selected_card: StorageItemCard = null

var current_tween: Tween = null
var is_saving: bool = false
var is_finished: bool = false

# 1. 预加载图标资源（确保路径与项目资源对应）
const ICON_LOCAL = preload("res://assets/local.png")
const ICON_CLOUD = preload("res://assets/cloud.png")
const ICON_USB = preload("res://assets/usb.png")
const ICON_EXTERNAL = preload("res://assets/externalstorage.png")

func _ready():
	hide()
	close_button.pressed.connect(_on_close_pressed)
	confirm_button.pressed.connect(_on_action_button_pressed)
	show_details_button.pressed.connect(_on_toggle_details)
	_init_drive_cards()
	
	# 为 4 个驱动器卡片绑定点击与双击信号
	for card in drive_cards:
		if card:
			card.gui_input.connect(func(event): _on_card_gui_input(event, card))

func open_storage_dialog(file: FileItem):
	current_file = file
	is_saving = false
	is_finished = false
	
	# 刷新图1 UI
	file_info_label.text = "%s\nSize: %s" % [file.title, file.get_formatted_size()]
	selection_page.show()
	saving_page.hide()
	log_text_edit.hide()
	show_details_button.text = "Show details"
	
	confirm_button.text = "Confirm"
	confirm_button.disabled = false
	
	# 默认选中第一个 drive
	_select_card(drive_cards[0], "local")
	show()

func _on_card_gui_input(event: InputEvent, card: StorageItemCard):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var drive_type = _get_type_from_card(card)
		_select_card(card, drive_type)
		
		# 判断双击
		if event.double_click:
			_start_saving_process()

func _select_card(card: StorageItemCard, drive_type: String):
	selected_card = card
	selected_drive_type = drive_type
	# 视觉高亮选中的 card（可通过 modulate 或自定义 StyleBox 实现）
	for c in drive_cards:
		if c: c.modulate = Color(1, 1, 1, 1)
	if card:
		card.modulate = Color(1.2, 1.2, 0.8, 1) # 高亮效果

func _get_type_from_card(card: StorageItemCard) -> String:
	if card == drive_cards[1]: return "cloud"
	if card == drive_cards[2]: return "usb"
	if card == drive_cards[3]: return "external"
	return "local"

# 点击右下角主按钮逻辑切换
func _on_action_button_pressed():
	if is_finished:
		# 点击 Finish 关闭窗口
		hide()
		emit_signal("storage_completed", current_file, selected_drive_type)
	elif is_saving:
		# 点击 Cancel 中途取消
		_cancel_saving()
	else:
		# 点击 Confirm 开始保存
		_start_saving_process()

func _start_saving_process():
	is_saving = true
	selection_page.hide()
	saving_page.show()
	
	confirm_button.text = "Cancel"
	progress_bar.value = 0.0
	log_text_edit.clear()
	
	var size_mb = current_file.size_in_bytes / (1024.0 * 1024.0)
	var duration = clampf(0.8 + size_mb * 0.1, 1.0, 4.0)
	
	if current_tween and current_tween.is_running():
		current_tween.kill()
		
	current_tween = create_tween()
	current_tween.tween_property(progress_bar, "value", 100.0, duration)
	
	_simulate_log_stream(duration)
	
	current_tween.finished.connect(func():
		is_saving = false
		is_finished = true
		saving_label.text = "Saved successfully!"
		confirm_button.text = "Finish"
		
		# 👇【关键修改】直接调用 FileManager 保存文件！
		# 如果 FileManager 是 Autoload 单例，直接这样调：
		if Engine.has_singleton("FileManager") or get_node_or_null("/root/FileManager"):
			FileManager.store_file(current_file, selected_drive_type)
		else:
			# 如果不是单例，通过发射信号由外部/父级接收
			emit_signal("storage_completed", current_file, selected_drive_type)
	)

func _simulate_log_stream(duration: float):
	var log_lines = [
			"[INIT] Opening target storage handle...",
					"[INFO] Resolving directory allocation table...",
					"[INFO] Checking destination cluster availability...",
					"[SECTOR] Allocated block 0x7F00..0x81FF (4096 KB)",
					"[STREAM] Opening source data stream buffer...",
					"[WRITE] Writing chunk 01/10 [0x0000..0x0400] -> OK",
					"[WRITE] Writing chunk 02/10 [0x0400..0x0800] -> OK",
					"[WRITE] Writing chunk 03/10 [0x0800..0x0C00] -> OK",
					"[WRITE] Writing chunk 04/10 [0x0C00..0x1000] -> OK",
					"[WRITE] Writing chunk 05/10 [0x1000..0x1400] -> OK",
					"[WRITE] Writing chunk 06/10 [0x1400..0x1800] -> OK",
					"[WRITE] Writing chunk 07/10 [0x1800..0x1C00] -> OK",
					"[WRITE] Writing chunk 08/10 [0x1C00..0x2000] -> OK",
					"[WRITE] Writing chunk 09/10 [0x2000..0x2400] -> OK",
					"[WRITE] Writing chunk 10/10 [0x2400..0x2800] -> OK",
					"[VERIFY] Calculating SHA-256 checksum...",
					"[VERIFY] Hash match: e3b0c44298fc1c149afbf4c8996fb924",
					"[SYNC] Flushing memory buffer to physical storage...",
					"[MFT] Updating Master File Table record...",
					"[SECURITY] Writing block encryption header...",
					"[SYSTEM] Closing handle 0x004F...",
					"[STATUS] Storage process completed successfully."
	]
	var interval = duration / log_lines.size()
	
	for i in range(log_lines.size()):
		# 使用 (i + 1) 确保第一条日志不会在第 0 秒被立刻挤掉
		get_tree().create_timer((i + 1) * interval).timeout.connect(func():
			if is_saving and log_text_edit:
				# 兼容 TextEdit 与 RichTextLabel 的追加文本方式
				if log_text_edit is TextEdit:
					log_text_edit.text += log_lines[i] + "\n"
					# 自动滚动到最后一行
					log_text_edit.set_caret_line(log_text_edit.get_line_count() - 1)
				
				print("[Log Stream] 输出日志: ", log_lines[i]) # 调试打印，方便在控制台确认
		)

func _cancel_saving():
	if current_tween and current_tween.is_running():
		current_tween.kill()
	is_saving = false
	is_finished = false
	saving_page.hide()
	selection_page.show()
	confirm_button.text = "Confirm"

func _on_toggle_details():
	log_text_edit.visible = not log_text_edit.visible
	show_details_button.text = "Hide details" if log_text_edit.visible else "Show details"

func _on_close_pressed():
	if is_saving and current_tween:
		current_tween.kill()
	hide()
func _init_drive_cards():
	if drive_cards.size() >= 4:
		if drive_cards[0]:
			drive_cards[0].setup_drive("Local Server (A:)", 45.0, 500.0, ICON_LOCAL)
		if drive_cards[1]:
			drive_cards[1].setup_drive("Cloud Storage", 30.0, 200.0, ICON_CLOUD)
		if drive_cards[2]:
			drive_cards[2].setup_drive("USB Drive", 4.0, 32.0, ICON_USB)
		if drive_cards[3]:
			drive_cards[3].setup_drive("External Drive (E:)", 120.0, 1000.0, ICON_EXTERNAL)
