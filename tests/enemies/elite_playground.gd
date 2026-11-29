extends Node
## F6: real combat and base/shop UI, isolated discoveries, repeatable small waves.
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
const RECIPES := [
	[["elite_soldier",3], ["elite_heavy",2], ["large_winged",2], ["horn_player",1], ["rat_collector",1]],
	[["horn_player",1], ["elite_soldier",5], ["elite_heavy",2]],
	[["rat_collector",1], ["elite_soldier",2]],
	[["elite_heavy",3], ["horn_player",2], ["large_winged",3], ["rat_collector",2]],
]
var session: Node3D
var picker: OptionButton
var info: Label
var start_button: Button
var observe: CheckButton
var busy := false
var saved_path := ""
var saved_enemies := {}
var saved_completed := {}

func _ready() -> void:
	saved_path = LevelProgress.save_path
	saved_enemies = LevelProgress._encountered.duplicate()
	saved_completed = LevelProgress._completed.duplicate()
	LevelProgress.save_path = Artifacts.path("enemies/elite-playground/progress.cfg")
	LevelProgress._encountered = {}
	LevelProgress._completed = {}
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 92)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 290
	panel.add_child(column)
	var title := Label.new()
	title.text = "新敵人試驗場｜F8 離開"
	column.add_child(title)
	picker = OptionButton.new()
	for label in ["五種新敵人", "號角加速觀察", "鐵籠召喚觀察", "精銳壓力波"]: picker.add_item(label)
	column.add_child(picker)
	picker.item_selected.connect(func(_index: int): restart())
	start_button = Button.new()
	start_button.text = "開始這波"
	start_button.pressed.connect(func():
		if not busy and is_instance_valid(session): session._on_start_requested())
	column.add_child(start_button)
	var again := Button.new()
	again.text = "重開測試（可重新建造）"
	again.pressed.connect(restart)
	column.add_child(again)
	observe = CheckButton.new()
	observe.text = "觀察模式：防禦塔停止攻擊"
	observe.button_pressed = true
	observe.toggled.connect(func(value: bool):
		if is_instance_valid(session): session.get_node("TowerMap").combat.enabled = not value)
	column.add_child(observe)
	info = Label.new()
	info.custom_minimum_size.x = 290
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(info)
	restart()

func definition() -> LevelDefinition:
	var level := LevelDefinition.new()
	level.starting_gold = 100
	level.base_health = 0 # Let enemies leak during observation without losing the test.
	var terrain := GridMap.new()
	terrain.mesh_library = load("res://assets/models/mesh_library.tres")
	terrain.cell_size = Vector3.ONE
	terrain.cell_center_y = false
	var cells: Array[Vector2i] = []
	for x in 13: cells.append(Vector2i(x,0))
	for z in range(1,7): cells.append(Vector2i(12,z))
	for x in range(11,-1,-1): cells.append(Vector2i(x,6))
	for z in range(7,11): cells.append(Vector2i(0,z))
	for x in range(1,10): cells.append(Vector2i(x,10))
	for cell in cells: terrain.set_cell_item(Vector3i(cell.x,0,cell.y),3)
	Fixture.endpoint(terrain,Fixture.Start,cells[0],"Start")
	Fixture.endpoint(terrain,Fixture.Goal,cells[-1],"Goal")
	level.terrain = PackedScene.new()
	level.terrain.pack(terrain)
	terrain.free()
	var wave := WaveDefinition.new()
	wave.move_speed = 2.0
	for entry: Array in RECIPES[picker.selected]:
		var group := WaveSpawnGroup.new()
		group.troop = TroopCatalog.find(entry[0])
		group.enemy_count = entry[1]
		group.interval_ticks = 3
		wave.groups.append(group)
	var act := ActDefinition.new()
	act.waves = [wave]
	level.acts = [act]
	return level

func restart() -> void:
	if busy: return
	busy = true
	picker.disabled = true
	start_button.disabled = true
	if is_instance_valid(session):
		session.queue_free()
		await get_tree().process_frame
	session = preload("res://scenes/level.tscn").instantiate()
	session.level = definition()
	add_child(session)
	session.get_node("TowerMap").combat.enabled = not observe.button_pressed
	for i in 240:
		if not session.get_node("PortalMap").computing: break
		await get_tree().process_frame
	busy = false
	picker.disabled = false
	start_button.disabled = false
	info.text = "點基地購買塔牌；準備好再開波。\n取消觀察模式即可測試實戰。\n號角：每 5 秒、加速 2 秒。\n鐵籠：每 6 秒、依序釋放 5 隻。\n點敵人查看數值；滾輪拉近看動作。\n測試不改正式關卡或進度。"
	if "--verify" in OS.get_cmdline_user_args():
		var valid: bool = session.level.configuration_error().is_empty() and session.get_node("PortalMap").plan.get("reachable",false)
		var wave: Node = session.get_node("EnemyWave")
		session._begin_wave_start()
		session._advance_wave_start(session.WAVE_START_SECONDS)
		var saw_cast := false
		var saw_haste := false
		var saw_summon := false
		for i in 720:
			await get_tree().process_frame
			for enemy in wave.living_enemies():
				saw_cast = saw_cast or enemy.is_casting()
				saw_haste = saw_haste or enemy._haste_bonus > 0.0
				saw_summon = saw_summon or enemy.summoner_id >= 0
			if saw_cast and saw_haste and saw_summon: break
		valid = valid and saw_cast and saw_haste and saw_summon
		print("ELITE_PLAYGROUND "+JSON.stringify({"valid":valid,"cast":saw_cast,"haste":saw_haste,"summon":saw_summon,"isolated_save":LevelProgress.save_path}))
		get_tree().quit(0 if valid else 1)

func _exit_tree() -> void:
	if saved_path.is_empty(): return
	LevelProgress.save_path = saved_path
	LevelProgress._encountered = saved_enemies
	LevelProgress._completed = saved_completed
