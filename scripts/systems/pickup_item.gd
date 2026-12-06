extends StaticBody2D

# 这里的 @export 会在右侧检查器出现一个槽位，让你把刚才建的 ItemData 拖进去
@export var item_data: ItemData 
@export var amount: int = 1

# 玩家按空格时会调用这个方法（和 NPC 的 interact 一模一样）
func interact() -> void:
	if item_data == null:
		print("报错：这个物品没有设置 ItemData！")
		return
		
	# 1. 存入全局背包
	InventoryManager.add_item(item_data, amount)
	
	# 2. 播放拾取动画（暂时略过），然后让物品从地图上消失
	queue_free() 
