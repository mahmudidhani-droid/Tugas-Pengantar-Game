extends Area2D

@export var npc_name: String = "Profesor Logic"

func _ready() -> void:
	if DisplayServer.is_touchscreen_available():
		var name_label: Label = $NameLabel
		name_label.text = npc_name
		name_label.position += Vector2(8.0, -8.0)

func interact() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if not player:
		return
		
	if player.has_boss_chip():
		player.notify(npc_name, "Kamu sudah mendapatkan Chip NAND dari penjaga. Gunakan portal untuk masuk ke Ruangan Boss!")
	else:
		player.notify(npc_name, "Tips Logika: Gerbang AND butuh kedua saklar ON (1 & 1). Sedangkan Perisai XOR monster di atas hanya hancur jika TEPAT SATU saklar menyala (1 & 0)!")
