extends Resource
class_name ItemData

@export var id: String = ""
@export var name: String = "物品名"
@export var icon: Texture2D
@export var max_stack: int = 99
@export var is_consumable: bool = false
@export var heal_amount: int = 0

# ⚠️ 新增：武器战斗属性
@export var damage: int = 0
@export var attack_cooldown: float = 1.5 # 每隔多少秒攻击一次
# ⚠️ 新增：护甲（抵挡伤害）和 是否为战利品
@export var armor: int = 0
@export var is_loot: bool = false # 打赢了这怪能不能掉这个装备
@export var grid_size: Vector2i = Vector2i(1, 1)
