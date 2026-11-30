## Master Inspector resource that supplies balance and timing values to a level.
class_name GameplayValueProfile
extends Resource

@export_group("Starting Resources")
## Security Credits available when the level begins.
@export var starting_credits: int = 1000

@export_group("Tower Costs")
## Purchase price for a level 1 Antivirus tower.
@export var antivirus_cost: int = 100
## Purchase price for a level 1 Firewall tower.
@export var firewall_cost: int = 150
## Purchase price for a level 1 IDS tower.
@export var ids_cost: int = 200

@export_group("Tower Health and Upgrades")
## Maximum health assigned to tower instances.
@export var tower_max_health: float = 100.0
## Starting and maximum integrity assigned to the CPU.
@export var cpu_max_integrity: float = 100.0
## Upgrade price for Antivirus level 1 to level 2.
@export var antivirus_level_2_upgrade_cost: int = 250
## Upgrade price for Antivirus level 2 to level 3.
@export var antivirus_level_3_upgrade_cost: int = 350
## Upgrade price for Firewall level 1 to level 2.
@export var firewall_level_2_upgrade_cost: int = 150
## Upgrade price for Firewall level 2 to level 3.
@export var firewall_level_3_upgrade_cost: int = 200
## Upgrade price for IDS level 1 to level 2.
@export var ids_level_2_upgrade_cost: int = 150
## Upgrade price for IDS level 2 to level 3.
@export var ids_level_3_upgrade_cost: int = 250

@export_group("Wave Timing and Spawning")
## Number of waves the level contains.
@export var total_waves: int = 5
## Wave number to start when the level initializes.
@export_range(1, 5, 1) var starting_wave: int = 1
## Duration in seconds for each wave, in wave order.
@export var wave_durations: Array[float] = [
	30.0, 60.0, 90.0, 90.0, 120.0
]
## Development-mode duration stored with the profile for runtime selection.
@export_storage var development_wave_duration: float = 30.0
## Delay before the first spawn in each wave.
@export var spawn_start_delay: float = 2.0
## Additional delay before the first Virus spawn in a wave.
@export var virus_initial_delay: float = 0.0
## Seconds between Virus spawns.
@export var virus_spawn_interval: float = 5.0
## Additional delay before the first Worm group in a wave.
@export var worm_group_initial_delay: float = 2.0
## Seconds between Worm groups.
@export var worm_group_interval: float = 10.0
## Number of Worms created in each group.
@export var worm_group_count: int = 5
## Seconds between Worms in a group.
@export var worm_spawn_interval: float = 1.0
## Additional delay before the first Trojan spawn in a wave.
@export var trojan_initial_delay: float = 4.0
## Seconds between Trojan spawns.
@export var trojan_spawn_interval: float = 15.0
## Multiplier applied to configured malware spawn intervals.
@export var wave_spawn_speed_multiplier: float = 1.0

@export_group("Virus Defaults")
## Virus health points.
@export var virus_health: float = 100.0
## Virus movement speed along its route.
@export var virus_speed: float = 2.0
## CPU integrity damage when a Virus reaches the CPU.
@export var virus_cpu_damage: float = 10.0
## Damage applied to nearby towers when a Virus is defeated.
@export var virus_infection_damage: float = 5.0
## World-space radius of the Virus defeat effect.
@export var virus_infection_radius: float = 5.0
## Security Credits awarded for defeating a Virus.
@export var virus_reward: int = 10

@export_group("Worm Defaults")
## Worm health points.
@export var worm_health: float = 50.0
## Worm movement speed along its route.
@export var worm_speed: float = 4.0
## CPU integrity damage when a Worm reaches the CPU.
@export var worm_cpu_damage: float = 5.0
## Security Credits awarded for defeating a Worm.
@export var worm_reward: int = 5
## Uniform scale applied to the Worm hitbox.
@export var worm_hitbox_scale: float = 5.0

@export_group("Trojan Defaults")
## Trojan health points.
@export var trojan_health: float = 300.0
## Trojan movement speed along its route.
@export var trojan_speed: float = 1.5
## CPU integrity damage when a Trojan reaches the CPU.
@export var trojan_cpu_damage: float = 20.0
## Security Credits awarded for defeating a Trojan.
@export var trojan_reward: int = 20
## Seconds a Trojan remains detected after leaving all IDS detection ranges.
@export var trojan_detection_duration: float = 5.0
## Duration in seconds of one warning-marker pulse cycle.
@export var trojan_warning_pulse_period: float = 1.3
## Minimum scale of the Trojan warning marker during its pulse.
@export var trojan_warning_pulse_min_scale: float = 1.0
## Maximum scale of the Trojan warning marker during its pulse.
@export var trojan_warning_pulse_max_scale: float = 1.5

@export_group("Antivirus Tower Defaults")
## Damage dealt per attack by a level 1 Antivirus.
@export var antivirus_level_1_damage: float = 25.0
## Damage dealt per attack by a level 2 or level 3 Antivirus.
@export var antivirus_level_2_damage: float = 50.0
## Attack range of a level 1 Antivirus in world units.
@export var antivirus_level_1_range: float = 4.0
## Attack range of a level 2 Antivirus in world units.
@export var antivirus_level_2_range: float = 5.0
## Attack range of a level 3 Antivirus in world units.
@export var antivirus_level_3_range: float = 6.0
## Maximum simultaneous targets for a level 1 Antivirus.
@export var antivirus_level_1_targets: int = 1
## Maximum simultaneous targets for a level 2 Antivirus.
@export var antivirus_level_2_targets: int = 3
## Maximum simultaneous targets for a level 3 Antivirus.
@export var antivirus_level_3_targets: int = 5
## Minimum seconds between Antivirus attacks.
@export var antivirus_attack_interval: float = 1.0
## Projectile travel speed in world units per second.
@export var antivirus_projectile_speed: float = 50.0
## Model scale for a level 1 Antivirus.
@export var antivirus_level_1_model_size: float = 1.0
## Model scale for a level 2 Antivirus.
@export var antivirus_level_2_model_size: float = 1.0
## Model scale for a level 3 Antivirus.
@export var antivirus_level_3_model_size: float = 1.0

@export_group("Firewall Tower Defaults")
@export_subgroup("Blocking Capacity per Barrier")
## Maximum malware held by one barrier at Firewall level 1.
@export var firewall_level_1_capacity_per_barrier: int = 10
## Maximum malware held by one barrier at Firewall level 2.
@export var firewall_level_2_capacity_per_barrier: int = 13
## Maximum malware held by one barrier at Firewall level 3.
@export var firewall_level_3_capacity_per_barrier: int = 15
@export_subgroup("Slow Effect")
## Movement-speed multiplier applied by a level 1 Firewall.
@export var firewall_level_1_slow_multiplier: float = 0.70
## Movement-speed multiplier applied by a level 2 Firewall.
@export var firewall_level_2_slow_multiplier: float = 0.55
## Movement-speed multiplier applied by a level 3 Firewall.
@export var firewall_level_3_slow_multiplier: float = 0.40
## Duration in seconds of the Firewall slow effect.
@export var firewall_slow_duration: float = 2.0
## Maximum health of one Firewall barrier.
@export var firewall_barrier_max_health: float = 100.0
## Barrier health damage per second for each malware it blocks.
@export var firewall_barrier_damage_per_malware_per_second: float = 1.0
## Damage applied to the Firewall tower when a barrier breaks.
@export var firewall_tower_damage_per_barrier_break: float = 10.0
## Seconds before a broken Firewall barrier regenerates.
@export var firewall_barrier_regeneration_cooldown: float = 8.0
## Scale multiplier applied to the Firewall barrier effect.
@export var firewall_barrier_effect_size: float = 1.0
## Model scale for a level 1 Firewall.
@export var firewall_level_1_model_size: float = 2.0
## Model scale for a level 2 Firewall.
@export var firewall_level_2_model_size: float = 3.0
## Model scale for a level 3 Firewall.
@export var firewall_level_3_model_size: float = 4.0

@export_group("IDS Tower Defaults")
## Detection range of a level 1 IDS in world units.
@export var ids_level_1_range: float = 5.0
## Detection range of a level 2 IDS in world units.
@export var ids_level_2_range: float = 6.0
## Detection range of a level 3 IDS in world units.
@export var ids_level_3_range: float = 7.0
## Scan interval in seconds for a level 1 IDS.
@export var ids_level_1_scan_time: float = 5.0
## Scan interval in seconds for a level 2 IDS.
@export var ids_level_2_scan_time: float = 3.0
## Scan interval in seconds for a level 3 IDS.
@export var ids_level_3_scan_time: float = 2.0
## Maximum Trojans detected per scan by a level 1 IDS.
@export var ids_level_1_max_trojans: int = 1
## Maximum Trojans detected per scan by a level 2 IDS.
@export var ids_level_2_max_trojans: int = 3
## Maximum Trojans detected per scan by a level 3 IDS.
@export var ids_level_3_max_trojans: int = 5
## Model scale for a level 1 IDS.
@export var ids_level_1_model_size: float = 18.0
## Model scale for a level 2 IDS.
@export var ids_level_2_model_size: float = 19.0
## Model scale for a level 3 IDS.
@export var ids_level_3_model_size: float = 20.0
## Interval in seconds for refreshing the IDS range effect.
@export var ids_radius_effect_refresh_interval: float = 0.1


## Returns the nearest level-owned gameplay profile for [param node], if present.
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
