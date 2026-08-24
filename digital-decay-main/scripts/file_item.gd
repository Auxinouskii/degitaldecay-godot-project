class_name FileItem
extends Resource

## Core data structure for files

@export var id: String                  # Unique identifier, e.g., "file_001"
@export var title: String               # File name, e.g., "research_paper_1998.pdf"
@export var size_in_bytes: int          # File size in bytes, e.g., 35651584 (approx. 34MB)
@export var file_type: String           # File type/extension, e.g., "pdf", "xls", "mov", "zip"
@export var content_description: String # File content summary or text preview

# Status Flags
@export var stored_location: String = ""# Current storage location (e.g., "local_server", "cloud", "usb", etc.)
@export var is_corrupted: bool = false  # Whether the file is corrupted
@export var day_received: int = 1       # The day the file was received
