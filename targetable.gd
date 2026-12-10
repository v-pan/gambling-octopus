extends StaticBody3D

enum InteractionType { None, Push, Grab }

@export var interaction_type: InteractionType = InteractionType.None
@export var target_layer: int = 3
@export var target_scale: float = 1.25

func interact() -> void:
	match interaction_type:
		InteractionType.Push:
			_push()
		InteractionType.Grab:
			pass


func _push() -> void:
	print("pushed")



func _build_target_area() -> void:
	var source_collider: CollisionShape3D = $CollisionShape3D
	
	if source_collider == null or source_collider.shape == null:
		push_error("No CollisionShape3D exists on the targetable.")
		return
	
	var targeting_area := TargetArea.new()
	targeting_area.name = "TargetingArea"
	targeting_area.collision_layer = 1 << (target_layer - 1)
	targeting_area.collision_mask = 0
	targeting_area.monitoring = false
	
	targeting_area.targetable = self
	
	var target_collider := CollisionShape3D.new()
	var shape_copy: Shape3D = source_collider.shape.duplicate()
	if shape_copy is SphereShape3D:
		shape_copy.radius *= target_scale
	elif shape_copy is BoxShape3D:
		shape_copy.size *= target_scale
	elif shape_copy is CylinderShape3D or shape_copy is CapsuleShape3D:
		shape_copy.radius *= target_scale
		shape_copy.height *= target_scale
	else:
		target_collider.scale = Vector3.ONE * target_scale
	
	target_collider.shape = shape_copy
	target_collider.position = source_collider.position
	
	targeting_area.set_meta("targetable", self)
	
	targeting_area.add_child(target_collider)
	add_child(targeting_area)


func _ready() -> void:
	_build_target_area()
