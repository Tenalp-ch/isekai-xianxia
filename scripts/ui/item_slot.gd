extends PanelContainer

# ⚠️ 你漏了这行：声明一个信号，点击时发出
signal slot_clicked(data: ItemData)

# 注意这里的路径加上了父节点的名字
@onready var icon: TextureRect = $CenterContainer/TextureRect
@onready var label: Label = $Label

# ⚠️ 你漏了这行：记住自己装的是什么物品
var my_data: ItemData 

func setup(data: ItemData, amount: int) -> void:
	my_data = data # 把传进来的数据存起来
	icon.texture = data.icon
	label.text = str(amount)
	tooltip_text = data.name + "\n" + data.id

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		print("格子被点击了！") 
		slot_clicked.emit(my_data)
