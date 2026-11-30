shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// UV.x is the inward distance from a range boundary in map units.
// UV.y selects an outline (1), a brighter direction marker (2), or a plain fill (0).
uniform vec4 rim : source_color = vec4(0.075, 0.21, 0.22, 0.94);

void fragment() {
	vec4 ink = COLOR;
	float pixel = max(length(vec2(dFdx(UV.x), dFdy(UV.x))), 0.0001);
	if (UV.y > 0.5) {
		float distance_px = abs(UV.x) / pixel;
		float width = UV.y > 1.5 ? 3.8 : 2.8;
		ink = mix(rim, ink, smoothstep(0.65, 1.45, distance_px));
		ink.a *= 1.0 - smoothstep(width - 0.6, width + 0.4, distance_px);
	}
	ALBEDO = ink.rgb;
	ALPHA = ink.a;
}
