extends Node
## F6 manual UI fixture. Discovery is simulated; gameplay and the window are real.
const Fixture = preload("res://tests/fixtures/level_fixture.gd")
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
var session: Node3D
var picker: OptionButton
var status: Label
var profiles: Array[Troop] = []
var cursor := 0
var last_profile: Troop
var saved_path := ""
var saved_digest := ""
var saved_enemies := {}
var saved_completed := {}

func _ready() -> void:
	saved_path = LevelProgress.save_path
	saved_digest = FileAccess.get_sha256(saved_path) if FileAccess.file_exists(saved_path) else ""
	saved_enemies = LevelProgress._encountered.duplicate()
	saved_completed = LevelProgress._completed.duplicate()
	LevelProgress.save_path = Artifacts.path("enemies/intelligence-playground/progress.cfg")
	LevelProgress._encountered = {}
	LevelProgress._completed = {}
	session = preload("res://scenes/level.tscn").instantiate()
	session.level = Fixture.level("")
	session.level.opening_shop = true
	session.level.starting_gold = 100
	add_child(session)
	profiles.assign(TroopCatalog.all())
	profiles.sort_custom(func(a: Troop,b: Troop): return a.sort_order < b.sort_order)
	var tools := CanvasLayer.new()
	tools.layer = 8
	add_child(tools)
	var panel := PanelContainer.new()
	panel.position = Vector2(16,92)
	tools.add_child(panel)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 300
	panel.add_child(column)
	var help := Label.new()
	help.text = "敵軍情報測試｜不影響正式存檔\n點上方情報圖示查看旋轉模型。\n關閉後，按下方按鈕再次觸發。\n也可點基地檢查商店；F8 停止。"
	column.add_child(help)
	picker = OptionButton.new()
	for profile in profiles: picker.add_item(profile.localized_name())
	column.add_child(picker)
	_button(column,"模擬選取的敵人出現",func(): discover(profiles[picker.selected]))
	_button(column,"下一種新敵人",discover_next)
	_button(column,"同時出現三種新敵人",func():
		for i in 3: discover_next())
	_button(column,"重複上一種（應不通知）",func():
		if last_profile != null: discover(last_profile))
	_button(column,"重設測試，再看一次",reset_test)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	for i in 180:
		await get_tree().process_frame
		if not session.get_node("PortalMap").computing: break
	discover_next()
	if "--verify" in OS.get_cmdline_user_args(): _verify()

func _button(parent: Control,label: String,action: Callable) -> void:
	var button := Button.new()
	button.text = label
	button.pressed.connect(action)
	parent.add_child(button)

func discover(profile: Troop) -> void:
	if get_tree().paused or session.finished: return
	# Only exercise the spawn notification input; no combat unit is added.
	var enemy := preload("res://scenes/enemies/enemy.tscn").instantiate()
	enemy.troop = profile
	session.enemy_intelligence._on_enemy_spawned(enemy)
	enemy.free()
	last_profile = profile
	status.text = "已模擬：%s\n待查看新敵人：%d 種" % [profile.localized_name(),session.enemy_intelligence.pending.size()]

func discover_next() -> void:
	if get_tree().paused or session.finished: return
	while cursor < profiles.size():
		var profile := profiles[cursor]
		cursor += 1
		if LevelProgress.enemy_unlocked(profile.troop_name): continue
		discover(profile)
		return
	status.text = "全部種類都已測過，按「重設測試」即可重來。"

func reset_test() -> void:
	var guide: Node = session.enemy_intelligence
	guide.detail.close()
	guide.seen.clear()
	guide.read.clear()
	guide.pending.clear()
	LevelProgress._encountered.clear()
	LevelProgress._save()
	guide._refresh_notice()
	cursor = 0
	last_profile = null
	status.text = "已重設測試紀錄，請選擇敵人或按「下一種」。"

func _verify() -> void:
	var guide: Node = session.enemy_intelligence
	var passed: bool = guide.pending.size() == 1 and guide.toggle.visible and LevelProgress.save_path != saved_path
	guide.open_notifications()
	passed = passed and guide.detail.visible and not guide.toggle.visible and not session.get_node("LevelHUD").progress_page.visible
	guide.detail.close()
	discover(last_profile)
	passed = passed and guide.pending.is_empty() and not get_tree().paused
	discover_next()
	passed = passed and guide.pending.size() == 1 and guide.toggle.visible
	reset_test()
	passed = passed and guide.pending.is_empty() and LevelProgress._encountered.is_empty()
	for i in 3: discover_next()
	passed = passed and guide.pending.size() == 3
	var digest := FileAccess.get_sha256(saved_path) if FileAccess.file_exists(saved_path) else ""
	passed = passed and digest == saved_digest
	print("INTELLIGENCE_PLAYGROUND ",JSON.stringify({"passed":passed,"isolated_save":LevelProgress.save_path}))
	get_tree().quit(0 if passed else 1)

func _exit_tree() -> void:
	if saved_path.is_empty(): return
	LevelProgress.save_path = saved_path
	LevelProgress._encountered = saved_enemies
	LevelProgress._completed = saved_completed
