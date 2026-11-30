shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 world_position;
#include "res://assets/shaders/cloud_field.gdshaderinc"
#include "res://assets/shaders/cloud_sun.gdshaderinc"
// Night sky (TimeOfDayPreset.stars sets the night_sky global to 1): twinkling stars
// in the cloud gaps; the larger ones carry a small four-point sparkle.
global uniform float night_sky;
// Star cells per world unit; the far-off menu camera uses larger cells (0.45).
uniform float star_density = 1.6;
// Share of cells holding a star, and how strong the four-point sparkle is.
uniform float star_threshold : hint_range(0.0, 1.0) = 0.84;
uniform float star_rays : hint_range(0.0, 1.0) = 0.7;
// Main menu: past horizon_start the clouds flatten into one sky-mood colour (and
// lose their stars) by horizon_end. 0 keeps the level's plain cloud field.
uniform float horizon_start = 0.0;
uniform float horizon_end = 0.0;
float star_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float density = cloud_density(world_position.xz, TIME);
	float horizon = step(0.0001, horizon_end) * smoothstep(horizon_start, horizon_end, distance(world_position.xz, CAMERA_POSITION_WORLD.xz));
	vec3 color = mix(cloud_color(density), mix(cloud_low.rgb, cloud_high.rgb, 0.55), horizon);
	if (night_sky > 0.0) {
		vec2 grid = world_position.xz * star_density;
		vec2 cell = floor(grid);
		float h = star_hash(cell);
		vec2 at = vec2(star_hash(cell + 17.13), star_hash(cell + 31.71)) * 0.7 + 0.15;
		float size = mix(0.09, 0.2, star_hash(cell + 5.3));
		vec2 q = fract(grid) - at;
		float core = smoothstep(size * 0.55, size * 0.15, length(q));
		float rays = smoothstep(size * 0.18, 0.0, abs(q.x)) * smoothstep(size * 1.6, 0.0, abs(q.y))
			+ smoothstep(size * 0.18, 0.0, abs(q.y)) * smoothstep(size * 1.6, 0.0, abs(q.x));
		float star = step(star_threshold, h) * clamp(core + rays * step(0.16, size) * star_rays, 0.0, 1.0);
		float twinkle = 0.55 + 0.45 * sin(TIME * (1.3 + h * 2.0) + h * 60.0);
		float gap = 1.0 - smoothstep(0.2, 0.6, density);
		color += vec3(0.85, 0.9, 1.0) * star * twinkle * gap * night_sky * (1.0 - horizon);
	}
	ALBEDO = with_sun(color, SCREEN_UV, VIEWPORT_SIZE, density, TIME);
}
