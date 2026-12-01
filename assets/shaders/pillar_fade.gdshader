shader_type spatial;
// Opaque colour fade from the prototype's cliff_fade shader avoids rock sorting.
// Also the Art Slice G distant islands (distant_island.tres): haze > 0 tints them
// toward the cloud colour with depth and bob > 0 floats them; their fade band is
// pushed far below so they never dissolve. One shader, one set of programs.
render_mode diffuse_lambert, specular_disabled, cull_disabled, fog_disabled;
uniform vec4 stone_color : source_color = vec4(0.431, 0.518, 0.600, 1.0);
uniform float cloud_height = -4.0;
uniform float cloud_top = -2.0;
uniform float support_growth : hint_range(0.0, 1.0) = 1.0;
// Cloud shadows drifting over the stone (islands far off do not take them).
uniform float cloud_shadow_amount : hint_range(0.0, 1.0) = 1.0;
// Distant islands: depth haze toward the cloud colour, and a slow vertical bob.
uniform float haze : hint_range(0.0, 0.9) = 0.0;
uniform float bob = 0.0;
varying vec3 world_position;
varying float local_height;
#include "res://assets/shaders/cloud_field.gdshaderinc"
#include "res://assets/shaders/cloud_shadow.gdshaderinc"
#include "res://assets/shaders/cel_light.gdshaderinc"
void vertex() {
	// Extend/retract below the stationary attachment to the tile foundation.
	VERTEX.y = -0.37 + (VERTEX.y + 0.37) * support_growth;
	local_height = VERTEX.y;
	float phase = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.21;
	VERTEX.y += sin(TIME * 0.35 + phase) * bob;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float n = cloud_density(world_position.xz, TIME);
	float fade = 1.0 - smoothstep(cloud_height, cloud_top, local_height + (n - 0.5) * 0.3);
	float h = step(0.0001, haze) * clamp(haze + smoothstep(-0.8, -4.0, world_position.y) * 0.45, 0.0, 0.9);
	float shade = 1.0 - cloud_shadow(world_position, TIME) * cloud_shadow_amount;
	ALBEDO = stone_color.rgb * COLOR.rgb * (1.0 - fade) * (1.0 - h) * shade;
	EMISSION = cloud_color(n) * fade + cloud_color(0.85) * h * 0.92;
	ROUGHNESS = 1.0;
}
