extends AnimatableBody3D

@export var move_axis := Vector3(1.0, 0.0, 0.0)
@export var move_distance := 2.0
@export var move_speed := 1.0
@export var phase_offset := 0.0

var _origin: Vector3
var _time: float


func _ready() -> void:
	sync_to_physics = true
	_origin = global_position
	_time = phase_offset


func _physics_process(delta: float) -> void:
	_time += delta * move_speed
	global_position = _origin + move_axis * sin(_time) * move_distance
