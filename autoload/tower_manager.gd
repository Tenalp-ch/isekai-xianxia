extends Node

# 定义地图的节点结构 (ID : 坐标)
var map_data = {
	"start": Vector2(300, 500),
	"node_1": Vector2(200, 350),
	"node_2": Vector2(400, 350),
	"node_3": Vector2(300, 200),
	"boss": Vector2(300, 50)
}

# 定义连接关系 (节点A -> 节点B)
var connections = [
	["start", "node_1"],
	["start", "node_2"],
	["node_1", "node_3"],
	["node_2", "node_3"],
	["node_3", "boss"]
]

var current_node_id: String = "start" # 当前所在的节点
var is_tower_active: bool = false # ⚠️ 新增：是否正在爬塔
var completed_nodes: Array = [] # 已经通关的节点列表

# 重置爬塔进度（进入新的地下城时调用）
func reset_progress() -> void:
	current_node_id = "start"
	completed_nodes.clear()

# 判断某个节点是不是可以点击 (与当前已完成节点相连)
func can_select_node(target_id: String) -> bool:
	# 如果已经通关了，不能再点
	if target_id in completed_nodes:
		return false
		
	# 如果是起点，且还没开始，可以点
	if current_node_id == "start" and target_id == "start":
		return true
		
	# 遍历所有连线，看目标节点是不是当前节点的合法后续
	for conn in connections:
		if conn[0] == current_node_id and conn[1] == target_id:
			return true
	return false

# 节点通关，推进进度
func advance_node(target_id: String) -> void:
	current_node_id = target_id
	if target_id not in completed_nodes:
		completed_nodes.append(target_id)
