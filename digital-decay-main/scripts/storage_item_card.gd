class_name StorageItemCard
extends HBoxContainer

@export var drive_name: String = "Internal Drive"
@export var icon_texture: Texture2D
@export var max_capacity_gb: float = 500.0
@export var used_capacity_gb: float = 45.0

signal card_clicked(card: StorageItemCard)

var stored_files: Array[FileItem] = []
var is_expanded: bool = false

@onready var icon_rect: TextureRect = %IconTexture
@onready var name_label: Label = %NameLabel
@onready var value_label: Label = %ValueLabel
@onready var progress_bar: ProgressBar = %StorageProgressBar
@onready var file_list_container: VBoxContainer = %FileListContainer


func _ready():
	# 统一连接鼠标点击事件
	gui_input.connect(_on_card_gui_input)
	# 保留固定图标槽位；Internal Drive 暂无图标时名称仍与其他盘对齐。
	icon_rect.custom_minimum_size = Vector2(48, 48)
	# 节点 Ready 后立即刷一次 display
	update_display()


# 设置/更新存储数据（支持全状态动态刷新）
func setup_drive(p_name: String, p_used_gb: float, p_max_gb: float, p_icon: Texture2D = null):
	drive_name = p_name
	used_capacity_gb = p_used_gb
	max_capacity_gb = p_max_gb
	
	if p_icon:
		icon_texture = p_icon
	
	# 无论 node 是否 ready，只要已经初始化完毕就立刻更新 UI；
	# 如果未 ready，_ready() 也会再次调用 update_display()，保证数据正确
	if is_node_ready():
		update_display()


# 刷新 UI 进度条与文本（核心渲染逻辑）
func update_display():
	if name_label:
		name_label.text = drive_name
		
	if value_label:
		value_label.text = "%.1f GB / %.1f GB" % [used_capacity_gb, max_capacity_gb]
		
	if progress_bar:
		var percentage = (used_capacity_gb / max_capacity_gb) * 100.0 if max_capacity_gb > 0 else 0.0
		progress_bar.value = clampf(percentage, 0.0, 100.0)

	if icon_rect and icon_texture:
		icon_rect.texture = icon_texture


# 增加使用量（如存入/备份文件）
func add_used_space(gb_amount: float) -> bool:
	if used_capacity_gb + gb_amount > max_capacity_gb:
		return false # 空间不足
	used_capacity_gb += gb_amount
	update_display()
	return true


# 存入文件并更新介质容量
func add_stored_file(file: FileItem):
	if stored_files.has(file):
		return
	stored_files.append(file)
	
	# 动态增加已用容量 (MB 转 GB)
	var file_size_gb = (file.size_in_bytes / (1024.0 * 1024.0)) / 1024.0
	used_capacity_gb = minf(used_capacity_gb + file_size_gb, max_capacity_gb)
	
	update_display()

func remove_stored_file(file: FileItem):
	if not stored_files.has(file):
		return

	stored_files.erase(file)
	var file_size_gb = (file.size_in_bytes / (1024.0 * 1024.0)) / 1024.0
	used_capacity_gb = maxf(used_capacity_gb - file_size_gb, 0.0)
	update_display()
	_refresh_file_list_ui()


# 点击/单击/双击事件处理
func _on_card_gui_input(event: InputEvent):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		# 触发单击/选中信号，通知网络面板
		emit_signal("card_clicked", self)
		
		# 如果是双击，顺便展开/折叠内部的文件列表
		if event.double_click:
			toggle_expand()


func toggle_expand():
	is_expanded = not is_expanded
	if file_list_container:
		file_list_container.visible = is_expanded


func _refresh_file_list_ui():
	if file_list_container == null: 
		return
	
	# 清空原有显示
	for child in file_list_container.get_children():
		child.queue_free()
		
	# 生成已存储的文件项
	for file in stored_files:
		var lbl = Label.new()
		lbl.text = " 📄 " + file.title
		file_list_container.add_child(lbl)
