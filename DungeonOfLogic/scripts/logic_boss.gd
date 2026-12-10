extends CharacterBody2D

enum BossGate { NONE, AND, OR, XOR, NAND, AND_XOR }

@export var max_hp: int = 150
@export var move_speed: float = 55.0
@export var contact_damage: int = 15
@export_range(0.1, 10.0, 0.1) var attack_interval: float = 1.2
@export var shield_gate: BossGate = BossGate.XOR
@export var shield_color: Color = Color(0.35, 0.92, 1.0, 1.0)
@export var switch_a: Node2D
@export var switch_b: Node2D
@export var switch_c: Node2D

var current_hp: int = 150
var shield_active: bool = true
var is_defeated: bool = false
var attack_cooldown: float = 0.0
var hurt_cooldown: float = 0.0
var pulse_time: float = 0.0

var sprite: Sprite2D = null
var shield_visual: Node2D = null
var status_label: Label = null

func _ready() -> void:
	current_hp = max_hp
	sprite = get_node_or_null("Sprite2D") as Sprite2D
	shield_visual = get_node_or_null("ShieldVisual") as Node2D
	status_label = get_node_or_null("StatusLabel") as Label
	
	if not status_label:
		status_label = Label.new()
		status_label.name = "StatusLabel"
		status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(status_label)
		
	_align_status_label()
	
	# Otomatis deteksi 2 saklar di ruangan boss jika belum diisi di Inspector
	if (not switch_a or not switch_b) and get_parent():
		var found_switches: Array[Node2D] = []
		for child in get_parent().get_children():
			if child is Node2D and child != self:
				var is_switch_node: bool = ("Switch" in child.name) or ("is_active" in child) or ("is_on" in child)
				var is_other: bool = ("Door" in child.name) or ("Gate" in child.name) or ("Enemy" in child.name) or ("Boss" in child.name)
				if is_switch_node and not is_other:
					found_switches.append(child)
		found_switches.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
		if found_switches.size() >= 2:
			if not switch_a:
				switch_a = found_switches[0]
			if not switch_b:
				switch_b = found_switches[1]
				
	for input_switch in [switch_a, switch_b, switch_c]:
		if input_switch and input_switch.has_signal("state_changed") and not input_switch.is_connected("state_changed", _on_switch_changed):
			input_switch.connect("state_changed", _on_switch_changed)
		
	evaluate_shield()
	update_ui()
	queue_redraw()

func _get_boss_local_bounds() -> Rect2:
	if sprite and sprite.texture:
		var tex_size: Vector2 = sprite.region_rect.size if sprite.region_enabled else sprite.texture.get_size()
		if sprite.hframes > 1:
			tex_size.x /= float(sprite.hframes)
		if sprite.vframes > 1:
			tex_size.y /= float(sprite.vframes)
		var scaled_size: Vector2 = tex_size * sprite.scale
		var top_left: Vector2 = sprite.position + (sprite.offset * sprite.scale)
		if sprite.centered:
			top_left -= scaled_size * 0.5
		return Rect2(top_left, scaled_size)
	return Rect2(-18, -22, 36, 44)

func _align_status_label() -> void:
	if not status_label:
		return
	var bounds: Rect2 = _get_boss_local_bounds()
	var center: Vector2 = bounds.get_center()
	var shield_radius: float = max(bounds.size.x, bounds.size.y) * 0.56
	
	# Sesuaikan ukuran font agar tidak ikut membesar berlebihan jika node Boss di-scale
	var inv_scale: float = 1.0 / max(scale.x, 1.0)
	status_label.scale = Vector2(inv_scale, inv_scale)
	status_label.size = Vector2(260, 50)
	status_label.position = Vector2(center.x - (130.0 * inv_scale), center.y - shield_radius - (48.0 * inv_scale))

func _process(delta: float) -> void:
	if shield_active and not is_defeated:
		pulse_time += delta * 3.0
		queue_redraw()

func _draw() -> void:
	if shield_active and not is_defeated:
		var bounds: Rect2 = _get_boss_local_bounds()
		var center_pos: Vector2 = bounds.get_center()
		var base_radius: float = max(bounds.size.x, bounds.size.y) * 0.56
		var pulse_radius: float = base_radius + sin(pulse_time) * 1.5
		
		# Perisai energi biru proporsional tepat membungkus tubuh boss
		var fill_color := Color(shield_color.r, shield_color.g, shield_color.b, 0.22)
		var outline_color := Color(shield_color.r, shield_color.g, shield_color.b, 0.85)
		var inner_color := Color(shield_color.r, shield_color.g, shield_color.b, 0.35)
		draw_circle(center_pos, pulse_radius, fill_color)
		draw_arc(center_pos, pulse_radius, 0.0, TAU, 48, outline_color, 2.0)
		draw_arc(center_pos, pulse_radius - 3.0, 0.0, TAU, 48, inner_color, 1.0)

func _physics_process(delta: float) -> void:
	if is_defeated:
		return
		
	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if hurt_cooldown > 0.0:
		hurt_cooldown -= delta
		
	if shield_gate != BossGate.NONE and switch_a and switch_b:
		evaluate_shield()
		
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not player and get_parent():
		player = get_parent().get_node_or_null("Player") as Node2D
	if not player:
		return
		
	var dist: float = global_position.distance_to(player.global_position)
	if dist < 280.0 and dist > 28.0:
		var dir: Vector2 = (player.global_position - global_position).normalized()
		velocity = dir * move_speed
		move_and_slide()
		if dir.x != 0 and sprite:
			sprite.flip_h = dir.x < 0
	else:
		velocity = Vector2.ZERO
		
	if dist <= 50.0 and attack_cooldown <= 0.0:
		if player.has_method("take_damage"):
			player.take_damage(contact_damage)
			attack_cooldown = attack_interval

func _on_switch_changed(_state: bool) -> void:
	evaluate_shield()

func evaluate_shield() -> void:
	if shield_gate == BossGate.NONE or not switch_a or not switch_b or (shield_gate == BossGate.AND_XOR and not switch_c):
		if shield_active:
			shield_active = false
			update_ui()
			queue_redraw()
		return
		
	var a: bool = _get_switch_state(switch_a)
	var b: bool = _get_switch_state(switch_b)
	var solved: bool = false
	
	match shield_gate:
		BossGate.AND:
			solved = a and b
		BossGate.OR:
			solved = a or b
		BossGate.XOR:
			solved = a != b
		BossGate.NAND:
			solved = not (a and b)
		BossGate.AND_XOR:
			solved = (a and b) != _get_switch_state(switch_c)

	var new_shield_state: bool = not solved
	if shield_active != new_shield_state:
		shield_active = new_shield_state
		update_ui()
		queue_redraw()

func _get_switch_state(sw: Node2D) -> bool:
	if "is_active" in sw:
		return bool(sw.get("is_active"))
	if "is_on" in sw:
		return bool(sw.get("is_on"))
	if "state" in sw:
		return bool(sw.get("state"))
	for child in sw.find_children("*", "Label", true):
		var lbl := child as Label
		if lbl and ("1" in lbl.text or "ON" in lbl.text):
			return true
	return false

func take_damage(amount: int) -> void:
	if is_defeated or amount <= 0 or hurt_cooldown > 0.0:
		return
		
	hurt_cooldown = 0.25
		
	if shield_active:
		if status_label:
			status_label.text = "KEBAL! Pecahkan Saklar %s!" % _get_gate_name()
		await get_tree().create_timer(0.45).timeout
		update_ui()
		return
		
	current_hp = max(0, current_hp - amount)
	update_ui()
	
	if sprite:
		sprite.modulate = Color(1.0, 0.25, 0.25)
	await get_tree().create_timer(0.15).timeout
	if is_instance_valid(self) and sprite:
		sprite.modulate = Color(1.0, 1.0, 1.0)
		
	if current_hp <= 0 and not is_defeated:
		die()

func die() -> void:
	is_defeated = true
	shield_active = false
	queue_redraw()
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	
	if status_label:
		status_label.text = "BOSS DIKALAHKAN!"
		
	await get_tree().create_timer(0.6).timeout
	
	var current_path: String = ""
	if get_tree().current_scene:
		current_path = get_tree().current_scene.scene_file_path
		
	GameOverUI.trigger_victory(get_tree(), current_path)
	queue_free()

func _get_gate_name() -> String:
	match shield_gate:
		BossGate.AND: return "AND"
		BossGate.OR: return "OR"
		BossGate.XOR: return "XOR"
		BossGate.NAND: return "NAND"
		BossGate.AND_XOR: return "(A AND B) XOR C"
	return ""

func update_ui() -> void:
	if shield_visual:
		shield_visual.visible = false
	if status_label:
		var gate_str: String = _get_gate_name()
		var shield_info: String = "[PERISAI %s: AKTIF]" % gate_str if shield_active else "[PERISAI BOSS: HANCUR!]"
		status_label.text = "%s\nHP: %d/%d" % [shield_info, current_hp, max_hp]
