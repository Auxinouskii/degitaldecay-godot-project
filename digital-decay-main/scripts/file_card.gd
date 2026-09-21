extends PanelContainer

# Reference internal UI nodes
@onready var file_icon: TextureRect = $ContentLayout/FileIcon
@onready var file_name_label: Label = $ContentLayout/TextLayout/FileNameLabel
@onready var file_size_label: Label = $ContentLayout/TextLayout/FileSizeLabel

# Holds the FileItem Resource bound to this card
var file_data: FileItem


# Initialization: Called by IncomingFilesPanel or StorageNetworkPanel
func setup(p_file_data: FileItem):
	file_data = p_file_data
	
	# 如果节点尚未 ready，等待 ready 后再更新 UI
	if not is_node_ready():
		await ready
		
	update_card_ui()


# 兼容接口（防止外部代码调用 setup_file 时报错）
func setup_file(p_file_data: FileItem):
	setup(p_file_data)


# 刷新 UI（无论是在初始化、还是外部修改了 integrity/convert 格式后，直接调用此方法）
func update_card_ui():
	if file_data == null:
		return
		
	if file_name_label:
		file_name_label.text = file_data.title
		
	if file_size_label:
		if file_data.has_method("get_formatted_size"):
			file_size_label.text = file_data.get_formatted_size()
		else:
			file_size_label.text = _format_file_size(file_data.size_in_bytes)
			
	# 如果 FileItem 里有图标数据，更新图标
	if file_icon and "icon_texture" in file_data and file_data.icon_texture:
		file_icon.texture = file_data.icon_texture


# Format bytes to human-readable string
func _format_file_size(bytes: int) -> String:
	if bytes < 1024 * 1024:
		return str(snappedf(bytes / 1024.0, 0.1)) + " KB"
	elif bytes < 1024 * 1024 * 1024:
		return str(snappedf(bytes / (1024.0 * 1024.0), 0.1)) + " MB"
	else:
		return str(snappedf(bytes / (1024.0 * 1024.0 * 1024.0), 0.1)) + " GB"


# --- DRAG CORE LOGIC ---
func _get_drag_data(_at_position: Vector2) -> Variant:
	if file_data == null:
		return null
		
	print("Started dragging file: ", file_data.title)
	
	# Package drag data (传递引用，确保在任何地方修改数据都能全盘同步)
	var drag_data = {
		"type": "file_item",
		"file_item": file_data,      # 统一使用 file_item 供外部提取
		"file_resource": file_data,  # 兼容旧字段
		"source_node": self,
		"from_location": file_data.stored_location if "stored_location" in file_data else ""
	}
	
	# Create temporary drag preview UI following the cursor
	var preview_panel = PanelContainer.new()
	var preview_layout = HBoxContainer.new()
	
	var preview_icon = TextureRect.new()
	if file_icon and file_icon.texture:
		preview_icon.texture = file_icon.texture
	preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_icon.custom_minimum_size = Vector2(24, 24)
	
	var preview_label = Label.new()
	preview_label.text = file_name_label.text if file_name_label else file_data.title
	
	preview_layout.add_child(preview_icon)
	preview_layout.add_child(preview_label)
	preview_panel.add_child(preview_layout)
	
	set_drag_preview(preview_panel)
	return drag_data
