extends CanvasLayer
## Only previously unknown enemies announce themselves, after an actual spawn.
const DetailScene = preload("res://scenes/enemies/components/enemy_intelligence_detail.tscn")
var session: Node
var seen := {}
var read := {}
var pending: Array[Troop] = []
var _hud: Node
var detail: Control
@onready var toggle: Button = $Screen/Toggle

func _ready() -> void:
	toggle.pressed.connect(open_notifications)
	detail = DetailScene.instantiate()
	add_child(detail)
	detail.entry_viewed.connect(_mark_read)
	detail.closed.connect(_close_detail)

func setup(owner_session: Node) -> void:
	session = owner_session
	_hud = session.get_node("LevelHUD")
	_refresh_notice()
	session.get_node("EnemyWave").enemy_spawned.connect(_on_enemy_spawned)

func _on_enemy_spawned(enemy: Node3D) -> void:
	var profile: Troop = enemy.troop
	var id := profile.troop_name
	if seen.has(id): return
	seen[id] = true
	if LevelProgress.enemy_unlocked(id): return
	pending.append(profile)
	LevelProgress.encounter_enemy(id)
	_refresh_notice()

func _refresh_notice() -> void:
	var en := TranslationServer.get_locale().begins_with("en")
	toggle.text = ""
	toggle.get_node("Badge").visible = not pending.is_empty()
	toggle.get_node("Badge/Count").text = str(pending.size())
	toggle.tooltip_text = (GameText.text("text.enemy_intelligence.1",{},en)) % pending.size() if not pending.is_empty() else tr("ui.intelligence.title")
	_process(0)

func open_notifications() -> void:
	if pending.is_empty() or detail.visible or not _can_notify(): return
	if not _hud.begin_inspection(self): return
	var batch: Array[Troop] = pending.duplicate()
	pending.clear()
	detail.open(batch)
	_refresh_notice()

func _mark_read(id: String) -> void:
	read[id] = true

func _close_detail() -> void:
	if is_instance_valid(_hud): _hud.end_inspection(self)
	_refresh_notice()

func _can_notify() -> bool:
	return is_instance_valid(session) and not get_tree().paused and not ScreenTransition.active and not session.choosing_relic and not session.choosing_event and not session.choosing_start and not session.finished and not session.relic_choice.get_node("Collection").visible

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready(): _refresh_notice()

func _process(_delta: float) -> void:
	toggle.visible = not pending.is_empty() and _can_notify()
	if is_instance_valid(session) and session.finished and detail.visible: detail.close()

func _exit_tree() -> void:
	if is_instance_valid(_hud) and _hud.is_inside_tree(): _hud.end_inspection(self)
