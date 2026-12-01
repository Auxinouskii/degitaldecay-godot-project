extends PanelContainer

@export var file_card_scene: PackedScene # Assign FileCard.tscn in the Inspector.
@onready var container = $ScrollContainer/VBoxContainer # Ensure this path matches the VBoxContainer node.

func _ready():
	# Listen for data updates.
	FileManager.pending_files_updated.connect(_on_pending_files_updated)
	# Render the incoming files that already exist.
	_on_pending_files_updated(FileManager.pending_files)

func _on_pending_files_updated(files: Array[FileItem]):
	if container == null:
		push_error("IncomingFilesPanel: Container node not found. Check the node path.")
		return
		
	# Remove the old cards.
	for child in container.get_children():
		child.queue_free()
		
	# Instantiate and add the new cards.
	for file in files:
		if file_card_scene == null:
			push_error("IncomingFilesPanel: FileCard.tscn is not assigned in the Inspector.")
			return
			
		var card = file_card_scene.instantiate()
		container.add_child(card)
		card.setup(file, true)
