extends Resource

class_name InvItem

# Data item dasar. `price` dipakai shop (beli/jual).
@export var name: String = ""
@export var texture: Texture2D
@export var price: int = 1
@export_enum("Common", "Rare", "Epic", "Legend") var rarity: String = "Common"
