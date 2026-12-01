@tool
class_name LevelDefinition
extends Resource
const TerrainLayout = preload("res://scripts/map/terrain/terrain_layout.gd")
## One level file references its editable GridMap scene and complete ACT schedule.
@export_group("Map Selection")
## Stable save/requirement key. Empty uses the relative filename under levels/.
@export var level_id := ""
## All these IDs must be completed. IDs avoid cyclic Resource dependencies.
@export var required_to_complete_levels := PackedStringArray()
## Show optional levels after the main campaign, regardless of unlock requirements.
@export var list_after_campaign := false
@export_group("Gameplay")
@export var terrain: PackedScene
@export var acts: Array[ActDefinition] = []
## Null runs the ordinary level rules without teaching restrictions.
@export var tutorial: TutorialDefinition
@export var special_event_catalog: SpecialEventCatalog = preload("res://assets/data/events/catalog.tres")
## Zero keeps independent mechanic fixtures without a loss condition.
@export_range(0, 100, 1) var base_health := 0
@export var reward_final_act := false
@export_range(0, 100, 1, "or_greater") var starting_gold := 0
@export var opening_shop := false
## Positive values replace ACT expansion flags with a global completed-wave cadence.
@export_range(0, 100, 1) var expansion_wave_interval := 0
## Exclude candidates beyond the base along these map-local axes, including corners.
@export_flags("North", "East", "South", "West") var expansion_blocked_goal_sides := 0
## Special cards handed over each time the player places a new entrance (e.g. wooden
## bridge planks); list a card twice to give two.
@export var expansion_cards: Array[SpecialCardDefinition] = []
## Optional story line shown while choosing the first new entrance.
@export var expansion_intro_key := ""
## Completed wave numbers. Empty lists use the normal campaign cadence.
@export var relic_waves := PackedInt32Array()
@export var entrance_waves := PackedInt32Array()
@export var event_waves := PackedInt32Array()
@export var allow_event_reroll := false
@export_group("Presentation")
## When configured, entrance labels distinguish these heavy units from the swarm troops.
@export var heavy_entrance_troops := PackedStringArray()

func entrance_role_key(counts: Dictionary) -> String:
	if counts.is_empty() or heavy_entrance_troops.is_empty(): return ""
	var has_heavy := false
	var has_swarm := false
	for troop: Troop in counts:
		if troop.troop_name in heavy_entrance_troops: has_heavy = true
		else: has_swarm = true
	if has_heavy and has_swarm: return "ui.entrance.mixed"
	return "ui.entrance.heavy" if has_heavy else "ui.entrance.swarm"

## Fixed sun for the whole run (assets/data/rendering/time_of_day/). Null keeps
## the Sun as authored in main.tscn (noon).
@export var time_of_day: TimeOfDayPreset

func expands_after(completed_waves: int) -> bool:
	if completed_waves <= 0 or completed_waves >= wave_count(): return false
	if not entrance_waves.is_empty(): return completed_waves in entrance_waves
	if expansion_wave_interval > 0: return completed_waves % expansion_wave_interval == 0
	var count := 0
	for act in acts:
		if act == null: continue
		count += act.waves.size()
		if count == completed_waves: return act.add_start_after_completion
	return false

func awards_relic_after(completed: int) -> bool:
	if not relic_waves.is_empty(): return completed in relic_waves
	if completed == wave_count() and not reward_final_act: return false
	var end := 0
	for act in acts:
		if act == null: continue
		end += act.waves.size()
		if end == completed: return true
	return false

func has_event_after(completed: int) -> bool:
	if not event_waves.is_empty(): return completed in event_waves
	return default_event_due(completed,wave_count())

static func default_event_due(completed: int,total: int) -> bool:
	return completed > 0 and completed < total and completed % 5 == 0

func progress_id() -> String:
	if not level_id.strip_edges().is_empty(): return level_id.strip_edges()
	var directory := "res://assets/data/levels/"
	return resource_path.trim_prefix(directory).get_basename() if resource_path.begins_with(directory) else ""

func title_key() -> String:
	return "ui.maps.title."+progress_id()

func description_key() -> String:
	return "ui.maps.description."+progress_id()

func wave_count() -> int:
	var count := 0
	for act in acts:
		if act != null: count += act.waves.size()
	return count

func configuration_error() -> String:
	repair_missing_defaults()
	if terrain == null: return "Level terrain is missing"
	var layout := endpoint_layout()
	var terrain_error: String = layout.get("error", "無法讀取地形端點")
	if not terrain_error.is_empty(): return terrain_error
	if acts.is_empty(): return "Level needs at least one ACT"
	if tutorial != null:
		var tutorial_error := tutorial.configuration_error()
		if not tutorial_error.is_empty(): return tutorial_error
	for act in acts:
		if act == null or act.waves.is_empty(): return "Each ACT needs waves"
		for wave in act.waves:
			if wave == null: return "Missing wave definition"
			var error := wave.configuration_error()
			if not error.is_empty(): return error
			for group in wave.groups:
				if group.start_index >= layout.starts.size(): return "出生群組的入口不在關卡內"
	return ""

func endpoint_layout(source: GridMap = null) -> Dictionary:
	var owned := source == null
	var node: Node = source
	if owned:
		if terrain == null: return TerrainLayout.empty("Level terrain is missing")
		if not terrain.can_instantiate(): return TerrainLayout.empty("無法載入地形場景")
		node = terrain.instantiate()
		if node == null: return TerrainLayout.empty("無法載入地形場景")
	var result := TerrainLayout.empty("Level terrain must have a GridMap root")
	if node is GridMap:
		result = TerrainLayout.read(node)
	if owned: node.free()
	if not result.has("error"): return TerrainLayout.empty("無法讀取地形端點；請重新載入地形場景")
	return result

func repair_missing_defaults() -> void:
	for act in acts:
		if act != null: act.repair_missing_defaults()
@export_enum("Right", "Left") var base_upgrade_side := 0
