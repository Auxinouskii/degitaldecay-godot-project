extends PanelContainer

@onready var drop_zone_ui = $DropZoneUI
@onready var inspector_ui = $InspectorUI
@onready var file_title_label = $InspectorUI/FileTitleLabel

# The FileItem Resource currently being inspected
var current_inspecting_file: FileItem

func _ready():
	# Reset interface on startup: show drop prompt only, hide inspector UI
	reset_to_drop_zone()

# --- GODOT BUILT-IN DROPPING VIRTUAL FUNCTIONS ---

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if typeof(data) == TYPE_DICTIONARY and data.get("type") == "file_item":
		return true
	return false

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	var file: FileItem = data.get("file_resource")
	if file == null:
		return
		
	print("Successfully dropped file into workspace: ", file.title)
	
	# If dropped from the left list, remove the source UI card
	var source_node = data.get("source_node")
	if is_instance_valid(source_node):
		source_node.queue_free()
	
	# Load data and switch panel views
	load_file_to_inspector(file)

# --- PANEL STATE SWITCHING LOGIC ---

# Load file and display the 6-button operation interface
func load_file_to_inspector(file: FileItem):
	current_inspecting_file = file
	
	# Switch visibility: hide Drop Zone, show Inspector Panel
	drop_zone_ui.hide()
	inspector_ui.show()
	
	# Update text content on the inspector UI
	if file_title_label:
		file_title_label.text = "Processing File: " + file.title

# Reset panel back to initial "Drop Archive Here" state (for call after processing)
func reset_to_drop_zone():
	current_inspecting_file = null
	if inspector_ui:
		inspector_ui.hide()
	if drop_zone_ui:
		drop_zone_ui.show()
