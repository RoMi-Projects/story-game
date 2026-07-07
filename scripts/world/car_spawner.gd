extends Node2D
class_name CarSpawner
## Feeds the road with cars. At random gaps it drops a car into one of the two
## opposing lanes — the top lane runs left-to-right, the bottom lane
## right-to-left — starting just off the matching edge so it drives on-screen. The
## pacing and the lane coin-flip live in `RoadTraffic` so they stay unit-testable.

const CAR_SCENE := preload("res://scenes/world/car.tscn")
const SPAWN_MARGIN := 24.0
const ROAD_WIDTH := 320.0

@export var top_lane_y := 64.0
@export var bottom_lane_y := 96.0
@export var min_speed := 70.0
@export var max_speed := 110.0

var _rng := RandomNumberGenerator.new()
var _time_to_next := 0.0


func _ready() -> void:
	_rng.randomize()
	_time_to_next = RoadTraffic.next_gap(_rng)


func _process(delta: float) -> void:
	_time_to_next -= delta
	if _time_to_next > 0.0:
		return
	_spawn_car()
	_time_to_next = RoadTraffic.next_gap(_rng)


func _spawn_car() -> void:
	var rightbound := RoadTraffic.goes_right(_rng)
	var car := CAR_SCENE.instantiate()
	car.direction = 1 if rightbound else -1
	car.speed = _rng.randf_range(min_speed, max_speed)
	get_parent().add_child(car)
	var lane_y := top_lane_y if rightbound else bottom_lane_y
	var start_x := -SPAWN_MARGIN if rightbound else ROAD_WIDTH + SPAWN_MARGIN
	car.global_position = Vector2(start_x, lane_y)
