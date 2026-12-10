extends PhysicalBone3D

@export var wave_frequency: float = 2.0
@export var wave_number: float = 5.0
@export var wave_amplitude: float = 100.0
@export var bone_radius: float = 0.5

var _time: float = 0.0

func _physics_process(delta: float) -> void:
	_time += delta


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var phase := wave_frequency - float(get_bone_id()) * wave_number # * _time
	var wave := sin(phase) * wave_amplitude
	if is_zero_approx(wave):
		return

	var skeleton := get_parent().get_parent() as Skeleton3D  # simulator's parent
	var lateral := skeleton.global_transform.basis.x
	#var lateral := Vector3.RIGHT
	
	# apply the force at the bone's end to produce torque
	var offset := -global_transform.basis.y * bone_radius * 2.0
	state.apply_force(lateral * wave, offset)
