extends Node

# ================= 信号 =================
signal time_changed(day: int, hour: int, minute: int)
signal day_passed(day: int) # 每天结束的信号

# ================= 时间变量 =================
# 现实 1 秒 = 游戏 2 分钟
var time_scale: float = 2.0 
# 游戏总分钟数（从第 1 天 06:00 开始，即 360 分钟）
var total_minutes: float = 360.0 

var current_day: int = 1
var current_hour: int = 6
var current_minute: int = 0

# 用于累计现实时间，满 1 秒触发一次分钟更新
var _tick_accumulator: float = 0.0

# ================= 核心逻辑 =================
func _process(delta: float) -> void:
	# 累加时间
	total_minutes += delta * time_scale
	_tick_accumulator += delta * time_scale
	
	# 每过 1 游戏分钟，更新一次时间和信号
	if _tick_accumulator >= 1.0:
		_tick_accumulator = 0.0
		_update_time()

func _update_time() -> void:
	current_minute += 1
	if current_minute >= 60:
		current_minute = 0
		current_hour += 1
		
	if current_hour >= 24:
		current_hour = 0
		current_day += 1
		day_passed.emit(current_day) # ⚠️ 触发每天流逝，农场结算会用到
		
	time_changed.emit(current_day, current_hour, current_minute)

# ================= 辅助方法 =================
func is_daytime() -> bool:
	return current_hour >= 6 and current_hour < 18

func get_time_string() -> String:
	return "第 %d 天  %02d:%02d" % [current_day, current_hour, current_minute]
