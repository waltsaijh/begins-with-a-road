extends Node3D
## Scene-authored presentation; only intents, transitions and settings hosting.
const SettingsAdapter = preload("res://scripts/settings/game_settings.gd")
@export_range(0.0, 1.0, 0.01) var settings_veil_alpha := 0.82
@export_dir var levels_directory := LevelCatalog.DIRECTORY
var catalog := LevelCatalog.new()
var _starting := false
var _selecting := false
var _veil_motion: Tween
@onready var home: Control = $Interface/Home
@onready var start_button: Button = $Interface/Home/Column/Actions/Start
@onready var progress_button: Button = $Interface/Home/Column/Actions/Progress
@onready var settings_button: Button = $Interface/Home/Column/Actions/Settings
@onready var exit_button: Button = $Interface/Home/Column/Actions/Exit
@onready var settings_page: Control = $Interface/SettingsPage
@onready var progress_page: Control = $Interface/ProgressPage
@onready var veil: ColorRect = $Interface/SettingsVeil
@onready var map_selection: Control = $Interface/MapSelection
@onready var map_previews: Node3D = $MapPreviews

func _ready() -> void:
	_steady_hover(home_root())
	_steady_hover(map_selection)
	LevelLaunch.clear()
	get_tree().paused = false
	Engine.time_scale = 1.0
	start_button.pressed.connect(start_game)
	progress_button.pressed.connect(open_progress)
	settings_button.pressed.connect(open_settings)
	exit_button.pressed.connect(func(): get_tree().quit())
	exit_button.visible = not OS.has_feature("web")
	settings_page.option_changed.connect(func(key: StringName, value: Variant): SettingsAdapter.apply(key, value, get_viewport()))
	settings_page.visibility_changed.connect(_on_page_visibility_changed.bind(settings_button))
	progress_page.visibility_changed.connect(_on_page_visibility_changed.bind(progress_button))
	map_selection.back_requested.connect(return_home)
	map_selection.map_changed.connect(_on_map_changed)
	map_selection.launch_requested.connect(_launch_map)
	ScreenTransition.finished.connect(_on_transition_finished)
	_reload_catalog()
	LevelProgress.changed.connect(_refresh_unlocks)
	$Interface/Entry.play("enter")
	$Stage/Entry.play("enter")
	start_button.grab_focus()
	var requested_map := LevelLaunch.take_menu_map()
	if not requested_map.is_empty(): _show_map_selection(requested_map)

func start_game() -> void:
	if _starting or _page_open() or _selecting: return
	ScreenTransition.run(_show_map_selection)

func _show_map_selection(preferred_id := "") -> void:
	_reload_catalog()
	if not preferred_id.is_empty(): map_selection.select_level(preferred_id)
	_selecting = true
	home.hide()
	$Stage/Bridge.hide()
	map_previews.show()
	map_previews.get_child(0).hide()
	map_selection.open()

func return_home() -> void:
	if _starting: return
	ScreenTransition.run(_show_home)

func _show_home() -> void:
	_selecting = false
	map_selection.hide()
	map_previews.hide()
	$Stage/Bridge.show()
	$Stage/Camera3D.make_current()
	home.show()
	start_button.grab_focus()

func _on_map_changed(definition: MenuMapDefinition) -> void:
	_show_time_of_day(definition.level.time_of_day if definition != null and definition.level != null else null)
	var preview := map_previews.get_child(0)
	if preview.configure(definition):
		preview.activate()
	else:
		preview.hide()
		definition.problem = &"ui.maps.invalid"
		definition.unlocked = false
		map_selection.refresh()
		$Stage/Camera3D.make_current()

## Map selection: the sky, sun and clouds ease into the chosen level's time of day.
const SKY_SECONDS := 0.6
var _sky_motion: Tween
var _night := 0.0
var _sun := 0.0
var _light_text := 0.0
var _stage_defaults := {}
const NIGHT_TEXT := Color(0.93, 0.95, 0.97)
var _text_defaults := {}

func home_root() -> Control: return $Interface/Home

## Light text on a dusk/night page sits on two soft dark fades: the title band
## at the top and the map name / description / actions at the bottom.
func _shade_page(root: Control, amount: float) -> void:
	var holder := root.get_node_or_null("TextShade") as Control
	if holder == null:
		if amount <= 0.0: return
		holder = Control.new()
		holder.name = "TextShade"
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.set_anchors_preset(Control.PRESET_FULL_RECT)
		var top := HudTextPalette.shade_rect(0.55, true)
		top.anchor_right = 1.0
		top.anchor_bottom = 0.24
		holder.add_child(top)
		var bottom := HudTextPalette.shade_rect(0.6, false)
		bottom.anchor_top = 0.62
		bottom.anchor_right = 1.0
		bottom.anchor_bottom = 1.0
		holder.add_child(bottom)
		root.add_child(holder)
		root.move_child(holder, 0)
	holder.modulate.a = amount
	holder.visible = amount > 0.0

## Menu text keeps one colour under the cursor (hover/focus/press); the focus
## underline and slide already mark the selection.
static func _steady_hover(root: Control) -> void:
	if root == null: return
	for button in root.find_children("*", "Button", true, false):
		if "hover_darkens" in button: button.hover_darkens = false
		var base: Color = button.get_theme_color("font_color")
		for key in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			button.add_theme_color_override(key, base)

## Dark skies: the UI's dark-teal text eases toward a light tone so it stays readable,
## with a soft dark outline (same as the level HUD) for bright cloud patches.
func tint_text(root: Control, amount: float) -> void:
	_shade_page(root, amount)
	for control in root.find_children("*", "Control", true, false):
		if not (control is Label or control is Button): continue
		for key in (["font_color"] if control is Label else ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]):
			var id := "%s/%s" % [control.get_instance_id(), key]
			if not _text_defaults.has(id): _text_defaults[id] = control.get_theme_color(key)
			var base: Color = _text_defaults[id]
			# Back to the captured colour (not remove: scenes may author their own overrides).
			control.add_theme_color_override(key, base.lerp(Color(NIGHT_TEXT, base.a), amount))
		control.add_theme_color_override("font_outline_color", Color(HudTextPalette.OUTLINE, HudTextPalette.OUTLINE.a*amount))
		control.add_theme_constant_override("outline_size", HudTextPalette.OUTLINE_SIZE if amount > 0.0 else 0)

func _show_time_of_day(preset: TimeOfDayPreset) -> void:
	var sun := $Stage/Sun as DirectionalLight3D
	var world := $Stage/Environment as WorldEnvironment
	if sun == null or world == null or world.environment == null: return
	if _stage_defaults.is_empty():
		_stage_defaults = {"sun_color": sun.light_color, "sun_energy": sun.light_energy, "sun_rotation": sun.rotation,
			"background": world.environment.background_color, "ambient": world.environment.ambient_light_color,
			"ambient_energy": world.environment.ambient_light_energy}
	world.environment = world.environment.duplicate()
	var clouds: Array[Color] = TimeOfDayPreset.current_clouds if TimeOfDayPreset.current_clouds.size() == 2 else TimeOfDayPreset.default_clouds()
	var defaults := TimeOfDayPreset.default_clouds()
	var from := {"sun_color": sun.light_color, "sun_energy": sun.light_energy, "sun_rotation": sun.rotation,
		"background": world.environment.background_color, "ambient": world.environment.ambient_light_color,
		"ambient_energy": world.environment.ambient_light_energy, "low": clouds[0], "high": clouds[1], "night": _night, "sun": _sun}
	var to := {"sun_color": _stage_defaults.sun_color, "sun_energy": _stage_defaults.sun_energy, "sun_rotation": _stage_defaults.sun_rotation,
		"background": _stage_defaults.background, "ambient": _stage_defaults.ambient, "ambient_energy": _stage_defaults.ambient_energy,
		"low": defaults[0], "high": defaults[1], "night": 0.0, "sun": 0.0, "light_text": 0.0}
	from["light_text"] = _light_text
	if preset != null:
		to = {"sun_color": preset.sun_color, "sun_energy": preset.sun_energy, "sun_rotation": preset.sun_rotation_degrees*PI/180.0,
			"background": preset.background_color, "ambient": preset.ambient_color, "ambient_energy": preset.ambient_energy,
			"low": preset.cloud_low, "high": preset.cloud_high, "night": 1.0 if preset.stars else 0.0, "sun": preset.sun_glow,
			"light_text": 1.0 if preset.hud_light_text else 0.0}
	if _sky_motion != null: _sky_motion.kill()
	_sky_motion = create_tween()
	_sky_motion.tween_method(func(t: float):
		var k := smoothstep(0.0, 1.0, t)
		sun.light_color = (from.sun_color as Color).lerp(to.sun_color, k)
		sun.light_energy = lerpf(from.sun_energy, to.sun_energy, k)
		var ra: Vector3 = from.sun_rotation
		var rb: Vector3 = to.sun_rotation
		sun.rotation = Vector3(lerp_angle(ra.x, rb.x, k), lerp_angle(ra.y, rb.y, k), lerp_angle(ra.z, rb.z, k))
		world.environment.background_color = (from.background as Color).lerp(to.background, k)
		world.environment.ambient_light_color = (from.ambient as Color).lerp(to.ambient, k)
		world.environment.ambient_light_energy = lerpf(from.ambient_energy, to.ambient_energy, k)
		TimeOfDayPreset.set_clouds((from.low as Color).lerp(to.low, k), (from.high as Color).lerp(to.high, k))
		_night = lerpf(from.night, to.night, k)
		RenderingServer.global_shader_parameter_set(&"night_sky", _night)
		_sun = lerpf(from.sun, to.sun, k)
		RenderingServer.global_shader_parameter_set(&"sun_glow", _sun)
		_light_text = lerpf(from.light_text, to.light_text, k)
		tint_text(map_selection, _light_text), 0.0, 1.0, SKY_SECONDS)

func _reload_catalog() -> void:
	catalog.build(LevelCatalog.discover(levels_directory),LevelProgress.snapshot())
	map_selection.configure(catalog.maps)
	for diagnostic in catalog.diagnostics: push_warning("Level catalog: "+diagnostic)

func _refresh_unlocks() -> void:
	catalog.refresh(LevelProgress.snapshot())
	map_selection.refresh()

func _launch_map(definition: MenuMapDefinition, _run_options: Dictionary) -> void:
	# Run options are UI prototypes until their gameplay rules are defined.
	if _starting or _page_open() or not _selecting or ScreenTransition.active: return
	_refresh_unlocks()
	if definition == null or not catalog.maps.has(definition) or not definition.unlocked: return
	if definition.level == null or not ResourceLoader.exists(definition.level_scene):
		push_error("Map selection is missing a playable level")
		return
	_starting = true
	LevelLaunch.difficulty = str(_run_options.get("difficulty", "standard"))
	LevelLaunch.select(definition.level)
	if not ScreenTransition.change_scene(definition.level_scene, &"prepare_for_play"):
		LevelLaunch.clear()
		_starting = false

func _on_transition_finished(error: int) -> void:
	if error != OK and _starting:
		LevelLaunch.clear()
		_starting = false

func open_settings() -> void:
	if _starting or ScreenTransition.active: return
	settings_page.configure(SettingsAdapter.sections(), SettingsAdapter.read(get_viewport()))
	settings_page.open()

func open_progress() -> void:
	if _starting or ScreenTransition.active: return
	progress_page.configure(ProgressCatalog.sections(), {})
	progress_page.open()

func _page_open() -> bool:
	return settings_page.visible or progress_page.visible

func _on_page_visibility_changed(button: Button) -> void:
	if not is_inside_tree(): return
	var active := _page_open()
	home.visible = not active and not _selecting
	map_selection.visible = not active and _selecting
	if _veil_motion != null: _veil_motion.kill()
	veil.show()
	_veil_motion = create_tween().set_ignore_time_scale(true)
	_veil_motion.tween_property(veil, "color:a", settings_veil_alpha if active else 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	if not active:
		if _selecting: map_selection.start_button.grab_focus()
		else: button.grab_focus()
		_veil_motion.tween_callback(veil.hide)

func _exit_tree() -> void:
	if _veil_motion != null: _veil_motion.kill()
