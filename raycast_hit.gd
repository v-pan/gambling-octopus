class_name RayCastHit
extends RefCounted

enum Kind { NONE, TARGETABLE, PLANE }
var kind: Kind = Kind.NONE

var collider: Area3D = null
var position: Vector3 = Vector3.ZERO
var normal: Vector3 = Vector3.ZERO

static func none() -> RayCastHit:
	return RayCastHit.new()


## Construct a [RaycastHit] from the result of calling [method PhysicsDirectSpaceState3D.intersect_ray]
static func from_targetable_hit(hit: Dictionary) -> RayCastHit:
	if hit.is_empty():
		return none()

	var data := RayCastHit.new()
	data.kind = Kind.TARGETABLE
	var area := hit.collider as Area3D
	if area == null:
		return none()
	data.collider = area
	data.position = hit.position
	data.normal = hit.normal
	return data


static func from_plane_hit(position: Vector3) -> RayCastHit:
	var data := RayCastHit.new()
	data.kind = Kind.PLANE
	data.position = position
	return data


func is_valid() -> bool:
	return kind != Kind.NONE

func is_not_valid() -> bool:
	return !is_valid()
