## Displays wave previews, brief action messages, warning/ready notices, and malware rewards.
extends Control

## Emitted after a wave preview's notification sequence completes.
signal wave_preview_finished(wave_number: int)

## Scene node used for the incoming-malware warning.
@export var warning_label: Label
## Scene node used for the wave-ready message.
@export var ready_label: Label
## Scene node used to announce the current wave.
@export var wave_label: Label
## Optional fallback label for action messages.
@export var action_label: Label
## Scene node used to report Security Credits earned from malware defeat.
@export var malware_death_credits_label: Label
## Scene-authored labels available for queued tower/gameplay action messages.
@export var action_labels: Array[Label] = []
## Display duration in seconds for each short notification step.
@export_range(0.1, 10.0, 0.1) var notification_duration_seconds: float = 1.0

var _warning_tween: Tween
var _action_queue: Array[Dictionary] = []
var _action_queue_running: bool = false
var _reward_counts_by_type: Dictionary = {}
var _reward_total: int = 0
var _reward_generation: int = 0
var _action_templates: Dictionary = {}
var _warning_template: String = ""
var _wave_template: String = ""
var _reward_template: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	if is_instance_valid(warning_label):
		_warning_template = warning_label.text
	if is_instance_valid(wave_label):
		_wave_template = wave_label.text
	if is_instance_valid(malware_death_credits_label):
		_reward_template = malware_death_credits_label.text
	for label in action_labels:
		if is_instance_valid(label):
			_action_templates[label] = label.text
	for node_name in [
		"TowerDragInstructionLabel", "NotEnoughCreditsLabel", "NoAvailableSlotLabel",
		"SlotOccupiedLabel", "PurchaseCancelledLabel", "TowerPlacedLabel",
		"TowerRemovedLabel", "TowerDestroyedLabel", "TowerUpgradedLabel",
		"TowerMaxLevelLabel", "TowerManagerErrorLabel"
	]:
		var label := get_node_or_null(node_name) as Label
		if is_instance_valid(label):
			if not action_labels.has(label):
				action_labels.append(label)
			_action_templates[label] = label.text
	if is_instance_valid(warning_label):
		warning_label.hide()
	if is_instance_valid(ready_label):
		ready_label.hide()
	if is_instance_valid(wave_label):
		wave_label.hide()
	if is_instance_valid(action_label):
		action_label.hide()
	if is_instance_valid(malware_death_credits_label):
		malware_death_credits_label.hide()
	for label in action_labels:
		if is_instance_valid(label):
			label.hide()



## Shows wave, incoming-malware, and ready notices, then signals preview completion.
func show_wave_preview(wave_number: int, incoming_malware: String) -> void:
	if is_instance_valid(wave_label):
		wave_label.text = _wave_template.replace("{wave}", str(wave_number))
		wave_label.show()
	await get_tree().create_timer(notification_duration_seconds).timeout
	if not is_inside_tree():
		return
	if is_instance_valid(wave_label):
		wave_label.hide()
	if is_instance_valid(warning_label):
		warning_label.scale = Vector2.ONE
		warning_label.text = _warning_template.replace("{malware}", incoming_malware)
		warning_label.show()
		_start_warning_pulse()
	await get_tree().create_timer(notification_duration_seconds).timeout
	if not is_inside_tree():
		return
	if is_instance_valid(warning_label):
		_stop_warning_pulse()
		warning_label.hide()
	if is_instance_valid(ready_label):
		ready_label.show()
	await get_tree().create_timer(notification_duration_seconds).timeout
	if not is_inside_tree():
		return
	if is_instance_valid(ready_label):
		ready_label.hide()
	wave_preview_finished.emit(wave_number)


## Queues a short gameplay action message using the configured action labels.
func show_action(message: String) -> void:
	_action_queue.append({"message": message})
	if not _action_queue_running:
		_drain_action_queue()


## Shows accumulated Security Credits earned from defeated malware.
func show_malware_reward(amount: int, malware_type: String) -> void:
	if amount <= 0 or not is_instance_valid(malware_death_credits_label):
		return
	_reward_total += amount
	_reward_counts_by_type[malware_type] = int(_reward_counts_by_type.get(malware_type, 0)) + 1
	var type_summaries: PackedStringArray = []
	for type_variant in _reward_counts_by_type.keys():
		var type_name := str(type_variant)
		type_summaries.append("%s x%d" % [type_name, int(_reward_counts_by_type[type_variant])])
	var message := _reward_template
	message = message.replace("{amount}", str(_reward_total))
	message = message.replace("{malware type}", ", ".join(type_summaries))
	message = message.replace("{malware_type}", ", ".join(type_summaries))
	malware_death_credits_label.text = message
	malware_death_credits_label.show()
	_reward_generation += 1
	_hide_reward_after_duration(_reward_generation)
func _hide_reward_after_duration(generation: int) -> void:
	await get_tree().create_timer(notification_duration_seconds).timeout
	if generation != _reward_generation or not is_instance_valid(malware_death_credits_label):
		return
	malware_death_credits_label.hide()
	_reward_total = 0
	_reward_counts_by_type.clear()


func _drain_action_queue() -> void:
	_action_queue_running = true
	while not _action_queue.is_empty() and is_inside_tree():
		var item: Dictionary = _action_queue.pop_front()
		var message: String = item["message"]
		var selected_label := _label_for_action(message)
		if not is_instance_valid(selected_label):
			selected_label = action_label
		if not is_instance_valid(selected_label):
			continue
		selected_label.text = _format_action_label(selected_label, message)
		selected_label.show()
		await get_tree().create_timer(notification_duration_seconds).timeout
		if is_instance_valid(selected_label):
			selected_label.hide()
	_action_queue_running = false


func _label_for_action(message: String) -> Label:
	var normalized := message.to_lower()
	var node_name := ""
	if "drag to a slot" in normalized:
		node_name = "TowerDragInstructionLabel"
	elif "not enough security credits" in normalized:
		node_name = "NotEnoughCreditsLabel"
	elif "no available" in normalized:
		node_name = "NoAvailableSlotLabel"
	elif "slot occupied" in normalized:
		node_name = "SlotOccupiedLabel"
	elif "cancelled" in normalized:
		node_name = "PurchaseCancelledLabel"
	elif "removed" in normalized:
		node_name = "TowerRemovedLabel"
	elif "destroyed" in normalized:
		node_name = "TowerDestroyedLabel"
	elif "upgraded" in normalized:
		node_name = "TowerUpgradedLabel"
	elif "max level" in normalized or "max-level" in normalized:
		node_name = "TowerMaxLevelLabel"
	elif "manager not found" in normalized or "credits not found" in normalized:
		node_name = "TowerManagerErrorLabel"
	elif "error:" in normalized:
		node_name = "TowerManagerErrorLabel"
	elif "placed" in normalized:
		node_name = "TowerPlacedLabel"
	if node_name.is_empty():
		return action_label
	return get_node_or_null(node_name) as Label


func _format_action_label(label: Label, message: String) -> String:
	if not _action_templates.has(label):
		return message
	var template: String = str(_action_templates.get(label, label.text))
	if message.strip_edges().to_upper() == "TOWER IS MAX LEVEL":
		return message
	var tower_name := message
	var dynamic_suffix := ""
	for marker in [" DRAG TO A SLOT", " PLACED", " REMOVED", " DESTROYED", " MAX LEVEL", " UPGRADED TO LEVEL "]:
		var marker_index := message.find(marker)
		if marker_index >= 0:
			tower_name = message.substr(0, marker_index)
			if marker == " UPGRADED TO LEVEL ":
				dynamic_suffix = message.substr(marker_index + marker.length())
			elif marker == " REMOVED":
				dynamic_suffix = message.substr(marker_index + marker.length()).strip_edges()
			break
	if "{tower}" in template:
		template = template.replace("{tower}", tower_name)
	if "{level}" in template:
		template = template.replace("{level}", dynamic_suffix)
	if "{refund}" in template:
		var refund_start := message.find("+")
		var refund_end := message.find(" CREDITS")
		var refund_text := ""
		if refund_start >= 0 and refund_end > refund_start:
			refund_text = message.substr(refund_start + 1, refund_end - refund_start - 1).strip_edges()
		template = template.replace("{refund}", refund_text)
	return template


## Hides or clears wave notices when the current wave ends.
func end_wave() -> void:
	_stop_warning_pulse()
	if is_instance_valid(warning_label):
		warning_label.hide()
	if is_instance_valid(ready_label):
		ready_label.hide()


func _start_warning_pulse() -> void:
	_stop_warning_pulse()
	warning_label.pivot_offset = warning_label.size * 0.5
	warning_label.scale = Vector2.ONE
	_warning_tween = create_tween().set_loops()
	_warning_tween.tween_property(warning_label, "scale", Vector2(1.08, 1.08), 0.45)
	_warning_tween.tween_property(warning_label, "scale", Vector2.ONE, 0.45)


func _stop_warning_pulse() -> void:
	if is_instance_valid(_warning_tween):
		_warning_tween.kill()
	_warning_tween = null
	if is_instance_valid(warning_label):
		warning_label.scale = Vector2.ONE
