class_name TargetArea
extends Area3D

## The parent [StaticBody3D], [RigidBody3D], etc. whose interact() this [Area3D] should forward to.
var targetable: Node3D

func interact() -> void:
	if is_instance_valid(targetable) and targetable.has_method("interact"):
		targetable.interact()
