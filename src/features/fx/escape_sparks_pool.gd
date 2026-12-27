class_name EscapeSparksPool
extends Node2D

const POOL_SIZE: int = 8
const PARTICLE_AMOUNT: int = 12
const PARTICLE_LIFETIME: float = 0.35

var _initialized: bool = false
var _pool: Array[CPUParticles2D] = []
var _cursor: int = 0


func _ready() -> void:
	_ensure_initialized()


func burst_at(world_pos: Vector2, color: Color, reduced_motion: bool = false) -> void:
	_ensure_initialized()
	if reduced_motion or _pool.is_empty():
		return

	var particles: CPUParticles2D = _pool[_cursor]
	_cursor = (_cursor + 1) % _pool.size()

	if is_inside_tree():
		particles.global_position = world_pos
	else:
		particles.position = world_pos

	particles.color = color
	particles.restart()


func get_pool_size() -> int:
	_ensure_initialized()
	return _pool.size()


func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true

	for _i: int in range(POOL_SIZE):
		var particles: CPUParticles2D = CPUParticles2D.new()
		particles.one_shot = true
		particles.explosiveness = 1.0
		particles.amount = PARTICLE_AMOUNT
		particles.lifetime = PARTICLE_LIFETIME
		particles.emitting = false
		particles.spread = 180.0
		particles.initial_velocity_min = 60.0
		particles.initial_velocity_max = 150.0
		particles.gravity = Vector2(0.0, 120.0)
		particles.scale_amount_min = 2.5
		particles.scale_amount_max = 5.0
		add_child(particles)
		_pool.append(particles)
