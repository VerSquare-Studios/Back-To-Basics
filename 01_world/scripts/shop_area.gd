extends Area2D

# Area interaksi shop: aktif hanya saat player berada di area layer Shop.


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	pass


@onready var prompt_label: Label = get_node_or_null("PromptLabel") as Label


func _on_body_entered(body: Node2D) -> void:
	if not _is_player(body):
		return
	if prompt_label != null:
		prompt_label.visible = true
	var shop: Node = get_tree().get_first_node_in_group("Shop")
	if shop != null and shop.has_method("enter_shop_area"):
		shop.call("enter_shop_area")
	pass


func _on_body_exited(body: Node2D) -> void:
	if not _is_player(body):
		return
	if prompt_label != null:
		prompt_label.visible = false
	var shop: Node = get_tree().get_first_node_in_group("Shop")
	if shop != null and shop.has_method("exit_shop_area"):
		shop.call("exit_shop_area")
	pass


func _is_player(body: Node2D) -> bool:
	# Cek group atau nama node player.
	return body != null and (body.is_in_group("Player") or body.name == "Player")
