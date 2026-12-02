extends Area2D

@export_file("*.tscn") var target_scene: String = "res://scenes/level_boss.tscn"
@export var require_equipment: bool = true

func interact() -> Error:
	var player := get_tree().get_first_node_in_group("player") as Player
	if not player or player.is_knocked_out:
		return ERR_UNAVAILABLE

	if require_equipment and not player.has_boss_chip():
		player.notify("PORTAL TERKUNCI", "Kamu membutuhkan [Chip NAND] dari monster penjaga sebelum bisa masuk ke Ruangan Boss!")
		return ERR_UNAUTHORIZED

	var error := get_tree().change_scene_to_file(target_scene)
	if error == OK and require_equipment:
		player.consume_boss_chip()
	return error
