shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 world_position;
#include "res://assets/shaders/cloud_field.gdshaderinc"
#include "res://assets/shaders/cloud_sun.gdshaderinc"

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Follows the sky-mood globals (cloud_low / cloud_high) so the menu's time-of-day
// cycle recolours it; night_sky adds stars in the cloud gaps (larger cells than the
// level's cloud layer, since the menu camera sits much farther away).
global uniform float night_sky;
float star_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	float density = cloud_density(world_position.xz, TIME);
	vec3 soft_clouds = cloud_color(density);
	float horizon = smoothstep(55.0, 155.0, distance(world_position.xz, CAMERA_POSITION_WORLD.xz));
	vec3 color = mix(soft_clouds, mix(cloud_low.rgb, cloud_high.rgb, 0.55), horizon);
	if (night_sky > 0.0) {
		vec2 grid = world_position.xz * 0.45;
		vec2 cell = floor(grid);
		float h = star_hash(cell);
		vec2 at = vec2(star_hash(cell + 17.13), star_hash(cell + 31.71)) * 0.7 + 0.15;
		float size = mix(0.1, 0.22, star_hash(cell + 5.3));
		vec2 q = fract(grid) - at;
		float core = smoothstep(size * 0.55, size * 0.12, length(q));
		float star = step(0.8, h) * core;
		float twinkle = 0.55 + 0.45 * sin(TIME * (1.3 + h * 2.0) + h * 60.0);
		float gap = 1.0 - smoothstep(0.25, 0.65, density);
		color += vec3(0.85, 0.9, 1.0) * star * twinkle * gap * night_sky * (1.0 - horizon);
	}
	ALBEDO = with_sun(color, SCREEN_UV, VIEWPORT_SIZE, density, TIME);
}
