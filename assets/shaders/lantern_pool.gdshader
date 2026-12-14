shader_type spatial;
// The small patch of light the lantern above an enemy throws on the road (enemy_lantern.gd).
// Two flat bands like the cel-lit torch pools, added on top of the road; scaled by
// the lantern_light global so it fades in and out with the dusk / night presets.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
global uniform float lantern_light;
const vec3 POOL_COLOR = vec3(1.0, 0.6, 0.28);

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float outer = 1.0 - smoothstep(0.9, 1.0, r);
	float inner = 1.0 - smoothstep(0.5, 0.58, r);
	ALBEDO = POOL_COLOR * (0.14 * outer + 0.1 * inner) * lantern_light;
}
