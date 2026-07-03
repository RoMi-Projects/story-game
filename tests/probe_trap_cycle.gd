extends Node2D

func _ready() -> void:
	get_tree().root.add_child.call_deferred(
		preload("res://tests/probe_trap_cycle_monitor.gd").new())
	get_tree().change_scene_to_file.call_deferred("res://scenes/world/house.tscn")
