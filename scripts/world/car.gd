extends Area2D
class_name Car
## A car that drives straight across the road. Like the mouse and the ghost it
## carries no physics body — it only *detects* the player — so it slides over the
## fence line and off both edges. Touching the player takes the shared defeat
## route: the whole trash bag spills and the player wakes up at home, where Desi
## scolds them about watching the road.

const SKINS := [
	preload("res://assets/car_red.png"),
	preload("res://assets/car_blue.png"),
]
const ROAD_WIDTH := 320.0
const OFFSCREEN_MARGIN := 40.0

@export var speed := 90.0
# +1 drives left-to-right, -1 drives right-to-left.
@export var direction := 1

@onready var _sprite: Sprite2D = $Sprite

var _hit := false


func _ready() -> void:
	_sprite.texture = SKINS[randi() % SKINS.size()]
	_sprite.flip_h = direction < 0
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	global_position.x += direction * speed * delta
	if _has_left_the_road():
		queue_free()


func _has_left_the_road() -> bool:
	return global_position.x < -OFFSCREEN_MARGIN or global_position.x > ROAD_WIDTH + OFFSCREEN_MARGIN


func _on_body_entered(body: Node2D) -> void:
	if _hit or not body.is_in_group("player"):
		return
	_hit = true
	QuestManager.spill_bag()
	GameState.send_home("car")
