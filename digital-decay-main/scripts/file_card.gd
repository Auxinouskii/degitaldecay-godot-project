extends PanelContainer

# Reference internal UI nodes
@onready var file_icon = $ContentLayout/FileIcon
@onready var file_name_label = $ContentLayout/TextLayout/FileNameLabel
@onready var file_size_label = $ContentLayout/TextLayout/FileSizeLabel

# Holds the FileItem Resource bound to this card
var file_data: FileItem

# Initialization: Called by IncomingFilesPanel
func setup(p_file_data: FileItem):
	file_data = p_file_data
	
	file_name_label.text = file_data.title
	file_size_label.text = _format_file_size(file_data.size_in_bytes)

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
	
	# Package drag data
	var drag_data = {
		"type": "file_item",
		"file_resource": file_data,
		"source_node": self
	}
	
	# Create temporary drag preview UI following the cursor
	var preview_panel = PanelContainer.new()
	var preview_layout = HBoxContainer.new()
	
	var preview_icon = TextureRect.new()
	preview_icon.texture = file_icon.texture
	preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_icon.custom_minimum_size = Vector2(24, 24)
	
	var preview_label = Label.new()
	preview_label.text = file_name_label.text
	
	preview_layout.add_child(preview_icon)
	preview_layout.add_child(preview_label)
	preview_panel.add_child(preview_layout)
	
	set_drag_preview(preview_panel)
	return drag_data
