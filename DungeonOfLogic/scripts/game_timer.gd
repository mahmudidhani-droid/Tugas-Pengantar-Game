extends Node

signal time_updated(elapsed_seconds: int)

const MIN_COMPLETION_REWARD_COINS := 50
const MAX_COMPLETION_REWARD_COINS := 100
const FAST_COMPLETION_SECONDS := 60
const SLOW_COMPLETION_SECONDS := 300

var _active_run_id: String = ""
var _elapsed_msec: int = 0
var _last_tick_msec: int = 0
var _last_emitted_second: int = -1
var _running: bool = false
var _completion_ready: bool = false
var _completion_time_msec: int = 0
var _completion_reward_coins: int = 0
var _completion_reward_claimed: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_delta: float) -> void:
	if not _running:
		return
	_advance_clock()
	var elapsed_seconds := int(_elapsed_msec / 1000)
	if elapsed_seconds != _last_emitted_second:
		_last_emitted_second = elapsed_seconds
		time_updated.emit(elapsed_seconds)

func begin_for_scene(scene_path: String) -> void:
	var run_id := _get_run_id(scene_path)
	if run_id.is_empty():
		return
	if _running and _active_run_id == run_id:
		return
	_start_run(run_id)

func restart_for_scene(scene_path: String) -> void:
	var run_id := _get_run_id(scene_path)
	if run_id.is_empty():
		return
	_start_run(run_id)

func _start_run(run_id: String) -> void:
	_active_run_id = run_id
	if is_inside_tree():
		var save_manager := get_node_or_null("/root/SaveManager")
		if save_manager and save_manager.has_method("reset_run_crystal_rewards"):
			save_manager.reset_run_crystal_rewards()
	_elapsed_msec = 0
	_last_tick_msec = Time.get_ticks_msec()
	_last_emitted_second = -1
	_running = true
	_completion_ready = false
	_completion_time_msec = 0
	_completion_reward_coins = 0
	_completion_reward_claimed = false
	time_updated.emit(0)

func _get_run_id(scene_path: String) -> String:
	match scene_path:
		"res://scenes/level_01.tscn", "res://scenes/level_boss.tscn":
			return "level_1"
		"res://scenes/level_02.tscn", "res://scenes/level_boss_02.tscn":
			return "level_2"
		"res://scenes/level_03.tscn", "res://scenes/level_boss_03.tscn":
			return "level_3"
		"res://scenes/level_04.tscn", "res://scenes/level_boss_04.tscn":
			return "level_4"
		"res://scenes/level_05.tscn", "res://scenes/level_boss_05.tscn":
			return "level_5"
	return ""

func _advance_clock() -> void:
	var now := Time.get_ticks_msec()
	var delta_msec := maxi(0, now - _last_tick_msec)
	_last_tick_msec = now
	if not get_tree().paused:
		_elapsed_msec += delta_msec

func finish_run() -> void:
	if _completion_ready:
		return
	if _running:
		_advance_clock()
	_running = false
	_completion_ready = true
	_completion_time_msec = _elapsed_msec
	var completion_seconds := int(_completion_time_msec / 1000)
	_completion_reward_coins = calculate_completion_reward(completion_seconds)

func calculate_completion_reward(completion_seconds: int) -> int:
	if completion_seconds <= FAST_COMPLETION_SECONDS:
		return MAX_COMPLETION_REWARD_COINS
	if completion_seconds >= SLOW_COMPLETION_SECONDS:
		return MIN_COMPLETION_REWARD_COINS
	var progress := float(completion_seconds - FAST_COMPLETION_SECONDS) / float(SLOW_COMPLETION_SECONDS - FAST_COMPLETION_SECONDS)
	return int(roundi(float(MAX_COMPLETION_REWARD_COINS) - progress * float(MAX_COMPLETION_REWARD_COINS - MIN_COMPLETION_REWARD_COINS)))

func get_active_run_id() -> String:
	return _active_run_id

func stop_run() -> void:
	if _running:
		_advance_clock()
	_running = false

func get_elapsed_seconds() -> int:
	var elapsed := _completion_time_msec if _completion_ready else _elapsed_msec
	return int(elapsed / 1000)

func get_completion_reward_coins() -> int:
	return _completion_reward_coins if _completion_ready else 0

func claim_completion_reward() -> bool:
	if not _completion_ready or _completion_reward_claimed:
		return false
	_completion_reward_claimed = true
	return true

func format_time(total_seconds: int) -> String:
	var safe_seconds := maxi(0, total_seconds)
	var minutes := int(safe_seconds / 60)
	var seconds := safe_seconds % 60
	return "%02d:%02d" % [minutes, seconds]
