extends Node3D

@export var stiffness: float = 150.0
@export var damping: float = 10.0
@export var max_force: float = 800.0

@onready var sim: PhysicalBoneSimulator3D = $Armature/Skeleton3D/PhysicalBoneSimulator3D
var tip_bone: PhysicalBone3D

var _tentacle_rids: Array[RID] = []

var marker: MeshInstance3D

func _get_tentacle_rids() -> Array[RID]:
	print("exclude count: ", _tentacle_rids.size())
	if _tentacle_rids:
		return _tentacle_rids
	
	var rids: Array[RID] = []
	for child in sim.get_children():
		if child is PhysicalBone3D:
			rids.append(child.get_rid())
	
	_tentacle_rids = rids
	return _tentacle_rids

func get_mouse_world_target():
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null
	
	var mouse_pos = camera.get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)
	
	var max_distance: float = 500.0
	var query_end: Vector3 = ray_origin + ray_dir * max_distance
	var query := PhysicsRayQueryParameters3D.create(ray_origin, query_end, 1 << 2)
	query.collide_with_bodies = true
	query.exclude = _get_tentacle_rids()
	var interactable_hit := get_world_3d().direct_space_state.intersect_ray(query)

	if not interactable_hit.is_empty():
		print("interactable hit!")
		#print("collider=", interactable_hit.collider, " class=", interactable_hit.collider.get_class(), " position=", interactable_hit.position, " distance=", ray_origin.distance_to(interactable_hit.position))
		#interactable_hit.collider
		
		return interactable_hit.position

	# if there's no interactable, go for the default plane
	var distance := 4.0
	var plane_normal := camera.global_transform.basis.z # camera faces to -z
	var plane_point := camera.global_position - plane_normal * distance  # distance in front
	var target_plane := Plane(plane_normal, plane_normal.dot(plane_point))	
	var plane_hit = target_plane.intersects_ray(ray_origin, ray_dir)

	return plane_hit  # null if the ray is parallel to the plane


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	marker = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.1
	sphere.height = 0.2
	marker.mesh = sphere
	marker.material_override = StandardMaterial3D.new()
	marker.material_override.albedo_color = Color.RED
	marker.top_level = true
	get_tree().current_scene.add_child.call_deferred(marker)
	
	tip_bone = sim.get_child(sim.get_child_count() - 1)

	for child in sim.get_children():
		if child is PhysicalBone3D:
			child.set_script(load("res://writhing.gd"))
	
	await get_tree().physics_frame
	sim.physical_bones_start_simulation()
	
	var root_bone: PhysicalBone3D = sim.get_child(0)
	PhysicsServer3D.body_set_mode(root_bone.get_rid(), PhysicsServer3D.BODY_MODE_STATIC)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	var target = get_mouse_world_target()
	if target == null or not tip_bone:
		return
	
	marker.global_position = target
	
	var displacement = target - tip_bone.global_position
	var spring_force = displacement * stiffness
	var damping_force = -tip_bone.linear_velocity * damping
	
	var total_force = (spring_force + damping_force).limit_length(max_force)
	PhysicsServer3D.body_apply_central_force(tip_bone.get_rid(), total_force)
