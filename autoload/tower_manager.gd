extends Node

var map_nodes: Dictionary = {} 
var current_node_id: String = "" 
var completed_nodes: Array = [] 
var current_seed: int = 0 

enum RoomType { BATTLE, ELITE, TREASURE, REST, BOSS }

const ROWS = 15
const MIN_COL = 1
const MAX_COL = 5 
const CENTER_COL = 3 # 顶层收束目标

func generate_tower_map(seed_val: int = 0) -> void:
	current_seed = randi() if seed_val == 0 else seed_val
	var rng = RandomNumberGenerator.new()
	rng.seed = current_seed
	
	map_nodes.clear()
	completed_nodes.clear()
	current_node_id = "start"
	
	# 1. 随机起点 (1~5个)
	var num_starts = rng.randi_range(1, 5)
	var start_cols = []
	for i in range(MIN_COL, MAX_COL + 1):
		start_cols.append(i)
	start_cols.shuffle()
	start_cols = start_cols.slice(0, num_starts)
	start_cols.sort()
	
	var active_cols = start_cols.duplicate()
	
	# 2. 游走生成
	for row in range(ROWS - 1):
		# 创建当前层节点
		for col in active_cols:
			create_node(row, col)
			
		var next_active_cols = []
		var last_target_col = -1 # 防交叉基准线
		
		# 从左到右遍历当前层，生成下一层
		for col in active_cols:
			var node_id = str(row) + "_" + str(col)
			
			# --- A. 计算基础方向 (拐弯惩罚) ---
			var base_dx = rng.randi_range(-1, 1)
			# 如果存在上次方向记录，并且这次方向相同，给一个反向的拉力
			if map_nodes[node_id].has("last_dx") and map_nodes[node_id]["last_dx"] == base_dx:
				if rng.randf() < 0.5: # 50% 概率被掰弯
					base_dx = clamp(base_dx + [-1, 1].pick_random(), -1, 1)
			
			# --- B. 区域控制与收束 ---
			var fork_chance = 0.0
			if row <= 4: # 低层：散开
				fork_chance = 0.8 - (row * 0.1) # 0.8 降到 0.4
			elif row <= 9: # 中段：交织
				fork_chance = 0.3
			else: # 高层：收拢
				fork_chance = 0.0
				
			# 高层强制向中心靠拢
			if row >= 10:
				if col < CENTER_COL: base_dx = 1
				elif col > CENTER_COL: base_dx = -1
				else: base_dx = 0
				
			# 计算目标列，并约束在边界内
			var target_col = clamp(col + base_dx, MIN_COL, MAX_COL)
			
			# ⚠️ 核心防交叉：目标列绝不能小于左侧节点产生的目标列
			if target_col < last_target_col:
				target_col = last_target_col
				
			# --- C. 生成连线与分叉 ---
			var targets = [target_col]
			
			# 如果满足概率，且没超出右边界，且防交叉允许，就产生分叉
			if rng.randf() < fork_chance and target_col < MAX_COL and target_col + 1 > last_target_col:
				targets.append(target_col + 1)
				
			for t in targets:
				var child_id = str(row + 1) + "_" + str(t)
				map_nodes[node_id]["children"].append(child_id)
				
				# 记录这次移动的方向，供下一层做拐弯惩罚
				if not map_nodes.has(child_id):
					map_nodes[child_id] = {
						"row": row + 1, "col": t, "type": RoomType.BATTLE, 
						"children": [], "last_dx": t - col
					}
				else:
					# 如果节点已存在（多条路汇合），把方向存一个平均值或者随机挑一个
					map_nodes[child_id]["last_dx"] = t - col
					
				if t not in next_active_cols:
					next_active_cols.append(t)
					
			# 更新基准线
			last_target_col = targets.back()
			
		active_cols = next_active_cols
		
	# 3. 收束到 Boss
	create_node(ROWS - 1, CENTER_COL)
	var boss_id = str(ROWS - 1) + "_" + str(CENTER_COL)
	
	for col in active_cols:
		var node_id = str(ROWS - 2) + "_" + str(col)
		if map_nodes.has(node_id):
			map_nodes[node_id]["children"].append(boss_id)
			
	# 4. 分配房间类型
	for node_id in map_nodes:
		var row = map_nodes[node_id]["row"]
		var room_type = RoomType.BATTLE
		
		if row == 0: room_type = RoomType.BATTLE
		elif row == ROWS - 1: room_type = RoomType.BOSS
		else:
			var r = rng.randf()
			if r < 0.15: room_type = RoomType.ELITE
			elif r < 0.35: room_type = RoomType.TREASURE
			elif r < 0.5: room_type = RoomType.REST
		map_nodes[node_id]["type"] = room_type

func create_node(row: int, col: int) -> void:
	var node_id = str(row) + "_" + str(col)
	if not map_nodes.has(node_id):
		map_nodes[node_id] = {
			"row": row, "col": col, "type": RoomType.BATTLE, "children": []
		}

func can_select_node(target_id: String) -> bool:
	if target_id in completed_nodes or target_id == current_node_id: return false
	if current_node_id == "start":
		if map_nodes.has(target_id) and map_nodes[target_id]["row"] == 0: return true
		return false
	if map_nodes.has(current_node_id):
		if target_id in map_nodes[current_node_id]["children"]: return true
	return false

func advance_node(target_id: String) -> void:
	current_node_id = target_id
	if target_id not in completed_nodes: completed_nodes.append(target_id)
