class_name GameplayValueProfile
extends Resource

@export_group("Starting Resources")
@export var starting_credits: int = 1000

@export_group("Tower Costs")
@export var antivirus_cost: int = 100
@export var firewall_cost: int = 150
@export var ids_cost: int = 200

@export_group("Tower Health and Upgrades")
@export var tower_max_health: float = 100.0
@export var cpu_max_integrity: float = 100.0
@export var antivirus_level_2_upgrade_cost: int = 250
@export var antivirus_level_3_upgrade_cost: int = 350
@export var firewall_level_2_upgrade_cost: int = 150
@export var firewall_level_3_upgrade_cost: int = 200
@export var ids_level_2_upgrade_cost: int = 150
@export var ids_level_3_upgrade_cost: int = 250

@export_group("Wave Timing and Spawning")
@export var total_waves: int = 5
@export_range(1, 5, 1) var starting_wave: int = 1
@export var wave_durations: Array[float] = [
	30.0, 60.0, 90.0, 90.0, 120.0
]
@export_storage var development_wave_duration: float = 30.0
@export var spawn_start_delay: float = 2.0
@export var virus_initial_delay: float = 0.0
@export var virus_spawn_interval: float = 5.0
@export var worm_group_initial_delay: float = 2.0
@export var worm_group_interval: float = 10.0
@export var worm_group_count: int = 5
@export var worm_spawn_interval: float = 1.0
@export var trojan_initial_delay: float = 4.0
@export var trojan_spawn_interval: float = 15.0
@export var wave_spawn_speed_multiplier: float = 1.0

@export_group("Virus Defaults")
@export var virus_health: float = 100.0
@export var virus_speed: float = 2.0
@export var virus_cpu_damage: float = 10.0
@export var virus_infection_damage: float = 5.0
@export var virus_infection_radius: float = 5.0
@export var virus_reward: int = 10

@export_group("Worm Defaults")
@export var worm_health: float = 50.0
@export var worm_speed: float = 4.0
@export var worm_cpu_damage: float = 5.0
@export var worm_reward: int = 5
@export var worm_hitbox_scale: float = 5.0

@export_group("Trojan Defaults")
@export var trojan_health: float = 300.0
@export var trojan_speed: float = 1.5
@export var trojan_cpu_damage: float = 20.0
@export var trojan_reward: int = 20
@export var trojan_detection_duration: float = 5.0
@export var trojan_warning_pulse_period: float = 1.3
@export var trojan_warning_pulse_min_scale: float = 1.0
@export var trojan_warning_pulse_max_scale: float = 1.5

@export_group("Antivirus Tower Defaults")
@export var antivirus_level_1_damage: float = 25.0
@export var antivirus_level_2_damage: float = 50.0
@export var antivirus_level_1_range: float = 4.0
@export var antivirus_level_2_range: float = 5.0
@export var antivirus_level_3_range: float = 6.0
@export var antivirus_level_1_targets: int = 1
@export var antivirus_level_2_targets: int = 3
@export var antivirus_level_3_targets: int = 5
@export var antivirus_attack_interval: float = 1.0
@export var antivirus_projectile_speed: float = 50.0
@export var antivirus_level_1_model_size: float = 1.0
@export var antivirus_level_2_model_size: float = 1.0
@export var antivirus_level_3_model_size: float = 1.0

@export_group("Firewall Tower Defaults")
@export_subgroup("Blocking Capacity per Barrier")
@export var firewall_level_1_capacity_per_barrier: int = 10
@export var firewall_level_2_capacity_per_barrier: int = 13
@export var firewall_level_3_capacity_per_barrier: int = 15
@export_subgroup("Slow Effect")
@export var firewall_level_1_slow_multiplier: float = 0.70
@export var firewall_level_2_slow_multiplier: float = 0.55
@export var firewall_level_3_slow_multiplier: float = 0.40
@export var firewall_slow_duration: float = 2.0
@export var firewall_barrier_max_health: float = 100.0
@export var firewall_barrier_damage_per_malware_per_second: float = 1.0
@export var firewall_tower_damage_per_barrier_break: float = 10.0
@export var firewall_barrier_regeneration_cooldown: float = 8.0
@export var firewall_barrier_effect_size: float = 1.0
@export var firewall_level_1_model_size: float = 2.0
@export var firewall_level_2_model_size: float = 3.0
@export var firewall_level_3_model_size: float = 4.0

@export_group("IDS Tower Defaults")
@export var ids_level_1_range: float = 5.0
@export var ids_level_2_range: float = 6.0
@export var ids_level_3_range: float = 7.0
@export var ids_level_1_scan_time: float = 5.0
@export var ids_level_2_scan_time: float = 3.0
@export var ids_level_3_scan_time: float = 2.0
@export var ids_level_1_max_trojans: int = 1
@export var ids_level_2_max_trojans: int = 3
@export var ids_level_3_max_trojans: int = 5
@export var ids_level_1_model_size: float = 18.0
@export var ids_level_2_model_size: float = 19.0
@export var ids_level_3_model_size: float = 20.0
@export var ids_radius_effect_refresh_interval: float = 0.1


static func for_node(node: Node) -> GameplayValueProfile:
	if not is_instance_valid(node):
		return null
	var config_owner := _find_gameplay_config_owner(node)
	if is_instance_valid(config_owner):
		return config_owner.call("get_gameplay_config") as GameplayValueProfile
	return null


static func _find_gameplay_config_owner(node: Node) -> Node:
	var current: Node = node
	while is_instance_valid(current):
		if current.has_method("get_gameplay_config"):
			return current
		current = current.get_parent()
	return null
