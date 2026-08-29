extends Node

# --- 信号广播 ---
# 倒计时每秒更新触发 (剩余秒数, 总秒数)
signal time_updated(time_left: float, total_time: float)
# 天数推进时触发 (当前总天数, 当前第几周, 本周第几天)
signal day_changed(current_day: int, current_week: int, day_in_week: int)
# 周期结算时触发
signal week_ended(completed_week: int)

# --- 时间与日历配置 ---
const DAY_DURATION_SECONDS: float = 300.0  # 5 分钟 = 300 秒
const DAYS_PER_WEEK: int = 5                 # 每周 5 个工作日

var current_day: int = 1         # 累计总天数 (Day 1, Day 2...)
var current_week: int = 1        # 当前星期 (Week 1, Week 2...)
var day_in_week: int = 1         # 本周第几天 (1 ~ 5)
var time_left: float = DAY_DURATION_SECONDS

var is_timer_running: bool = false

func _ready():
	start_day_timer()

func _process(delta: float):
	if not is_timer_running:
		return
		
	time_left -= delta
	
	# 每帧广播当前剩余时间，用于界面进度条和平滑倒计时更新
	emit_signal("time_updated", time_left, DAY_DURATION_SECONDS)
	
	# 5 分钟倒计时结束，自动切天
	if time_left <= 0:
		advance_to_next_day()

## 启动/重置单日倒计时
func start_day_timer():
	time_left = DAY_DURATION_SECONDS
	is_timer_running = true

## 暂停倒计时（例如打开暂停菜单或进行结算时使用）
func pause_timer():
	is_timer_running = false

func resume_timer():
	is_timer_running = true

## 推进到下一天（自然时间结束 或 点击 Debug 按钮触发）
func advance_to_next_day():
	FileManager.apply_daily_file_decay()
	pause_timer()
	
	# 1. 生成当天 End of Day Report
	var _eod = FileManager.generate_end_of_day_report(current_day)
	print("--- End of Day %d Summary Generated ---" % current_day)
	
	# 2. 检查周结算
	if day_in_week >= DAYS_PER_WEEK:
		_handle_end_of_week()
		day_in_week = 1
		current_week += 1
	else:
		day_in_week += 1
		
	current_day += 1
	
	# 3. 呼叫 FileManager 生成新一天的 6 个文件
	FileManager.generate_daily_files(6, current_day)
	
	# 4. 广播天数变更信号
	emit_signal("day_changed", current_day, current_week, day_in_week)
	print(">>> Advanced to Day %d (Week %d, Day %d) <<<" % [current_day, current_week, day_in_week])
	
	# 5. 重新开始下一天的倒计时
	start_day_timer()

## 周末归档处理
func _handle_end_of_week():
	var _eow = FileManager.generate_end_of_week_report(current_week, current_day)
	FileManager.archive_weekly_files()
	emit_signal("week_ended", current_week)
	print("=== End of Week %d Archived ===" % current_week)
