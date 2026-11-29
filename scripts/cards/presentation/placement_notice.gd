extends Label
## One short, non-interactive reason at the rejected placement, shared by click/drag.
const MESSAGES := {
	"此處會封死通往終點的道路":"placement.reason.route",
	"道路尚未連通：所有入口都必須能抵達終點":"placement.reason.route",
	"兵營必須覆蓋既有道路，前方必須保留合法士兵駐點":"placement.reason.barracks",
	"兵營錨點必須覆蓋既有道路":"placement.reason.barracks",
	"兵營駐點必須是道路":"placement.reason.home",
	"兵營駐點必須保留可通行道路":"placement.reason.home",
	"地塊與已建防禦塔或石地重疊":"placement.reason.overlap",
	"此處已被防禦塔占用":"placement.reason.overlap",
	"卡片範圍與障礙物或防禦塔重疊":"placement.reason.overlap",
	"預擺防禦塔互相重疊":"placement.reason.overlap",
	"不能占用起點或終點":"placement.reason.endpoint",
	"地塊不能覆蓋起點或終點":"placement.reason.endpoint",
	"不能占用基地範圍":"placement.reason.base",
	"兵營或駐點不能占用基地範圍":"placement.reason.base",
	"超出可建造範圍":"placement.reason.outside",
	"防禦塔必須完整放在地塊上":"placement.reason.ground",
}
var _anchor := Vector3.ZERO
var _started_at := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size",16)
	add_theme_color_override("font_color",Color("fff1dc"))
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.24,0.12,0.10,0.94)
	background.set_corner_radius_all(4)
	background.content_margin_left = 12
	background.content_margin_right = 12
	background.content_margin_top = 8
	background.content_margin_bottom = 8
	add_theme_stylebox_override("normal",background)
	clear()

func present(reason: String, world: Vector3) -> void:
	text = tr(MESSAGES.get(reason,"placement.reason.failed")) if reason.is_empty() or MESSAGES.has(reason) else reason
	_anchor = world
	_started_at = Time.get_ticks_msec()
	modulate.a = 1.0
	show()
	set_process(true)
	_process(0)

func clear() -> void:
	hide()
	set_process(false)

func _process(_delta: float) -> void:
	var age := float(Time.get_ticks_msec()-_started_at)/1000.0
	if age >= 2.6:
		clear()
		return
	var viewport := get_viewport_rect().size
	size = Vector2(minf(360,viewport.x-24),0)
	var camera := get_viewport().get_camera_3d()
	var point := viewport*Vector2(0.5,0.65)
	if camera != null and not camera.is_position_behind(_anchor): point = camera.unproject_position(_anchor)
	position = (point-Vector2(size.x*0.5,size.y+32)).clamp(Vector2(12,72),Vector2(maxf(12,viewport.x-size.x-12),maxf(72,viewport.y-size.y-100)))
	modulate.a = clampf((2.6-age)/0.25,0,1)
