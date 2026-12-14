class_name HudTextPalette
extends RefCounted
## Light text for the transparent top HUD row over dark (night) clouds. Only
## colour overrides on existing controls; no backdrop, theme swap or new nodes.
## Covers the timeline, gold, speed/pause, integrity/boss, held-relic counts and
## the new-enemy notification. Pause menu, cards and dialogs keep their own panels.
const TEXT := Color(0.9, 0.94, 0.96)
const MUTED := Color(0.72, 0.8, 0.86)
const HOVER := Color(1, 1, 1)
const BOSS := Color(1, 0.72, 0.66)

## Light text over dusk/night clouds gets a soft dark outline so it reads on
## bright patches (orange dusk clouds, stars) as well as dark ones.
const OUTLINE := Color(0.07, 0.09, 0.15, 0.85)
const OUTLINE_SIZE := 4
## Soft dark fade behind the top row (dusk/night only), under every HUD layer.
const SHADE := Color(0.06, 0.08, 0.14)
const SHADE_ALPHA := 0.5
const SHADE_HEIGHT := 130.0
## Night wave dots read as hollow rings; the current one stays solid TEXT.
const DOT_FILL := Color(0.2, 0.25, 0.36)
## integrity.svg is stroked in #527b7d and Button icon colours multiply, so a
## plain light colour cannot brighten it; this >1 multiplier maps it to TEXT.
const INTEGRITY_ICON := Color(TEXT.r / 0.322, TEXT.g / 0.482, TEXT.b / 0.49)

static func apply_light(session: Node) -> void:
	if session.get_node_or_null("HudShade") == null:
		var layer := CanvasLayer.new()
		layer.name = "HudShade"
		layer.layer = 4
		var top := shade_rect(SHADE_ALPHA, true)
		top.anchor_right = 1.0
		top.offset_bottom = SHADE_HEIGHT
		layer.add_child(top)
		session.add_child(layer)
	var hud := session.get_node_or_null("LevelHUD")
	if hud != null and "light_callouts" in hud:
		hud.light_callouts = true
		for action: Button in hud.start_callouts:
			if is_instance_valid(action): action.use_light_palette()
	var timeline := session.get_node_or_null("LevelHUD/Header/WaveTimeline") as WaveTimeline
	if timeline != null: timeline.set_palette(TEXT, MUTED, TEXT, DOT_FILL, OUTLINE)
	_text(session.get_node_or_null("LevelHUD/Header/Balance/Amount"))
	for path in ["LevelHUD/Header/Actions/Speed", "LevelHUD/Header/Actions/Pause"]:
		_icons(session.get_node_or_null(path))
	var status: Node = session.get("run_status")
	if status != null:
		var integrity := status.get_node_or_null("Integrity") as Button
		_text(integrity)
		if integrity != null:
			for key in ["icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color"]:
				integrity.add_theme_color_override(key, INTEGRITY_ICON)
		var boss := status.get_node_or_null("Boss") as Label
		if boss != null:
			boss.add_theme_color_override("font_color", BOSS)
			outline(boss)
	var relics: Node = session.get("relic_choice")
	if relics != null:
		relics.count_color = TEXT
		_text(relics.get_node("RelicBar/Toggle"))
		for count in relics.get_node("RelicBar/Scroll/Items").find_children("*", "Label", true, false):
			count.add_theme_color_override("font_color", TEXT)
			outline(count)
	var intel: Node = session.get("enemy_intelligence")
	if intel != null:
		var toggle := intel.get_node("Screen/Toggle") as Button
		var ink := Color("#426f70")
		var bright := Color(TEXT.r / ink.r, TEXT.g / ink.g, TEXT.b / ink.b)
		for key in ["icon_normal_color", "icon_focus_color", "icon_hover_color", "icon_pressed_color"]:
			toggle.add_theme_color_override(key, bright)

static func _text(control: Control) -> void:
	if control == null: return
	for key in ["font_color", "font_focus_color", "font_pressed_color"]:
		control.add_theme_color_override(key, TEXT)
	control.add_theme_color_override("font_hover_color", HOVER)
	outline(control)

## A full-width dark fade: from the top edge down (top) or from the bottom up.
static func shade_rect(alpha: float, top: bool) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(SHADE, alpha))
	gradient.set_color(1, Color(SHADE, 0.0))
	gradient.add_point(0.45, Color(SHADE, alpha*0.7))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 4
	texture.height = 64
	texture.fill_from = Vector2(0.5, 0.0 if top else 1.0)
	texture.fill_to = Vector2(0.5, 1.0 if top else 0.0)
	var rect := TextureRect.new()
	rect.name = "Shade"
	rect.texture = texture
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect

static func outline(control: Control, color := OUTLINE) -> void:
	if control == null: return
	control.add_theme_color_override("font_outline_color", color)
	control.add_theme_constant_override("outline_size", OUTLINE_SIZE)

static func _icons(button: Button) -> void:
	if button == null: return
	button.add_theme_color_override("icon_normal_color", Color(TEXT, 0.85))
	button.add_theme_color_override("icon_focus_color", Color(TEXT, 0.85))
	button.add_theme_color_override("icon_hover_color", HOVER)
	button.add_theme_color_override("icon_pressed_color", Color(TEXT, 0.55))
	button.add_theme_color_override("icon_disabled_color", Color(MUTED, 0.3))
