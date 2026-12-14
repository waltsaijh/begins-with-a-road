extends Node
## F6: cast any commander spell anywhere, as often as you like, to check its look and sound.
## Uses the real level scene and castle; progress goes to a test file, not the real save.
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
const SPELL_DIR := "res://assets/data/spells/"
## Spells that need something on the target cell.
const NEEDS := {&"reinforce":"需要點在道路上", &"fortify":"需要點在有駐兵的塔上"}
const CLICK_SLOP := 8.0
var session: Node3D
var spells: Array[CommanderSpell] = []
var selected := 0
var buttons: Array[Button] = []
var panel: PanelContainer
var info: Label
var mute_music: CheckButton
var last_cell := TileConstants.INVALID_CELL
var _press_at: Variant = null
var busy := false
var saved_path := ""
var saved_enemies := {}
var saved_completed := {}

func _ready() -> void:
	saved_path = LevelProgress.save_path
	saved_enemies = LevelProgress._encountered.duplicate()
	saved_completed = LevelProgress._completed.duplicate()
	LevelProgress.save_path = Artifacts.path("cards/spell-playground/progress.cfg")
	LevelProgress._encountered = {}
	LevelProgress._completed = {}
	for file in DirAccess.get_files_at(SPELL_DIR):
		file = file.trim_suffix(".remap")
		if file.ends_with(".tres"): spells.append(load(SPELL_DIR + file))
	var order := [&"shot", &"support", &"volley", &"snipe", &"cannon", &"double", &"lightning", &"delayed", &"bind", &"rally", &"fortify", &"reinforce", &"last"]
	spells.sort_custom(func(a, b): return order.find(a.kind) < order.find(b.kind))
	build_ui()
	restart()

func build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	panel = PanelContainer.new()
	panel.position = Vector2(16, 92)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 300
	panel.add_child(column)
	var title := Label.new()
	title.text = "法術試驗場｜F8 離開"
	column.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 3
	column.add_child(grid)
	var group := ButtonGroup.new()
	for i in spells.size():
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.text = tr(spells[i].name_key)
		button.tooltip_text = String(spells[i].kind)
		button.custom_minimum_size = Vector2(96, 34)
		button.pressed.connect(select.bind(i))
		grid.add_child(button)
		buttons.append(button)
	buttons[0].button_pressed = true
	var again := Button.new()
	again.text = "同一格再放一次（空白鍵）"
	again.pressed.connect(recast)
	column.add_child(again)
	var enemies := Button.new()
	enemies.text = "放出敵人當靶子"
	enemies.pressed.connect(release_enemies)
	column.add_child(enemies)
	var reset := Button.new()
	reset.text = "重開"
	reset.pressed.connect(restart)
	column.add_child(reset)
	mute_music = CheckButton.new()
	mute_music.text = "關掉背景音樂（聽清楚法術音效）"
	mute_music.button_pressed = true
	mute_music.toggled.connect(func(_on: bool): apply_music())
	column.add_child(mute_music)
	info = Label.new()
	info.custom_minimum_size.x = 300
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(info)

func definition() -> LevelDefinition:
	var level := LevelDefinition.new()
	level.starting_gold = 100
	level.base_health = 0 # Targets may walk into the castle without ending the test.
	var terrain := GridMap.new()
	terrain.mesh_library = load("res://assets/models/mesh_library.tres")
	terrain.cell_size = Vector3.ONE
	terrain.cell_center_y = false
	# A long winding road: casts near and far from the castle show short and long flights.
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
	var act := ActDefinition.new()
	for w in 30:
		var wave := WaveDefinition.new()
		wave.move_speed = 0.4
		var group := WaveSpawnGroup.new()
		group.troop = TroopCatalog.find("heavy")
		group.enemy_count = 6
		group.interval_ticks = 4
		wave.groups.append(group)
		act.waves.append(wave)
	level.acts = [act]
	return level

func restart() -> void:
	if busy: return
	busy = true
	if is_instance_valid(session):
		session.queue_free()
		await get_tree().process_frame
	session = preload("res://scenes/level.tscn").instantiate()
	session.level = definition()
	add_child(session)
	for i in 240:
		if not session.get_node("PortalMap").computing: break
		await get_tree().process_frame
	session.get_node("TowerMap").combat.enabled = false
	last_cell = TileConstants.INVALID_CELL
	apply_music()
	busy = false
	show_help()
	if "--verify" in OS.get_cmdline_user_args(): verify()

func combat() -> Node:
	return session.get_node("TowerMap").combat

func select(index: int) -> void:
	selected = index
	buttons[index].button_pressed = true
	show_help()

func show_help(extra := "") -> void:
	var spell := spells[selected]
	var lines := ["選擇：%s" % tr(spell.name_key)]
	if NEEDS.has(spell.kind): lines.append("（%s）" % NEEDS[spell.kind])
	if extra != "": lines.append(extra)
	lines.append("\n左鍵點地圖施放；拖曳仍可轉鏡頭。\n右上角可切換戰鬥速度。\n法術卡不會被消耗，可以一直放。")
	info.text = "\n".join(lines)

func cast(cell: Vector3i) -> void:
	if busy or not is_instance_valid(session): return
	var spell := spells[selected]
	var fight := combat()
	if not spell.valid_target(fight, cell):
		show_help("這格不能放：%s" % NEEDS.get(spell.kind, "請點在地圖格子上"))
		return
	last_cell = cell
	var before: int = fight.projectiles.size()
	spell.resolve(fight, cell)
	var flight := ""
	if fight.projectiles.size() > before:
		var shot: Dictionary = fight.projectiles.back()
		if shot.has("spell") or shot.get("duration", 0.0) > 0.0:
			flight = "，飛行 %.2f 秒後落地" % shot.duration
	show_help("已施放在 (%d, %d)%s" % [cell.x, cell.z, flight])

func recast() -> void:
	if last_cell != TileConstants.INVALID_CELL: cast(last_cell)

func release_enemies() -> void:
	if busy or not is_instance_valid(session): return
	session._begin_wave_start()
	if session._wave_starting: session._advance_wave_start(session.WAVE_START_SECONDS)

func apply_music() -> void:
	var bus := AudioServer.get_bus_index(&"BGM")
	if bus >= 0: AudioServer.set_bus_mute(bus, mute_music.button_pressed)

func _input(event: InputEvent) -> void:
	if busy or not is_instance_valid(session): return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		recast()
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT): return
	if panel.get_global_rect().has_point(event.position):
		_press_at = null
		return
	if event.pressed:
		_press_at = event.position
		return
	if _press_at == null: return
	var moved: float = (event.position - _press_at).length()
	_press_at = null
	if moved > CLICK_SLOP: return
	var cell: Vector3i = session.get_node("TilePlacement").pick_cell(event.position)
	if cell == TileConstants.INVALID_CELL: return
	cast(cell)
	get_viewport().set_input_as_handled()

## `-- --verify`: casts every spell once on a valid cell and checks that each one plays out.
func verify() -> void:
	var fight := combat()
	release_enemies()
	for i in 90: await get_tree().process_frame
	var road := Vector3i(6, 0, 6)
	var result := {}
	for i in spells.size():
		select(i)
		var spell := spells[i]
		if not spell.valid_target(fight, road):
			result[String(spell.kind)] = "skipped"
			continue
		cast(road)
		for f in 60: await get_tree().process_frame
		result[String(spell.kind)] = "ok" if last_cell == road else "failed"
	var off_road: bool = not spells[spells.find_custom(func(s): return s.kind == &"reinforce")].valid_target(fight, Vector3i(5, 0, 3))
	var valid: bool = not result.values().has("failed") and off_road and LevelProgress.save_path.contains("spell-playground")
	print("SPELL_PLAYGROUND " + JSON.stringify({"valid":valid, "spells":result, "reinforce_needs_road":off_road}))
	get_tree().quit(0 if valid else 1)

func _exit_tree() -> void:
	if saved_path.is_empty(): return
	LevelProgress.save_path = saved_path
	LevelProgress._encountered = saved_enemies
	LevelProgress._completed = saved_completed
