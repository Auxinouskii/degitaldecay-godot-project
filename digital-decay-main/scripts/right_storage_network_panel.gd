class_name StorageNetworkPanel
extends Control

# 预加载你的 FileCard 场景
const FILE_CARD_SCENE = preload("res://scenes/FileCard.tscn") # 👈 请修改为你真实的 FileCard.tscn 路径

# 视图控制
@onready var drive_list_view: VBoxContainer = $MainVBox/DriveListView
@onready var drive_detail_view: VBoxContainer = $MainVBox/DriveDetailView

# 驱动器卡片
@onready var drive_cards: Array[StorageItemCard] = [
	%LocalServerCard,
	%CloudStorageCard,
	%USBCard,
	%ExternalDriveCard
]

# 详情页 UI
@onready var back_button: Button = %BackButton
@onready var selected_drive_label: Label = %SelectedDriveLabel
@onready var file_list_vbox: VBoxContainer = %FileListVBox

var current_selected_card: StorageItemCard = null


func _ready():
	# 初始化视图状态
	drive_list_view.show()
	drive_detail_view.hide()
	
	# 绑定返回按钮事件
	if back_button:
		back_button.pressed.connect(_on_back_button_pressed)
	
	# 为 4 个驱动器卡片绑定点击信号/事件
	for card in drive_cards:
		if card:
			# 如果 StorageItemCard 内部定义了 signal card_clicked(card)
			if card.has_signal("card_clicked"):
				card.card_clicked.connect(_open_drive_detail)
			else:
				# 兼容处理：监听 gui_input
				card.gui_input.connect(func(event):
					if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
						_open_drive_detail(card)
				)
	var file_manager = get_node_or_null("/root/FileManager")
	if file_manager:
		file_manager.file_stored.connect(_on_file_stored_in_manager)


# 打开选中的驱动器详情
func _open_drive_detail(card: StorageItemCard):
	current_selected_card = card
	
	# 1. 更新顶部 Header 标题为当前介质名字
	if selected_drive_label:
		selected_drive_label.text = card.drive_name
		
	# 2. 渲染真实存入的文件列表
	_render_drive_files(card)
	
	# 3. 切换视图
	drive_list_view.hide()
	drive_detail_view.show()


func _render_drive_files(card: StorageItemCard):
	if file_list_vbox == null:
		return
		
	# 清空旧视图
	for child in file_list_vbox.get_children():
		child.queue_free()
		
	if card.stored_files.size() == 0:
		var empty_lbl = Label.new()
		empty_lbl.text = "No files stored in this drive."
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.modulate = Color(0.6, 0.6, 0.6, 1.0)
		file_list_vbox.add_child(empty_lbl)
		return

	# 渲染卡片
	for file in card.stored_files:
		var file_card_instance = FILE_CARD_SCENE.instantiate()
		file_list_vbox.add_child(file_card_instance)
		
		# 传入 file 引用，自动绑定 UI 和拖拽数据包
		if file_card_instance.has_method("setup"):
			file_card_instance.setup(file)


func name_lbl_or_size(size_lbl: Label, file: FileItem):
	if file.has_method("get_formatted_size"):
		size_lbl.text = file.get_formatted_size()
	else:
		size_lbl.text = "%.2f MB" % (file.size_in_bytes / (1024.0 * 1024.0))


# 返回驱动器列表
func _on_back_button_pressed():
	drive_detail_view.hide()
	drive_list_view.show()
	current_selected_card = null


# 外部 API：在文件成功存入介质时调用，实时刷一次 UI（如果当前正好在该介质的详情页）
func refresh_current_view():
	if drive_detail_view.visible and current_selected_card:
		_render_drive_files(current_selected_card)
func add_file_to_drive(file: FileItem, drive_type: String):
	var target_card: StorageItemCard = null
	
	match drive_type:
		"local":
			target_card = %LocalServerCard
		"cloud":
			target_card = %CloudStorageCard
		"usb":
			target_card = %USBCard
		"external":
			target_card = %ExternalDriveCard
			
	if target_card:
		# 1. 动态将文件存入该驱动器卡片，更新已用容量数字与进度条
		target_card.add_stored_file(file)
		
		# 2. 如果当前右侧面板正好打开着这个驱动器的文件列表详情页，实时刷新显示
		if drive_detail_view.visible and current_selected_card == target_card:
			_render_drive_files(target_card)
func _on_file_stored_in_manager(file: FileItem, location_id: String):
	var target_card: StorageItemCard = null
	
	# 根据传入的 location_id 匹配卡片
	match location_id:
		"local":
			target_card = %LocalServerCard
		"cloud":
			target_card = %CloudStorageCard
		"usb":
			target_card = %USBCard
		"external":
			target_card = %ExternalDriveCard
			
	if target_card:
		# 1. 讲文件加入卡片内部数组，更新容量与 UI
		target_card.add_stored_file(file)
		
		# 2. 如果当前玩家正好打开了该卡片的详情页，实时刷新显示 FileCard 列表
		if drive_detail_view.visible and current_selected_card == target_card:
			_render_drive_files(target_card)
