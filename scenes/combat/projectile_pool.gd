class_name ProjectilePool
extends Node

class ProjectileBucket:
	extends RefCounted
	var nodes: Array[Node] = []

var _free: Dictionary[String, ProjectileBucket] = {}
var _spawn_sequence := 0

func next_spawn_sequence() -> int:
	_spawn_sequence += 1
	return _spawn_sequence


func _ready() -> void:
	add_to_group("projectile_pool")

func get_debug_snapshot() -> Dictionary:
	var buckets := {}
	var parked := 0
	for key in _free:
		var count := 0
		for node in _free[key].nodes:
			if is_instance_valid(node):
				count += 1
		buckets[String(key).get_file()] = count
		parked += count
	var active := {"player": 0, "enemy": 0}
	for group in [&"player_Shot", &"enemy_Shot"]:
		for node in get_tree().get_nodes_in_group(group):
			if not node.get_meta("pooled", false):
				active["player" if group == &"player_Shot" else "enemy"] += 1
	return {"parked": parked, "buckets": buckets, "active": active}


func acquire(packed: PackedScene) -> Node:
	var key := packed.resource_path
	var bucket: ProjectileBucket = _free.get(key)
	var node: Node
	if bucket:
		while not bucket.nodes.is_empty():
			node = bucket.nodes.pop_back()
			if is_instance_valid(node):
				break
			node = null
	if node == null:
		node = packed.instantiate()
		node.set_meta("pool_key", key)
	else:
		if node.get_parent() == self:
			remove_child(node)
		node.set_meta("pooled", false)
		node.process_mode = Node.PROCESS_MODE_INHERIT
		node.set_process(true)
		node.set_physics_process(true)
		if node is CanvasItem:
			(node as CanvasItem).visible = true
		if node is Area2D:
			(node as Area2D).monitoring = true
			(node as Area2D).monitorable = true
		if node.has_method("prepare"):
			node.prepare()
	return node


func release(node: Node) -> void:
	if not is_instance_valid(node) or node.get_meta("pooled", false):
		return
	node.set_meta("pooled", true)
	if node.has_method("reset_hit_state"):
		node.reset_hit_state()
	node.set_process(false)
	node.set_physics_process(false)
	if node is CanvasItem:
		(node as CanvasItem).visible = false
	call_deferred("_park", weakref(node))


# Reparent after the physics callback so Area2D can leave the world safely.
func _park(reference: WeakRef) -> void:
	var node: Node = reference.get_ref()
	if not is_instance_valid(node):
		return
	if node is Area2D:
		(node as Area2D).monitoring = false
		(node as Area2D).monitorable = false
	var parent := node.get_parent()
	if parent and parent != self:
		parent.remove_child(node)
	if node.get_parent() != self:
		add_child(node)
	var key: String = node.get_meta("pool_key", node.scene_file_path)
	if not _free.has(key):
		_free[key] = ProjectileBucket.new()
	var bucket := _free[key]
	if not bucket.nodes.has(node):
		bucket.nodes.append(node)


static func _find_pool(node: Node) -> Node:
	if not node.is_inside_tree():
		return null
	var pools := node.get_tree().get_nodes_in_group("projectile_pool")
	var parent := node
	while parent:
		for pool in pools:
			if pool.get_parent() == parent:
				return pool
		parent = parent.get_parent()
	return null

static func spawn(packed: PackedScene, world_pos: Vector2, parent: Node) -> Node:
	var pool := _find_pool(parent)
	var node: Node
	if pool:
		node = pool.acquire(packed)
	else:
		node = packed.instantiate()
	if pool:
		node.set_meta("spawn_sequence", pool.next_spawn_sequence())
	parent.add_child(node)
	if node is Node2D:
		(node as Node2D).global_position = world_pos
		BloomLayer.mark(node)
	return node


static func despawn(node: Node) -> void:
	if not is_instance_valid(node) or node.get_meta("pooled", false):
		return
	var pool: Node = null
	if node.is_inside_tree():
		pool = _find_pool(node)
	if pool:
		pool.release(node)
	else:
		if node.has_method("reset_hit_state"):
			node.reset_hit_state()
		node.set_meta("pooled", true)
		node.call_deferred("queue_free")
