extends Node
## Manual F6 entry. One window, 30 real seconds, isolated progress, flushed local log.
## Do not auto-repeat this probe after a GPU/driver freeze.
const Artifacts = preload("res://tests/fixtures/test_artifacts.gd")
@export_enum("Sentry demonstration", "Broadside preparation") var scenario := 0
var session: Node3D
var _began := 0
var _second := -1
var _file: FileAccess
var _folder := ""
var _saved_progress := {}
var _saved_enemies := {}
var _saved_path := ""
var _started := false
var _placed := false

func _ready() -> void:
	_began = Time.get_ticks_msec()
	_folder = Artifacts.path("tutorial_revision/render_%d/trace.jsonl" % Time.get_unix_time_from_system()).get_base_dir()
	_file = FileAccess.open(_folder+"/trace.jsonl",FileAccess.WRITE)
	_saved_progress = LevelProgress.snapshot()
	_saved_enemies = LevelProgress._encountered.duplicate()
	_saved_path = LevelProgress.save_path
	LevelProgress.load_progress(_folder+"/progress.cfg")
	_write({"event":"start","scenario":scenario,"engine":Engine.get_version_info(),"adapter":RenderingServer.get_video_adapter_name(),"backend":RenderingServer.get_current_rendering_method(),"time_utc":Time.get_datetime_string_from_system(true)})
	session = preload("res://scenes/levels/first_campaign.tscn").instantiate()
	add_child(session)
	print("RENDER_PROBE_START ",_folder)

func _process(_delta: float) -> void:
	var elapsed := (Time.get_ticks_msec()-_began)/1000.0
	# Leave startup/shutdown headroom under the external 30-second watchdog.
	if elapsed >= 27:
		_write({"event":"complete","seconds":elapsed,"started":_started,"placed":_placed})
		print("RENDER_PROBE_COMPLETE ",elapsed)
		set_process(false)
		get_tree().quit()
		return
	if not is_instance_valid(session): return
	var director: Node = session.tutorial
	var cards: Node = session.get_node("CardPlacement")
	if not _started and not cards.controller.computing:
		_started = true
		if scenario == 0:
			director.demo_index = 0
			director._set_stage(&"demo")
		else:
			session.current_wave = 1
			director.guided = false
			director.grant_supplies()
			director._set_stage(&"free")
		_write({"event":"scenario_ready","seconds":elapsed})
	if scenario == 1 and _started and not _placed and elapsed > 3 and not cards.controller.computing:
		_placed = true
		var data := preload("res://assets/data/towers/broadside.tres")
		var card := BuildCard.from_parts(data,data.first_tile_preset())
		cards.add_card(card)
		cards.select_card(cards.cards.find(card),false)
		var built := false
		for z in range(-3,9):
			for x in range(-2,15):
				var cell := Vector3i(x,0,z)
				if cards.towers.validate_card(card,cell,0).is_empty():
					built = cards.place_selected(cell) != null
					break
			if built: break
		_write({"event":"broadside_placement","success":built,"seconds":elapsed})
	var second := int(elapsed)
	if second == _second: return
	_second = second
	var demo: Node = director.demonstration
	_write({"event":"sample","seconds":elapsed,"stage":str(director.stage),"cycles":demo.cycles if is_instance_valid(demo) else 0,"alive":demo.wave.alive if is_instance_valid(demo) else 0,"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"ram_static":Performance.get_monitor(Performance.MEMORY_STATIC),"engine_video_memory":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED),"frame_seconds":Performance.get_monitor(Performance.TIME_PROCESS)})
	if second in [8,20] and DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_png(_folder+"/frame_%d.png" % second)

func _write(record: Dictionary) -> void:
	if _file == null: return
	_file.store_line(JSON.stringify(record))
	_file.flush()

func _exit_tree() -> void:
	LevelProgress.save_path = _saved_path
	LevelProgress._completed = _saved_progress
	LevelProgress._encountered = _saved_enemies
	# No formal progression is touched by either probe scenario.
