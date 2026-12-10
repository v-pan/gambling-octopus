extends StaticBody3D

enum InteractionType { None, Push, Grab }

@export var interaction_type: InteractionType = InteractionType.None

func interact() -> void:
	match interaction_type:
		InteractionType.Push:
			_push()
		InteractionType.Grab:
			pass

func _push() -> void:
	print("pushed")
