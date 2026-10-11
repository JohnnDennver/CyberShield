extends Control

# ============================================================
# CYBERSHIELD - ENCYCLOPEDIA
# ============================================================
#
# This script controls the CyberShield Encyclopedia.
#
# I use this screen to provide educational information about:
#   - Malware
#   - Defensive towers
#   - CyberShield game mechanics
#
# The player can select a category and then select an item
# to view its educational information.
# ============================================================


@onready var malwares_button: Button = $MainPanel/MainContainer/CategoryButtons/MalwaresButton
@onready var towers_button: Button = $MainPanel/MainContainer/CategoryButtons/TowersButton
@onready var mechanics_button: Button = $MainPanel/MainContainer/CategoryButtons/MechanicsButton


@onready var virus_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/VirusButton
@onready var worm_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/WormButton
@onready var trojan_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/TrojanButton

@onready var antivirus_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/AntivirusButton
@onready var firewall_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/FirewallButton
@onready var ids_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/IDSButton

@onready var mechanics_item_button: Button = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/ItemList/MechanicsButton


@onready var information_title: Label = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/InformationPanel/InformationTitle
@onready var information_image: TextureRect = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/InformationPanel/InformationImage
@onready var information_text: RichTextLabel = $MainPanel/MainContainer/ContentPanel/ContentContainer/ContentArea/InformationPanel/InformationScroll/InformationText

@onready var back_button: Button = $MainPanel/MainContainer/BackButton

var current_category: String = "malwares"

func _ready() -> void:
	print("===================================")
	print("CYBERSHIELD ENCYCLOPEDIA STARTED")
	print("===================================")

	# I keep the image placeholder empty until the final
	# artwork is added later.
	information_image.texture = null

	# I start the Encyclopedia on the Malware category.
	_show_malware_category()

	print("ENCYCLOPEDIA READY")


# ============================================================
# MALWARE CATEGORY
# ============================================================

func _show_malware_category() -> void:
	current_category = "malwares"

	virus_button.visible = true
	worm_button.visible = true
	trojan_button.visible = true

	antivirus_button.visible = false
	firewall_button.visible = false
	ids_button.visible = false

	mechanics_item_button.visible = false

	_show_virus_information()


# ============================================================
# TOWER CATEGORY
# ============================================================

func _show_tower_category() -> void:
	current_category = "towers"

	virus_button.visible = false
	worm_button.visible = false
	trojan_button.visible = false

	antivirus_button.visible = true
	firewall_button.visible = true
	ids_button.visible = true

	mechanics_item_button.visible = false

	_show_antivirus_information()


# ============================================================
# GAME MECHANICS CATEGORY
# ============================================================

func _show_mechanics_category() -> void:
	current_category = "mechanics"

	virus_button.visible = false
	worm_button.visible = false
	trojan_button.visible = false

	antivirus_button.visible = false
	firewall_button.visible = false
	ids_button.visible = false

	mechanics_item_button.visible = true

	_show_game_mechanics_information()


# ============================================================
# VIRUS
# ============================================================

func _show_virus_information() -> void:
	information_title.text = "VIRUS"

	information_text.text = """
[b]EDUCATIONAL KNOWLEDGE[/b]

A computer virus is malicious software that can attach itself
to files or programs and spread when infected content is
executed.

Viruses can damage files and interfere with normal computer
operations.


[b]CYBERSHIELD GAME ROLE[/b]

• Health: Normal
• Speed: Normal
• Target: CPU


[b]SPECIAL ABILITY[/b]

When a Virus is destroyed, it explodes and can infect nearby
defensive towers.

An infected tower temporarily loses health and remains affected
for a limited amount of time.


[b]PLAYER STRATEGY[/b]

Consider tower placement when destroying a Virus because
destroying it near defensive towers can cause an infection.
"""


# ============================================================
# WORM
# ============================================================

func _show_worm_information() -> void:
	information_title.text = "WORM"

	information_text.text = """
[b]EDUCATIONAL KNOWLEDGE[/b]

A computer worm is malicious software that can replicate itself
and spread through computer networks.

Worms can spread quickly and may consume system or network
resources.


[b]CYBERSHIELD GAME ROLE[/b]

• Health: Low
• Speed: Fast
• Target: CPU


[b]SPECIAL BEHAVIOR[/b]

Worms can appear in groups.

Multiple Worms can therefore enter the path at the same time,
increasing pressure on the player's defenses.


[b]PLAYER STRATEGY[/b]

The player needs to react quickly because Worms move faster
than the other malware types.
"""


# ============================================================
# TROJAN
# ============================================================

func _show_trojan_information() -> void:
	information_title.text = "TROJAN"

	information_text.text = """
[b]EDUCATIONAL KNOWLEDGE[/b]

A Trojan is malicious software that disguises itself as
legitimate software or content.

It can be used to gain unauthorized access to a computer system.


[b]CYBERSHIELD GAME ROLE[/b]

• Health: High
• Speed: Slow
• Target: CPU


[b]SPECIAL ABILITY[/b]

The Trojan begins hidden.

Normal defensive towers cannot target the Trojan while it is
hidden.

The IDS detects the Trojan and temporarily reveals it.

Once revealed, the Antivirus can attack it and the Firewall
can affect its movement.


[b]PLAYER STRATEGY[/b]

Use IDS towers to detect hidden Trojans.
"""


# ============================================================
# ANTIVIRUS
# ============================================================

func _show_antivirus_information() -> void:
	information_title.text = "ANTIVIRUS"

	information_text.text = """
[b]EDUCATIONAL KNOWLEDGE[/b]

Antivirus software is designed to detect, prevent, and remove
malicious software from computer systems.


[b]CYBERSHIELD GAME ROLE[/b]

The Antivirus is the primary damage-dealing tower.

Its purpose is to damage and destroy malware before it reaches
the CPU.


[b]LEVEL 1[/b]

• Normal damage
• Attacks one malware at a time
• Normal attack radius


[b]LEVEL 2[/b]

• Increased damage
• Can attack multiple malware
• Up to five targets per attack


[b]LEVEL 3[/b]

• Keeps Level 2 damage
• Keeps the multi-target ability
• Increased attack radius
"""


# ============================================================
# FIREWALL
# ============================================================

func _show_firewall_information() -> void:
	information_title.text = "FIREWALL"

	information_text.text = """
[b]EDUCATIONAL KNOWLEDGE[/b]

A firewall monitors and controls network traffic according to
security rules.

It can help prevent unauthorized network access.


[b]CYBERSHIELD GAME ROLE[/b]

The Firewall is the control tower.

Its main purpose is to slow malware moving through its area.


[b]LEVEL 1[/b]

• Slows malware


[b]LEVEL 2[/b]

• Increased slow effect


[b]LEVEL 3[/b]

• Greatly increased slow effect
"""


# ============================================================
# IDS
# ============================================================

func _show_ids_information() -> void:
	information_title.text = "IDS"

	information_text.text = """
[b]EDUCATIONAL KNOWLEDGE[/b]

An Intrusion Detection System, or IDS, monitors activity to
identify suspicious or potentially malicious events.


[b]CYBERSHIELD GAME ROLE[/b]

The IDS is the detection tower.

Its primary purpose is to detect hidden Trojan malware.


[b]LEVEL 1[/b]

• Detects hidden malware
• Reveals detected malware for a few seconds


[b]LEVEL 2[/b]

• Detected malware remains visible longer


[b]LEVEL 3[/b]

• Increased detection radius
"""


# ============================================================
# GAME MECHANICS
# ============================================================

func _show_game_mechanics_information() -> void:
	information_title.text = "GAME MECHANICS"

	information_text.text = """
[b]CYBERSHIELD[/b]

CyberShield is a defensive strategy game where the player
protects a CPU from malware.


[b]OBJECTIVE[/b]

Protect the CPU and survive all five waves.

The CPU starts each new level with 100% integrity.

CPU integrity carries between waves during the current level.


[b]WAVES[/b]

Each level contains five waves.

Each wave can last for a maximum of two minutes.

Malware continuously spawns while the wave timer is active.

When the timer reaches zero, existing malware remain active
until they are destroyed or reach the CPU.


[b]WAVE COMPOSITION[/b]

Wave 1:
• Virus

Wave 2:
• Virus
• Worm

Wave 3:
• Virus
• Worm
• Trojan

Wave 4:
• Virus
• Worm
• Trojan
• Increased difficulty

Wave 5:
• Virus
• Worm
• Trojan
• Highest difficulty


[b]CPU[/b]

When malware reaches the CPU, it deals damage.

If CPU integrity reaches zero, the player loses the level.


[b]SECURITY CREDITS[/b]

Security Credits are used to purchase defensive towers.

Removing a tower returns 50% of its purchase cost.


[b]TOWER SLOTS[/b]

Each tower slot can contain one tower at a time.


[b]TOWER UPGRADES[/b]

Each tower has three levels.

Each upgrade improves the tower according to its role.


[b]VICTORY[/b]

The player wins after surviving all five waves.

Completing a level can unlock the next level.


[b]DEFEAT[/b]

The player loses when CPU integrity reaches zero.

The next level is not unlocked when the player loses.
"""


# ============================================================
# CATEGORY BUTTONS
# ============================================================

func _on_malwares_button_pressed() -> void:
	_show_malware_category()


func _on_towers_button_pressed() -> void:
	_show_tower_category()


func _on_mechanics_button_pressed() -> void:
	_show_mechanics_category()


# ============================================================
# MALWARE BUTTONS
# ============================================================

func _on_virus_button_pressed() -> void:
	_show_virus_information()


func _on_worm_button_pressed() -> void:
	_show_worm_information()


func _on_trojan_button_pressed() -> void:
	_show_trojan_information()


# ============================================================
# TOWER BUTTONS
# ============================================================

func _on_antivirus_button_pressed() -> void:
	_show_antivirus_information()


func _on_firewall_button_pressed() -> void:
	_show_firewall_information()


func _on_ids_button_pressed() -> void:
	_show_ids_information()


# ============================================================
# MECHANICS BUTTON
# ============================================================

func _on_mechanics_item_button_pressed() -> void:
	_show_game_mechanics_information()


# ============================================================
# BACK BUTTON
# ============================================================

func _on_back_button_pressed() -> void:
	print("===================================")
	print("ENCYCLOPEDIA BACK BUTTON PRESSED")
	print("===================================")

	# I return the player from the Encyclopedia
	# to the Main Menu.
	print("Encyclopedia -> Main Menu")

	get_tree().change_scene_to_file(
		"res://scenes/menus/main_menu.tscn"
	)
