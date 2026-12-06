shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 highlight_color : source_color = vec4(0.953, 0.914, 0.804, 0.96);
uniform float highlight_length = 0.50;
uniform float stroke_period = 8.0;
uniform float flow_speed = 0.28;
uniform float line_width = 0.055;
uniform float phase_offset = 0.0;
uniform sampler2D phase_data : filter_nearest, repeat_disable;
uniform sampler2D flow_data : filter_nearest, repeat_disable;
uniform bool data_ready = false;
uniform bool directional_arrows = false;
uniform vec4 route_red : source_color = vec4(0.72, 0.075, 0.065, 0.92);
uniform vec4 arrow_red : source_color = vec4(1.0, 0.29, 0.20, 1.0);

void fragment() {
	if (!data_ready) { discard; }
	vec2 point = UV - vec2(0.5);
	ivec2 flow_size = textureSize(flow_data, 0);
	ivec2 phase_size = textureSize(phase_data, 0);
	int row = int(UV2.x + 0.5);
	// The loading resident has no route data. Never fetch an absent row or let
	// undefined texels control GPU work; each piece occupies exactly 3 texels.
	if (flow_size.x < 4 || row < 0 || row >= flow_size.y) { discard; }
	float stored_count = texelFetch(flow_data, ivec2(0, row), 0).r;
	if (isnan(stored_count) || isinf(stored_count)) { discard; }
	int capacity = (flow_size.x - 1) / 3;
	int count = int(clamp(stored_count, 0.0, float(capacity)));
	float best_alpha = 0.0;
	float best_head = 0.0;
	// Derivatives must be outside the variable-count primitive loop.
	float aa = max(length(fwidth(point))*0.55, 0.0001);
	// Narrow patches retain the 48-piece bound. Wide projected junctions keep
	// every allocated phase instead of truncating a data-dependent piece list.
	for (int i = 0; i < count; i++) {
		vec4 endpoints = texelFetch(flow_data, ivec2(1+i*3, row), 0);
		vec4 info = texelFetch(flow_data, ivec2(2+i*3, row), 0);
		bool dwell = info.x < 0.0;
		float start_strength = dwell ? -info.x-1.0 : info.x;
		vec2 delta = endpoints.zw - endpoints.xy;
		float segment_length = max(length(delta),0.0001);
		vec2 axis = delta/segment_length;
		vec2 relative = point-endpoints.xy;
		float progress = dot(relative,axis);
		bool arc = info.w < 0.0;
		float end_strength = abs(info.w);
		float maximum_width = line_width*0.5*mix(0.4,1.0,max(start_strength,end_strength));
		if (directional_arrows) { maximum_width = 0.19; }
		vec2 center = endpoints.xy+endpoints.zw;
		vec2 radial = point-center;
		vec2 radius_a = endpoints.xy-center;
		float distance = arc ? abs(length(radial)-length(radius_a))
			: abs(relative.x*axis.y-relative.y*axis.x);
		if (dwell) { distance = length(relative); }
		if (distance > maximum_width+aa) { continue; }
		vec4 clips = texelFetch(flow_data, ivec2(3+i*3,row), 0);
		// Partition the shared join without fading its seam. The outer strip
		// silhouette and genuine round termini retain their antialiasing.
		if (dot(clips.xy,clips.xy) > 0.5) {
			if (dot(relative,clips.xy) < -0.00001) { continue; }
		} else if (progress < 0.0) {
			distance = max(distance,length(relative));
		}
		if (dot(clips.zw,clips.zw) > 0.5) {
			if (dot(point-endpoints.zw,clips.zw) > 0.00001) { continue; }
		} else if (progress > segment_length) {
			distance = max(distance,length(point-endpoints.zw));
		}
		float t = clamp(progress/segment_length,0.0,1.0);
		if (arc) {
			vec2 radius_b = endpoints.zw-center;
			float direction = sign(radius_a.x*radius_b.y-radius_a.y*radius_b.x);
			float angle = dot(radial,radial) > 0.00000001
				? atan(radius_a.x*radial.y-radius_a.y*radial.x,dot(radius_a,radial))*direction : 0.0;
			t = clamp(angle/1.57079632679,0.0,1.0);
		}
		// Ease only the style: the complete-trip animation clock stays linear.
		float strength = mix(start_strength,end_strength,smoothstep(0.0,1.0,t));
		float local_progress = mix(fract(info.y),fract(info.z),t)*4.0-0.5;
		if (directional_arrows) {
			// Periodic arrowheads advance along the continuously visible route.
			float phase = mod(floor(info.y)+local_progress-TIME*flow_speed*0.55,1.65);
			float head_width = 0.19*(1.0-clamp(phase/0.31,0.0,1.0));
			float shaft = 1.0-smoothstep(0.067-aa,0.067+aa,distance);
			float head = (dwell ? 0.0 : 1.0-smoothstep(0.31-aa,0.31+aa,phase))
				* (1.0-smoothstep(head_width-aa,head_width+aa,distance));
			best_alpha = max(best_alpha,max(shaft*route_red.a,head*arrow_red.a));
			best_head = max(best_head,head);
			continue;
		}
		float width = line_width*0.5*mix(0.4,1.0,strength);
		float coverage = 1.0-smoothstep(width-aa,width+aa,distance);
		if (coverage <= 0.0) { continue; }
		if (dwell) { local_progress = fract(info.y)*4.0-0.5; }
		float along = mod(TIME*flow_speed+phase_offset-floor(info.y)-local_progress,stroke_period);
		// Nearest complete-trip arrival, in constant work even after many merges.
		ivec2 phase_at = ivec2(int(floor(along)),int(floor(info.z)));
		if (phase_at.x < 0 || phase_at.x >= phase_size.x || phase_at.y < 0 || phase_at.y >= phase_size.y) { continue; }
		vec4 packed_gap = round(texelFetch(phase_data, phase_at, 0)*255.0);
		vec2 gap = vec2(dot(packed_gap.rg,vec2(1.0,256.0)),dot(packed_gap.ba,vec2(1.0,256.0)));
		float distance_to_light = min(gap.x+fract(along),gap.y-fract(along));
		if (dwell) {
			float duration = (fract(info.z)-fract(info.y))*4.0;
			distance_to_light = min(max(0.0,gap.x+fract(along)-duration),gap.y-fract(along));
		}
		// The entire stroke fades at both ends. Outside it, there is no base line.
		float envelope = 1.0-smoothstep(0.0,highlight_length*0.5,distance_to_light);
		float opacity = coverage*highlight_color.a*mix(0.45,1.0,strength)*envelope;
		// A union, never alpha-over: crossing pieces cannot darken a junction.
		best_alpha = max(best_alpha,opacity);
	}
	ALBEDO = directional_arrows ? mix(route_red.rgb,arrow_red.rgb,best_head) : highlight_color.rgb;
	ALPHA = best_alpha;
}
