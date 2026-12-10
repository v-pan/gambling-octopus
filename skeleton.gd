extends Node3D

@export var stiffness: float = 80.0
@export var damping: float = 10.0
@export var max_force: float = 400.0

@export var joint_bias: float = 10.0
@export var swing_span: float = 0.0
@export var twist_span: float = 0.0

var sim = PhysicalBoneSimulator3D.new()
var tip_bone: PhysicalBone3D

func generate_tentacle_skeleton(segment_count: int, bone_length: float):
	var skeleton = Skeleton3D.new()
	add_child(skeleton)
	
	for i in range(segment_count):
		var segment_name = "Segment%d" % i

		skeleton.add_bone(segment_name)
		if i > 0:
			skeleton.set_bone_parent(i, i-1)
		# set rest pose (downward)
		var bone_offset := Vector3(0, -bone_length, 0)
		var tilt := Basis().rotated(Vector3.RIGHT, deg_to_rad(90))
		skeleton.set_bone_rest(i, Transform3D(tilt, bone_offset))
	
	skeleton.reset_bone_poses()
	skeleton.force_update_all_bone_transforms()
	skeleton.add_child(sim)
	
	for i in range(segment_count):
		var segment_name = "Segment%d" % i
		var height = bone_length
		var radius = 0.1

		var physical_bone: PhysicalBone3D = PhysicalBone3D.new()
		physical_bone.bone_name = segment_name
		physical_bone.transform = (
			sim.global_transform.affine_inverse()
			* skeleton.global_transform
			* skeleton.get_bone_global_rest(i)
		)
		
		# add wriggle script
		physical_bone.set_script(load("res://writhing.gd"))
		
		# collider
		var collider = CollisionShape3D.new()
		var shape = CapsuleShape3D.new()
		shape.height = height
		shape.radius = radius
		collider.shape = shape
		collider.position = Vector3(0, -height * 0.25, 0)
		physical_bone.add_child(collider)

		# debug visuals
		var mesh_instance = MeshInstance3D.new()
		var capsule = CapsuleMesh.new()
		capsule.height = height
		capsule.radius = radius
		mesh_instance.mesh = capsule
		mesh_instance.position = Vector3(0, -height * 0.25, 0)
		physical_bone.add_child(mesh_instance)
		var marker := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.1
		sphere.height = 0.2
		marker.mesh = sphere
		marker.material_override = StandardMaterial3D.new()
		marker.material_override.albedo_color = Color.RED
		physical_bone.add_child(marker)
		
		# set joint type
		physical_bone.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
		#var joint_rid = physical_bone.get_rid()
		#PhysicsServer3D.cone_twist_joint_set_param(joint_rid, PhysicsServer3D.CONE_TWIST_JOINT_BIAS, joint_bias)
		#PhysicsServer3D.cone_twist_joint_set_param(joint_rid, PhysicsServer3D.CONE_TWIST_JOINT_SWING_SPAN, swing_span)
		#PhysicsServer3D.cone_twist_joint_set_param(joint_rid, PhysicsServer3D.CONE_TWIST_JOINT_TWIST_SPAN, twist_span)
		
		# add to sim
		sim.add_child(physical_bone)
		
	# anchor the root bone
	var root_bone: PhysicalBone3D = sim.get_child(0)
	var anchor = StaticBody3D.new()
	add_child(anchor)
	anchor.global_position = root_bone.global_position
	var pin = PinJoint3D.new()
	add_child(pin)
	pin.global_position = root_bone.global_position
	pin.node_a = anchor.get_path()
	pin.node_b = root_bone.get_path()
	
	# start the sim
	await get_tree().physics_frame
	sim.physical_bones_start_simulation()
			

func get_mouse_world_target():
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null

	var distance := 5.0
	var plane_normal := camera.global_transform.basis.z # camera faces to -z
	var plane_point := camera.global_position - plane_normal * distance  # distance in front
	var target_plane := Plane(plane_normal, plane_normal.dot(plane_point))

	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)
	var hit = target_plane.intersects_ray(ray_origin, ray_dir)
	return hit  # null if the ray is parallel to the plane


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	rotation_degrees = Vector3(0, 90, 0)
	
	generate_tentacle_skeleton(5, 1.0)
	tip_bone = sim.get_child(sim.get_child_count() - 1)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var target = get_mouse_world_target()
	if target == null or not tip_bone:
		return
	
	var displacement = target - tip_bone.global_position
	var spring_force = displacement * stiffness
	var damping_force = -tip_bone.linear_velocity * damping
	
	var total_force = (spring_force + damping_force).limit_length(max_force)
	
	PhysicsServer3D.body_apply_central_force(tip_bone.get_rid(), total_force)
