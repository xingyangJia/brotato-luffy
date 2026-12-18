extends Node

signal near_miss

const NEAR_RADIUS = 80.0

var _projectiles: Node2D
var _hurt_shape: CollisionShape2D
var _flights := {}
var _contacts := {}


func setup(projectiles: Node2D, hurt_shape: CollisionShape2D) -> void:
	_projectiles = projectiles
	_hurt_shape = hurt_shape


func note_contact(hitbox: Area2D) -> void:
	if not is_instance_valid(hitbox) or not _projectiles.is_a_parent_of(hitbox):
		return
	var projectile := hitbox.get_parent()
	_contacts[projectile.get_instance_id()] = true


func finish() -> void:
	set_physics_process(false)
	_flights.clear()
	_contacts.clear()


func _physics_process(_delta: float) -> void:
	if not RunData.strawhat_combat_active() or not is_instance_valid(_hurt_shape):
		return
	var active := {}
	_scan(_projectiles, _hurt_shape.global_position, _radius(_hurt_shape), active)
	_flights = active
	_contacts.clear()


func _scan(branch: Node, center: Vector2, player_radius: float, active: Dictionary) -> void:
	for projectile in branch.get_children():
		if not projectile is Node2D or not projectile.is_visible_in_tree() or projectile.is_queued_for_deletion():
			continue
		var shape := projectile.get_node_or_null("Hitbox/Collision") as CollisionShape2D
		if shape == null:
			_scan(projectile, center, player_radius, active)
		elif not shape.disabled and shape.shape != null:
			_track(projectile.get_instance_id(), shape.global_position - center, player_radius + _radius(shape), active)


func _track(id: int, offset: Vector2, collision_radius: float, active: Dictionary) -> void:
	var flight: Dictionary
	if _flights.has(id):
		flight = _flights[id]
	else:
		flight = {"offset": offset, "near": false, "blocked": false, "credited": false}
	if _contacts.has(id):
		flight.blocked = true
	if not flight.blocked and not flight.credited:
		var nearest := offset
		if flight.offset != offset:
			nearest = Geometry.get_closest_point_to_segment_2d(Vector2.ZERO, flight.offset, offset)
		var min_distance := nearest.length_squared()
		if min_distance <= collision_radius * collision_radius:
			flight.blocked = true
		elif min_distance <= NEAR_RADIUS * NEAR_RADIUS:
			flight.near = true
		if flight.near and not flight.blocked and offset.length_squared() > NEAR_RADIUS * NEAR_RADIUS:
			flight.credited = true
			emit_signal("near_miss")
	flight.offset = offset
	active[id] = flight


func _radius(collision: CollisionShape2D) -> float:
	var shape := collision.shape
	var radius := 24.0
	if shape is CircleShape2D:
		radius = shape.radius
	elif shape is RectangleShape2D:
		radius = shape.extents.length()
	elif shape is CapsuleShape2D:
		radius = shape.height * 0.5 + shape.radius
	var scale: Vector2 = collision.global_transform.get_scale().abs()
	return radius * max(scale.x, scale.y)
