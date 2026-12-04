extends Panel

@onready var item_visual: Sprite2D = $CenterContainer/Panel/Item_display
@onready var amount_label: Label = $CenterContainer/Panel/Label

func update(slot: InvSlot):
	if slot == null or slot.item == null or slot.item.texture == null:
		item_visual.visible = false
		amount_label.visible = false
	else:
		item_visual.visible = true
		item_visual.texture = slot.item.texture
		amount_label.visible = slot.amount > 0
		amount_label.text = str(slot.amount)
