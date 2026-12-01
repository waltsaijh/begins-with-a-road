extends Node
## Enabled by the Web shell for a bounded capture in the focused game iframe.
const LIMIT_USEC := 30_000_000
const MAX_FRAMES := 3600
var bridge: JavaScriptObject
var callback: JavaScriptObject
var frames: Array = []
var contexts: Array = []
var started := 0
var last_frame := 0
var frame_start := 0
var draw_start := 0
var gpu_query_open := false

func _ready() -> void:
	bridge = JavaScriptBridge.get_interface("roadPerf")
	if bridge == null: return
	callback = JavaScriptBridge.create_callback(_toggle)
	bridge.bind(callback)

func _toggle(args: Array) -> void:
	if args[0] == "start" and started == 0:
		frames.clear()
		contexts.clear()
		started = Time.get_ticks_usec()
		last_frame = 0
		frame_start = 0
		draw_start = 0
		get_tree().process_frame.connect(_frame)
		RenderingServer.frame_pre_draw.connect(_before_draw)
		RenderingServer.frame_post_draw.connect(_after_draw)
	elif started != 0 and args[0] != "start":
		_finish(str(args[0]))

func _frame() -> void:
	frame_start = Time.get_ticks_usec()
	if frame_start-started >= LIMIT_USEC or frames.size() >= MAX_FRAMES:
		_finish("limit")

func _before_draw() -> void:
	if frame_start == 0: return
	if last_frame != 0 and frames.size() % 8 == 0:
		gpu_query_open = bridge.beginGpu(frames.size())
	draw_start = Time.get_ticks_usec()

func _after_draw() -> void:
	if draw_start == 0: return
	var draw_end := Time.get_ticks_usec()
	if gpu_query_open:
		bridge.endGpu()
		gpu_query_open = false
	if last_frame != 0:
		if frames.size() % 15 == 0:
			var scene := get_tree().current_scene
			var wave := scene.get_node_or_null("EnemyWave") if scene != null else null
			var towers := scene.get_node_or_null("TowerMap") if scene != null else null
			var context := {"frame": frames.size(), "scene": scene.scene_file_path if scene != null else "",
				"wave": scene.current_wave+1 if scene != null and "current_wave" in scene else null,
				"enemies": wave.visuals.units.size() if wave != null and "visuals" in wave and is_instance_valid(wave.visuals) else null,
				"towers": towers.towers.size() if towers != null and "towers" in towers else null,
				"combat_speed": CombatClock.speed(self),
				"physics_monitor_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0}
			contexts.append(context)
		frames.append([frame_start-started, frame_start-last_frame, draw_start-frame_start, draw_end-draw_start,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	last_frame = frame_start
	draw_start = 0

func _finish(reason: String) -> void:
	get_tree().process_frame.disconnect(_frame)
	RenderingServer.frame_pre_draw.disconnect(_before_draw)
	RenderingServer.frame_post_draw.disconnect(_after_draw)
	var viewport := get_viewport()
	var report := {"reason": reason, "engine": Engine.get_version_info().string,
		"msaa_3d": viewport.msaa_3d, "frames": frames, "contexts": contexts,
		"columns": ["elapsed_us", "interval_us", "process_to_draw_us", "draw_submission_us", "draw_calls", "primitives"]}
	started = 0
	bridge.finish(JSON.stringify(report))
	frames.clear()
	contexts.clear()
