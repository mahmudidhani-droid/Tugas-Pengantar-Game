extends Control

@export_file("*.tscn") var start_level_path: String = "res://scenes/level_01.tscn"

@onready var btn_start: Button = $BtnStart
@onready var btn_level: Button = $BtnLevel

func _ready() -> void:
	btn_start.grab_focus()

func _on_btn_start_pressed() -> void:
	start_level_path = get_node("/root/SaveManager").get_highest_unlocked_scene()
	if ResourceLoader.exists(start_level_path):
		Player.reset_progress()
		get_tree().change_scene_to_file(start_level_path)
	else:
		print("Scene level tujuan tidak ditemukan di path: ", start_level_path)

func _on_btn_level_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/level_selection.tscn")

func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/shop_ui.tscn")

func _on_inventory_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/inventory_menu.tscn")

func _on_hero_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/hero_menu.tscn")

func _on_btn_exit_pressed() -> void:
	get_tree().quit()
