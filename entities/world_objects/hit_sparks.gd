class_name HitSparks
extends CPUParticles2D

var _spark_color: Color = Color(0.95, 0.88, 0.45, 1.0)
var _particle_count: int = 8


func configure(spark_color: Color, particle_count: int = 8) -> void:
	_spark_color = spark_color
	_particle_count = maxi(1, particle_count)


func _ready() -> void:
	z_index = 20
	one_shot = true
	explosiveness = 0.9
	lifetime = 0.25
	amount = _particle_count
	direction = Vector2(0.0, -1.0)
	spread = 150.0
	initial_velocity_min = 24.0
	initial_velocity_max = 58.0
	gravity = Vector2(0.0, 110.0)
	scale_amount_min = 1.5
	scale_amount_max = 2.5
	color = _spark_color
	emitting = true

	get_tree().create_timer(lifetime + 0.1).timeout.connect(queue_free)
