#include "res://assets/shaders/cloud_shadow.gdshaderinc"
#include "res://assets/shaders/cel_light.gdshaderinc"
varying vec3 shadow_world;
varying vec2 surface_response;
// Darkening (0 = unchanged), e.g. a disabled tower using its own copy of the
// shared material. A plain uniform: WebGL ignores instance uniforms here, and a
// copy of the same shader adds no program, only another uniform value.
uniform float dim = 0.0;
// Dusk / night (enemy_lantern.gd): enemy copies of the shared material set lantern = 1,
// as if a lantern hung above each one. TimeOfDayPreset fades the lantern_light global
// in with the lamps. A warm, banded light from above keeps characters readable
// against dark roads; everything else keeps lantern = 0.
uniform float lantern = 0.0;
global uniform float lantern_light;
const vec3 LANTERN_COLOR = vec3(1.0, 0.72, 0.42);

// COLOR: palette. UV.y / UV2: rigid pivot. CUSTOM0: signed limb amplitude,
// body bob, body sway, keyframe intervals + 1. Zero w means static geometry.
// INSTANCE_CUSTOM.xy: phase and movement blend (only animated MultiMeshes).
void vertex() {
	surface_response = CUSTOM1.xy;
#ifdef ENEMY_RIGID_CLIP
	int count = textureSize(joint_frames, 0).x;
	float frame = fract(INSTANCE_CUSTOM.x / TAU) * float(count);
	int index = int(frame);
	int part = int(CUSTOM0.x);
	mat4 first = joint_pose(index, part);
	mat4 next = joint_pose((index + 1) % count, part);
	VERTEX = mix((first * vec4(VERTEX, 1.)).xyz, (next * vec4(VERTEX, 1.)).xyz, fract(frame));
	NORMAL = normalize(mix(mat3(first) * NORMAL, mat3(next) * NORMAL, fract(frame)));
#else
	if (CUSTOM0.w > 0.0) {
		float stride = sin(INSTANCE_CUSTOM.x) * INSTANCE_CUSTOM.y;
		float intervals = CUSTOM0.w - 1.0;
		if (intervals > 0.0) {
			float frame = INSTANCE_CUSTOM.x * intervals / TAU;
			float step_angle = TAU / intervals;
			stride = mix(sin(floor(frame)*step_angle), sin((floor(frame)+1.0)*step_angle), fract(frame));
		}
		float angle = stride * CUSTOM0.x;
		float c = cos(angle);
		float s = sin(angle);
		vec3 pivot = vec3(UV2.x, UV2.y, UV.y);
		vec3 p = VERTEX - pivot;
		p.yz = mat2(vec2(c, s), vec2(-s, c)) * p.yz;
		VERTEX = p + pivot;
		NORMAL.yz = mat2(vec2(c, s), vec2(-s, c)) * NORMAL.yz;
		float roll = stride * CUSTOM0.z;
		c = cos(roll);
		s = sin(roll);
		VERTEX.xy = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xy;
		NORMAL.xy = mat2(vec2(c, s), vec2(-s, c)) * NORMAL.xy;
		VERTEX.y += abs(stride) * CUSTOM0.y;
	}
#endif
	shadow_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = COLOR.rgb * (1.0 - dim) * (1.0 - cloud_shadow(shadow_world, TIME));
	float lit = lantern * lantern_light;
	if (lit > 0.0) {
		// Lit from above: heads, shoulders and backs (what the high camera sees most)
		// take the full light, sides a middle band and undersides little.
		float up = dot(NORMAL, normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz));
		EMISSION += ALBEDO * LANTERN_COLOR * lit * (0.12 + 0.33 * smoothstep(-0.25, -0.15, up) + 0.5 * smoothstep(0.45, 0.55, up));
	}
	ROUGHNESS = surface_response.x;
	SPECULAR = surface_response.y;
}
