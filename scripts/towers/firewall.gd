## Blocks and slows malware with independently managed directional barriers.
class_name Firewall
extends "res://scripts/towers/base_tower.gd"

const BARRIER_SIDES: Array[String] = ["Front", "Back", "Left", "Right"]

var level_1_model_size: float = 2.0
var level_2_model_size: float = 3.0
var level_3_model_size: float = 4.0
var barrier_max_health: float = 100.0
var barrier_damage_per_malware_per_second: float = 1.0
var tower_damage_per_barrier_break: float = 10.0
var barrier_regeneration_cooldown: float = 8.0
var barrier_effect_size: float = 1.0

@export_category("Debug")
## Enables detailed Firewall barrier messages in the output log.
@export var debug_logging: bool = false

@onready var firewall_model: Node3D = get_node_or_null("firewall") as Node3D
@onready var barrier_area: Area3D = get_node_or_null("Area3D") as Area3D
@onready var slow_effect: Node3D = get_node_or_null(
	"Area3D/SlowRadius/FirewallEffect"
) as Node3D

var level_1_capacity: int = 10
var level_2_capacity: int = 13
var level_3_capacity: int = 15
var level_1_slow_multiplier: float = 0.70
var level_2_slow_multiplier: float = 0.55
var level_3_slow_multiplier: float = 0.40
var slow_effect_duration: float = 2.0

var _barrier_shapes: Dictionary = {}
var _barrier_effects: Dictionary = {}
var _barrier_effect_active: Dictionary = {}
var _barrier_shape_overlaps: Dictionary = {}
var _barrier_queues: Dictionary = {}
var _barrier_health: Dictionary = {}
var _barrier_regeneration_timers: Dictionary = {}
var _barrier_is_down: Dictionary = {}
var _malware_barrier: Dictionary = {}
var _paired_shape_locks: Dictionary = {}
var _slow_overlaps: Dictionary = {}
var _barrier_particle_materials: Dictionary = {}
var _barrier_base_particle_scales: Dictionary = {}


func _ready() -> void:
	var values := GameplayValueProfile.for_node(self)
	if is_instance_valid(values):
		level_1_capacity = values.firewall_level_1_capacity_per_barrier
		level_2_capacity = values.firewall_level_2_capacity_per_barrier
		level_3_capacity = values.firewall_level_3_capacity_per_barrier
		level_1_slow_multiplier = values.firewall_level_1_slow_multiplier
		level_2_slow_multiplier = values.firewall_level_2_slow_multiplier
		level_3_slow_multiplier = values.firewall_level_3_slow_multiplier
		slow_effect_duration = values.firewall_slow_duration
		barrier_max_health = values.firewall_barrier_max_health
		barrier_damage_per_malware_per_second = values.firewall_barrier_damage_per_malware_per_second
		tower_damage_per_barrier_break = values.firewall_tower_damage_per_barrier_break
		barrier_regeneration_cooldown = values.firewall_barrier_regeneration_cooldown
		barrier_effect_size = values.firewall_barrier_effect_size
		level_1_model_size = values.firewall_level_1_model_size
		level_2_model_size = values.firewall_level_2_model_size
		level_3_model_size = values.firewall_level_3_model_size
		level_2_upgrade_cost = values.firewall_level_2_upgrade_cost
		level_3_upgrade_cost = values.firewall_level_3_upgrade_cost
	super._ready()
	_setup_barriers()
	tower_upgraded.connect(_apply_level_visuals)
	_apply_level_visuals()
	_connect_wave_manager()


func _connect_wave_manager() -> void:
	var scene := get_tree().current_scene
	if not is_instance_valid(scene):
		return
	var wave_manager := scene.get_node_or_null("WaveManager")
	if not is_instance_valid(wave_manager) or not wave_manager.has_signal("wave_started"):
		return
	var wave_started_callable := Callable(self, "_on_wave_started")
	if not wave_manager.is_connected("wave_started", wave_started_callable):
		wave_manager.connect("wave_started", wave_started_callable)


func _on_wave_started(_wave_number: int) -> void:
	for side in BARRIER_SIDES:
		_paired_shape_locks[side] = {}
		_barrier_shape_overlaps[side] = {}
		if not is_barrier_down(side) and not is_destroyed:
			_set_side_colliders_enabled(side, true)
		_update_barrier_effects(side)


func _process(delta: float) -> void:
	if is_destroyed:
		return
	_prune_overlaps()
	_update_slow_effects()
	_update_barrier_overload(delta)
	_update_barrier_regeneration(delta)


func _setup_barriers() -> void:
	if not is_instance_valid(barrier_area):
		push_warning("Firewall is missing its barrier Area3D.")
		return
	barrier_area.monitoring = true
	var entered_callable := Callable(self, "_on_area_shape_entered")
	var exited_callable := Callable(self, "_on_area_shape_exited")
	if not barrier_area.area_shape_entered.is_connected(entered_callable):
		barrier_area.area_shape_entered.connect(entered_callable)
	if not barrier_area.area_shape_exited.is_connected(exited_callable):
		barrier_area.area_shape_exited.connect(exited_callable)

	for side in BARRIER_SIDES:
		_barrier_shapes[side] = []
		_barrier_effects[side] = {}
		_barrier_effect_active[side] = {}
		_barrier_shape_overlaps[side] = {}
		_barrier_queues[side] = []
		_barrier_health[side] = barrier_max_health
		_barrier_regeneration_timers[side] = 0.0
		_barrier_is_down[side] = false
		_paired_shape_locks[side] = {}

	for child in barrier_area.get_children():
		if not child is CollisionShape3D:
			continue
		var collision := child as CollisionShape3D
		if collision.name == "SlowRadius":
			collision.disabled = false
			continue
		var side := _side_for_shape_name(str(collision.name))
		if side.is_empty():
			continue
		var side_shapes: Array = _barrier_shapes[side]
		side_shapes.append(collision)
		_barrier_shapes[side] = side_shapes
		var shape_effect := collision.get_node_or_null("Barrier Effect") as Node3D
		if is_instance_valid(shape_effect):
			shape_effect.hide()
			_barrier_effects[side][str(collision.name)] = shape_effect
			_barrier_effect_active[side][str(collision.name)] = false
			_setup_barrier_particle_material(side, str(collision.name), shape_effect)
			_set_barrier_effect_active(side, str(collision.name), false)
		else:
			push_warning("Firewall collision is missing its Barrier Effect: %s" % collision.name)
		collision.disabled = false

	for side in BARRIER_SIDES:
		var side_shapes: Array = _barrier_shapes[side]
		if side_shapes.size() != 2:
			push_warning("Firewall side %s should have two paired barrier colliders; found %d." % [
				side, side_shapes.size()
			])

	if is_instance_valid(slow_effect):
		slow_effect.hide()


func _setup_barrier_particle_material(_side: String, shape_name: String, effect: Node3D) -> void:
	var particles := effect.get_node_or_null("vfx_SciFi_Barrier_tut") as GPUParticles3D
	if not is_instance_valid(particles):
		return
	var source_material := particles.process_material as ParticleProcessMaterial
	if not is_instance_valid(source_material):
		return
	var unique_material := source_material.duplicate() as ParticleProcessMaterial
	if not is_instance_valid(unique_material):
		return
	particles.process_material = unique_material
	_barrier_particle_materials[shape_name] = unique_material
	_barrier_base_particle_scales[shape_name] = Vector2(
		unique_material.scale_min,
		unique_material.scale_max
	)
	_apply_barrier_effect_size(shape_name)


func _on_area_shape_entered(
	_area_rid: RID,
	area: Area3D,
	area_shape_index: int,
	local_shape_index: int
) -> void:
	var malware := _get_malware_from_area(area)
	if not is_instance_valid(malware) or malware.is_dead:
		return
	var collision := _get_collision_for_shape(local_shape_index)
	if not is_instance_valid(collision):
		return
	var shape_name := str(collision.name)
	if shape_name == "SlowRadius":
		_slow_overlaps[area] = malware
		malware.apply_slow(self, get_current_slow_multiplier(), slow_effect_duration)
		_update_slow_effect_visibility()
		return

	var side := _side_for_shape_name(shape_name)
	if side.is_empty():
		return
	var pair_lock: Dictionary = _paired_shape_locks.get(side, {})
	if not pair_lock.is_empty() and str(pair_lock.get("partner", "")) == shape_name:
		return
	_track_barrier_overlap(side, shape_name, area, area_shape_index, true)
	if is_barrier_down(side):
		return
	_set_barrier_effect_active(side, shape_name, true)
	if _try_block_malware(malware, side):
		_lock_paired_shape(side, collision)
	_update_barrier_effects(side)


func _on_area_shape_exited(
	_area_rid: RID,
	area: Area3D,
	area_shape_index: int,
	local_shape_index: int
) -> void:
	var collision := _get_collision_for_shape(local_shape_index)
	if not is_instance_valid(collision):
		return
	var shape_name := str(collision.name)
	if shape_name == "SlowRadius":
		_slow_overlaps.erase(area)
		_update_slow_effect_visibility()
		return
	var side := _side_for_shape_name(shape_name)
	if side.is_empty():
		return
	_track_barrier_overlap(side, shape_name, area, area_shape_index, false)
	_update_barrier_effects(side)


func _get_collision_for_shape(local_shape_index: int) -> CollisionShape3D:
	if not is_instance_valid(barrier_area):
		return null
	var owner_id := barrier_area.shape_find_owner(local_shape_index)
	if owner_id < 0:
		return null
	var shape_owner := barrier_area.shape_owner_get_owner(owner_id)
	return shape_owner as CollisionShape3D


func _side_for_shape_name(shape_name: String) -> String:
	for side in BARRIER_SIDES:
		if shape_name.begins_with("Barrier" + side):
			return side
	return ""


func _track_barrier_overlap(
	side: String,
	shape_name: String,
	area: Area3D,
	area_shape_index: int,
	entered: bool
) -> void:
	var side_shapes: Dictionary = _barrier_shape_overlaps[side]
	var shape_overlaps: Dictionary = side_shapes.get(shape_name, {})
	var entered_shapes: Dictionary = shape_overlaps.get(area, {})
	if entered:
		entered_shapes[area_shape_index] = true
		shape_overlaps[area] = entered_shapes
	else:
		entered_shapes.erase(area_shape_index)
		if entered_shapes.is_empty():
			shape_overlaps.erase(area)
		else:
			shape_overlaps[area] = entered_shapes
	side_shapes[shape_name] = shape_overlaps
	_barrier_shape_overlaps[side] = side_shapes


func _get_malware_from_area(area: Area3D) -> BaseMalware:
	var current: Node = area
	while is_instance_valid(current):
		if current is BaseMalware:
			return current as BaseMalware
		current = current.get_parent()
	return null


func _try_block_malware(malware: BaseMalware, side: String) -> bool:
	if is_destroyed or is_barrier_down(side):
		return false
	if not malware.begin_blocking(self, side):
		return false
	var side_queue: Array = _barrier_queues[side]
	side_queue.append(malware)
	_barrier_queues[side] = side_queue
	_malware_barrier[malware] = side
	if debug_logging:
		print("FIREWALL BLOCKED | Tower: %s | Barrier: %s | Count: %d/%d | Malware: %s" % [
			name, side, side_queue.size(), get_current_capacity(), malware.name
		])
	return true


func _lock_paired_shape(side: String, entered_shape: CollisionShape3D) -> void:
	var current_lock: Dictionary = _paired_shape_locks.get(side, {})
	if not current_lock.is_empty():
		return
	var side_shapes: Array = _barrier_shapes.get(side, [])
	for shape_variant in side_shapes:
		var shape := shape_variant as CollisionShape3D
		if shape == entered_shape or not is_instance_valid(shape):
			continue
		shape.set_deferred("disabled", true)
		_paired_shape_locks[side] = {
			"source": str(entered_shape.name),
			"partner": str(shape.name),
		}
		return


func _prune_overlaps() -> void:
	for side in BARRIER_SIDES:
		var side_shapes: Dictionary = _barrier_shape_overlaps[side]
		for shape_name_variant in side_shapes.keys():
			var shape_name := str(shape_name_variant)
			var shape_overlaps: Dictionary = side_shapes[shape_name]
			for area_variant in shape_overlaps.keys():
				var area := area_variant as Area3D
				var malware: BaseMalware = (
					_get_malware_from_area(area)
					if is_instance_valid(area)
					else null
				)
				if not is_instance_valid(malware) or malware.is_dead:
					shape_overlaps.erase(area_variant)
			if shape_overlaps.is_empty():
				side_shapes.erase(shape_name)
			else:
				side_shapes[shape_name] = shape_overlaps
		_barrier_shape_overlaps[side] = side_shapes
		_update_barrier_effects(side)

	for area_variant in _slow_overlaps.keys():
		var area := area_variant as Area3D
		var malware: BaseMalware = (
			_get_malware_from_area(area)
			if is_instance_valid(area)
			else null
		)
		if not is_instance_valid(malware) or malware.is_dead:
			_slow_overlaps.erase(area_variant)
	_update_slow_effect_visibility()


func _update_slow_effects() -> void:
	if _slow_overlaps.is_empty():
		return
	var multiplier := get_current_slow_multiplier()
	for malware_variant in _slow_overlaps.values():
		var malware := malware_variant as BaseMalware
		if is_instance_valid(malware) and not malware.is_dead:
			malware.apply_slow(self, multiplier, slow_effect_duration)


func _update_slow_effect_visibility() -> void:
	if is_instance_valid(slow_effect):
		slow_effect.visible = not _slow_overlaps.is_empty() and not is_destroyed


func _update_barrier_effects(side: String) -> void:
	var effects: Dictionary = _barrier_effects.get(side, {})
	var active_effects: Dictionary = _barrier_effect_active.get(side, {})
	var pair_lock: Dictionary = _paired_shape_locks.get(side, {})
	var side_down := is_barrier_down(side)
	for shape_name_variant in effects.keys():
		var shape_name := str(shape_name_variant)
		var effect := effects[shape_name] as Node3D
		if not is_instance_valid(effect):
			continue
		var paired_shape_disabled := str(pair_lock.get("partner", "")) == shape_name
		var collision := barrier_area.get_node_or_null(shape_name) as CollisionShape3D
		var collision_active := is_instance_valid(collision) and not collision.disabled
		effect.visible = (
			not is_destroyed
			and not side_down
			and collision_active
			and not paired_shape_disabled
			and bool(active_effects.get(shape_name, false))
		)


func _set_barrier_effect_active(side: String, shape_name: String, active: bool) -> void:
	var active_effects: Dictionary = _barrier_effect_active.get(side, {})
	if not active_effects.has(shape_name):
		return
	var was_active := bool(active_effects[shape_name])
	active_effects[shape_name] = active
	_barrier_effect_active[side] = active_effects
	var effects: Dictionary = _barrier_effects.get(side, {})
	var effect := effects.get(shape_name) as Node3D
	if not is_instance_valid(effect):
		return
	var particles := effect.get_node_or_null("vfx_SciFi_Barrier_tut") as GPUParticles3D
	if is_instance_valid(particles):
		if active and not was_active:
			particles.restart()
		particles.emitting = active


func _apply_barrier_effect_size(shape_name: String) -> void:
	var material := _barrier_particle_materials.get(shape_name) as ParticleProcessMaterial
	if not is_instance_valid(material):
		return
	var base_scales := Vector2(_barrier_base_particle_scales.get(shape_name, Vector2.ONE))
	material.scale_min = base_scales.x * barrier_effect_size
	material.scale_max = base_scales.y * barrier_effect_size


func _remove_from_side_queue(malware: BaseMalware, side: String) -> void:
	if side.is_empty() or not _barrier_queues.has(side):
		return
	var side_queue: Array = _barrier_queues[side]
	side_queue.erase(malware)
	_barrier_queues[side] = side_queue
	_update_barrier_effects(side)


## Removes the malware from its barrier queue and clears overlap ownership.
func on_malware_removed(malware: BaseMalware) -> void:
	if not _malware_barrier.has(malware):
		return
	var side := str(_malware_barrier[malware])
	_malware_barrier.erase(malware)
	_remove_from_side_queue(malware, side)
	var malware_area := malware.get_node_or_null("Area3D") as Area3D
	if not is_instance_valid(malware_area):
		return
	var side_shapes: Dictionary = _barrier_shape_overlaps[side]
	for shape_name_variant in side_shapes.keys():
		var shape_name := str(shape_name_variant)
		var shape_overlaps: Dictionary = side_shapes[shape_name]
		shape_overlaps.erase(malware_area)
		if shape_overlaps.is_empty():
			side_shapes.erase(shape_name)
		else:
			side_shapes[shape_name] = shape_overlaps
	_barrier_shape_overlaps[side] = side_shapes


func _release_side_malware(side: String) -> void:
	var side_queue: Array = _barrier_queues.get(side, []).duplicate()
	_barrier_queues[side] = []
	for malware_variant in side_queue:
		var malware := malware_variant as BaseMalware
		_malware_barrier.erase(malware_variant)
		if is_instance_valid(malware) and not malware.is_dead:
			malware.end_blocking(self, side)


func _release_all_blocked_malware() -> void:
	for side in BARRIER_SIDES:
		_release_side_malware(side)
	_malware_barrier.clear()
	for malware_variant in _slow_overlaps.values():
		var malware := malware_variant as BaseMalware
		if is_instance_valid(malware):
			malware.remove_slow(self)
	_slow_overlaps.clear()


func _exit_tree() -> void:
	_release_all_blocked_malware()


func _destroy_tower() -> void:
	if is_destroyed:
		return
	_release_all_blocked_malware()
	if is_instance_valid(slow_effect):
		slow_effect.hide()
	for side in BARRIER_SIDES:
		_set_side_colliders_enabled(side, false)
		_paired_shape_locks[side] = {}
		for shape_name_variant in _barrier_effect_active[side].keys():
			_set_barrier_effect_active(side, str(shape_name_variant), false)
		_update_barrier_effects(side)
	super._destroy_tower()


## Returns the maximum number of malware held by one barrier at this level.
func get_current_capacity() -> int:
	match tower_level:
		2: return level_2_capacity
		3: return level_3_capacity
		_: return level_1_capacity


## Returns the movement-speed multiplier applied by this Firewall level.
func get_current_slow_multiplier() -> float:
	match tower_level:
		2: return level_2_slow_multiplier
		3: return level_3_slow_multiplier
		_: return level_1_slow_multiplier


## Returns zero because barrier collision shapes define blocking range directly.
func get_current_range() -> float:
	return 0.0


## Returns the active SlowRadius shape's world-space radius, or zero if unavailable.
func get_slow_effect_radius() -> float:
	var radius_collision := get_node_or_null("Area3D/SlowRadius") as CollisionShape3D
	if not is_instance_valid(radius_collision) or radius_collision.disabled:
		return 0.0
	var cylinder := radius_collision.shape as CylinderShape3D
	if not is_instance_valid(cylinder):
		return 0.0
	var world_scale: Vector3 = radius_collision.global_transform.basis.get_scale()
	return cylinder.radius * maxf(absf(world_scale.x), absf(world_scale.z))


## Returns the role identifier used by shared tower systems.
func get_tower_role() -> String:
	return "CONTROL"


## Returns the concise player-facing description for this tower.
func get_tower_description() -> String:
	return "Slows nearby malware and blocks it at four independent barriers. Full barriers weaken until they break; each break damages the Firewall tower."


## Returns a display string for this level's per-barrier capacity and slow effect.
func get_level_effect() -> String:
	return "CAPACITY PER BARRIER: %d | SLOW: %d%%" % [
		get_current_capacity(),
		int(round((1.0 - get_current_slow_multiplier()) * 100.0))
	]


## Returns the number of malware currently held by [param side].
func get_barrier_blocked_count(side: String) -> int:
	if not _barrier_queues.has(side):
		return 0
	var side_queue: Array = _barrier_queues[side]
	return side_queue.size()


## Returns the largest current blocked count among the four barrier sides.
func get_max_barrier_blocked_count() -> int:
	var max_blocked_count := 0
	for side in BARRIER_SIDES:
		max_blocked_count = maxi(max_blocked_count, get_barrier_blocked_count(side))
	return max_blocked_count


## Returns current health for [param side]'s barrier.
func get_barrier_health(side: String) -> float:
	return float(_barrier_health.get(side, barrier_max_health))


## Returns [param side]'s barrier health as a normalized value between 0 and 1.
func get_barrier_health_percent(side: String) -> float:
	if barrier_max_health <= 0.0:
		return 0.0
	return clampf(get_barrier_health(side) / barrier_max_health, 0.0, 1.0)


## Returns whether [param side]'s barrier is destroyed or regenerating.
func is_barrier_down(side: String) -> bool:
	return bool(_barrier_is_down.get(side, false))


## Returns status text for the active barrier, or an empty string when none is active.
func get_barrier_status_text() -> String:
	var active_side := get_active_barrier_side()
	if active_side.is_empty():
		return ""
	return "BARRIER: %s | BLOCKED %d/%d" % [
		active_side.to_upper(),
		get_barrier_blocked_count(active_side),
		get_current_capacity()
	]


## Returns the first active barrier side that is not down.
func get_active_barrier_side() -> String:
	for side in BARRIER_SIDES:
		if is_barrier_down(side) or not _has_active_barrier_effect(side):
			continue
		return side
	return ""


## Returns all active barrier sides that are not down.
func get_active_barrier_sides() -> Array[String]:
	var active_sides: Array[String] = []
	for side in BARRIER_SIDES:
		if is_barrier_down(side) or not _has_active_barrier_effect(side):
			continue
		active_sides.append(side)
	return active_sides


func _has_active_barrier_effect(side: String) -> bool:
	var effects: Dictionary = _barrier_effects.get(side, {})
	for effect_variant in effects.values():
		var effect := effect_variant as Node3D
		if is_instance_valid(effect) and effect.visible:
			return true
	return false


func _update_barrier_overload(delta: float) -> void:
	for side in BARRIER_SIDES:
		if is_destroyed:
			return
		if is_barrier_down(side):
			continue
		var blocked_count := get_barrier_blocked_count(side)
		var overflow_count := blocked_count - get_current_capacity()
		if overflow_count <= 0:
			continue
		var damage := barrier_damage_per_malware_per_second * float(overflow_count) * delta
		var health := maxf(get_barrier_health(side) - damage, 0.0)
		_barrier_health[side] = health
		if health <= 0.0:
			_break_barrier(side)


func _break_barrier(side: String) -> void:
	if is_barrier_down(side) or is_destroyed:
		return
	_barrier_is_down[side] = true
	_barrier_health[side] = 0.0
	_barrier_regeneration_timers[side] = barrier_regeneration_cooldown
	_set_side_colliders_enabled(side, false)
	_barrier_shape_overlaps[side] = {}
	for shape_name_variant in _barrier_effect_active[side].keys():
		_set_barrier_effect_active(side, str(shape_name_variant), false)
	_release_side_malware(side)
	_update_barrier_effects(side)
	if debug_logging:
		print("FIREWALL BARRIER DESTROYED | Tower: %s | Side: %s | Tower damage: %.1f | Regenerates in %.1fs" % [
			name, side, tower_damage_per_barrier_break, barrier_regeneration_cooldown
		])
	if tower_damage_per_barrier_break > 0.0:
		take_damage(tower_damage_per_barrier_break)


func _update_barrier_regeneration(delta: float) -> void:
	if is_destroyed:
		return
	for side in BARRIER_SIDES:
		if not is_barrier_down(side):
			continue
		var time_left := maxf(float(_barrier_regeneration_timers[side]) - delta, 0.0)
		_barrier_regeneration_timers[side] = time_left
		if time_left > 0.0:
			continue
		_barrier_health[side] = barrier_max_health
		_barrier_is_down[side] = false
		_set_side_colliders_enabled(side, true)
		_update_barrier_effects(side)
		if debug_logging:
			print("FIREWALL BARRIER REGENERATED | Tower: %s | Side: %s" % [name, side])


func _set_side_colliders_enabled(side: String, enabled: bool) -> void:
	var side_shapes: Array = _barrier_shapes.get(side, [])
	var lock: Dictionary = _paired_shape_locks.get(side, {})
	var paired_shape_name := str(lock.get("partner", ""))
	for shape_variant in side_shapes:
		var shape := shape_variant as CollisionShape3D
		if is_instance_valid(shape):
			var shape_enabled := enabled and str(shape.name) != paired_shape_name
			shape.set_deferred("disabled", not shape_enabled)


func _apply_level_visuals() -> void:
	if not is_instance_valid(firewall_model):
		return
	var model_size := level_1_model_size
	match tower_level:
		2: model_size = level_2_model_size
		3: model_size = level_3_model_size
	firewall_model.scale = Vector3.ONE * model_size
