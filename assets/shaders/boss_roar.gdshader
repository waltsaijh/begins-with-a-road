shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 origin;
uniform vec2 shutter_motion;
uniform float strength;

void fragment() {
	vec2 radial = SCREEN_UV - origin;
	float radius = length(radial * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0));
	float edge = smoothstep(0.055, 0.45, radius);
	vec2 spread = radial * (0.027 * strength * edge);
	vec2 streak = shutter_motion * mix(0.3, 1.0, edge);
	vec3 color = textureLod(screen, SCREEN_UV, 0.0).rgb * 0.28;
	color += textureLod(screen, SCREEN_UV - spread * 0.5, 0.0).rgb * 0.20;
	color += textureLod(screen, SCREEN_UV - spread, 0.0).rgb * 0.14;
	color += textureLod(screen, SCREEN_UV - streak * 0.5, 0.0).rgb * 0.22;
	color += textureLod(screen, SCREEN_UV - streak, 0.0).rgb * 0.16;
	COLOR = vec4(color, 1.0);
}
