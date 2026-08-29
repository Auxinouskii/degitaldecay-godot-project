class_name FileItem
extends Resource

## Core data structure for files

@export var id: String                  # Unique identifier, e.g., "file_001"
@export var title: String               # File name, e.g., "research_paper_1998.pdf"
@export var size_in_bytes: int          # File size in bytes, e.g., 35651584 (approx. 34MB)
@export var file_type: String           # File category/type, e.g., "History", "Log", "Media"
@export var content_description: String # File content summary or text preview

# Additional Metadata & Status Flags
@export var created_date: String = ""   # Automatic creation date string, e.g., "06/17/2008"
@export var stored_location: String = ""# Current storage location (e.g., "local_server", "cloud", "usb", etc.)
@export var is_corrupted: bool = false  # Whether the file is corrupted
@export var day_received: int = 1       # Linked to the game day calendar (e.g., Day 2)

# --- VERIFICATION & ARCHIVE DATA ---
@export var is_verified: bool = false     # 是否已经被首次 Verify
@export var integrity: float = 100.0      # 完整度百分比 (80.0 ~ 100.0)
@export var format_status: String = ""    # "Compatible" 或 "Outdated"
@export var backups: int = 0              # 备份数量 (初始 0)
@export var last_verified_day: int = -1   # 上次验证时的天数

## 首次验证初始化 (首次点击 Verify 时触发注册)
func initialize_verification(current_day: int):
	if is_verified:
		return
		
	is_verified = true
	# 首次生成：完整度在 76.0% ~ 100.0% 之间
	integrity = randf_range(76.0, 100.0)
	# 随机 Compatible / Outdated
	format_status = "Compatible" if randf() > 0.5 else "Outdated"
	backups = 0
	last_verified_day = current_day

## 每日自然损耗更新 (由 Calendar / FileManager 每天跨天时调用)
func update_daily_decay():
	if not is_verified:
		return
		
	# 每天掉 0.5%
	integrity -= 0.5
	if integrity < 0.0:
		integrity = 0.0
		
	# 低于 75% 触发损毁标志
	if integrity < 75.0:
		is_corrupted = true

## 获取风险等级 (Risk Assessment)
# 条件：1. 是否 Compatible  2. Integrity 是否 >= 75
# 满足 2 项 -> Low Risk
# 满足 1 项 -> Medium Risk
# 满足 0 项 -> High Risk
func get_risk_status() -> String:
	var cond_format = (format_status == "Compatible")
	var cond_integrity = (integrity >= 75.0)
	
	if cond_format and cond_integrity:
		return "Low Risk"
	elif cond_format or cond_integrity:
		return "Medium Risk"
	else:
		return "High Risk"
		
		
## Helper function: Formats size_in_bytes into readable KB/MB/GB string
func get_formatted_size() -> String:
	if size_in_bytes < 1024 * 1024:
		return str(snappedf(size_in_bytes / 1024.0, 0.1)) + " KB"
	elif size_in_bytes < 1024 * 1024 * 1024:
		return str(snappedf(size_in_bytes / (1024.0 * 1024.0), 0.1)) + " MB"
	else:
		return str(snappedf(size_in_bytes / (1024.0 * 1024.0 * 1024.0), 0.1)) + " GB"
