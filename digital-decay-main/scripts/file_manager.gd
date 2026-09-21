extends Node

# Signals: Triggered when the pending files list is updated
signal pending_files_updated(files: Array[FileItem])
# Signals: Triggered when a file is successfully stored/archived
signal file_stored(file: FileItem, location_id: String)

# Daily pending files (6 per day)
var pending_files: Array[FileItem] = []

# Global registered system database (stores every file generated in the game)
var registered_files: Array[FileItem] = []

# Weekly database (stores files archived by the player, archived once a week)
var weekly_library: Array[FileItem] = []

# Past historical archives
var archived_history: Array[FileItem] = []

# Sample file names and types for simulation
const SAMPLE_FILES = [
	{"name": "research_paper_1998", "type": "pdf", "min_mb": 10, "max_mb": 50},
	{"name": "PrecipitationMeasurement_2306", "type": "xls", "min_mb": 1, "max_mb": 10},
	{"name": "newsbroadcast_20050721", "type": "mov", "min_mb": 500, "max_mb": 2048},
	{"name": "Parliament_record_205", "type": "zip", "min_mb": 15, "max_mb": 100},
	{"name": "blog_backup_2010", "type": "sql", "min_mb": 2, "max_mb": 8},
	{"name": "financial_audit_v2", "type": "pdf", "min_mb": 5, "max_mb": 20},
	{"name": "system_log_archive", "type": "log", "min_mb": 1, "max_mb": 5},
	{"name": "satellite_scan_raw", "type": "img", "min_mb": 100, "max_mb": 800}
]

func _ready():
	# Generate Day 1 data on startup for testing (6 files)
	generate_daily_files(6, 1)

## Called daily: Generates N new files linked to current_day
func generate_daily_files(count: int = 6, current_day: int = 1):
	
	for i in range(count):
		var sample = SAMPLE_FILES.pick_random()
		var file = FileItem.new()
		file.id = "file_" + str(Time.get_ticks_msec()) + "_" + str(i)
		file.title = sample["name"] + "." + sample["type"]
		file.file_type = sample["type"]
		
		# Randomly generate MB size and convert to bytes
		var size_mb = randf_range(sample["min_mb"], sample["max_mb"])
		file.size_in_bytes = int(size_mb * 1024 * 1024)
		
		# Generate random creation date (e.g., 06/17/2008)
		var month = randi_range(1, 12)
		var day = randi_range(1, 28)
		var year = randi_range(1998, 2024)
		file.created_date = "%02d/%02d/%d" % [month, day, year]
		
		# Link with current game calendar day
		file.day_received = current_day
		
		# Content description associated with file name
		file.content_description = "Archive system record regarding " + sample["name"] + "."
		
		# Register file in global system registry and pending queue
		registered_files.append(file)
		pending_files.append(file)
		
	# Emit signal to notify UI refresh
	emit_signal("pending_files_updated", pending_files)
	
## 每天更新所有已注册文件的自然衰减
func apply_daily_file_decay():
	for file in registered_files:
		file.update_daily_decay()

## Generate End of Day Report
func generate_end_of_day_report(current_day: int) -> FileItem:
	var report = FileItem.new()
	report.id = "report_eod_" + str(current_day)
	report.title = "EOD_Report_Day_%d.log" % current_day
	report.file_type = "log"
	report.size_in_bytes = randi_range(1024, 50000)
	report.created_date = Time.get_date_string_from_system()
	report.day_received = current_day
	report.content_description = "Automated daily summary report generated at the end of Day %d." % current_day
	
	registered_files.append(report)
	return report

## Generate End of Week Report
func generate_end_of_week_report(current_week: int, current_day: int) -> FileItem:
	var report = FileItem.new()
	report.id = "report_eow_" + str(current_week)
	report.title = "EOW_Summary_Week_%d.log" % current_week
	report.file_type = "log"
	report.size_in_bytes = randi_range(50000, 500000)
	report.created_date = Time.get_date_string_from_system()
	report.day_received = current_day
	report.content_description = "Weekly overview report for Week %d." % current_week
	
	registered_files.append(report)
	return report

## 玩家确认存储文件到介质时调用
func store_file(file: FileItem, storage_id: String) -> bool:
	# 1. 记录存储位置
	file.stored_location = storage_id
	
	# 2. 从未处理列表中移除，加入本周库
	if pending_files.has(file):
		pending_files.erase(file)
		
	if not weekly_library.has(file):
		weekly_library.append(file)
	
	# 3. 发射信号通知 UI 刷新（带上 file 对象和 storage_id）
	emit_signal("file_stored", file, storage_id)
	emit_signal("pending_files_updated", pending_files)
	
	print("[FileManager] 文件已成功存入介质: ", storage_id, " | 文件名: ", file.title)
	return true
	
## Archive cleanup called at the end of the week
func archive_weekly_files():
	archived_history.append_array(weekly_library)
	weekly_library.clear()
	print("All files for this week have been packaged and moved to the historical archive!")
