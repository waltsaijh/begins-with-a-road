// Midday sun over the cloud sea (TimeOfDayPreset.sun_glow sets the sun_glow global).
// The camera looks down at the clouds, so the sun is drawn in screen space, low in
// the upper-right corner: a bright disc, a warm halo that bleaches nearby clouds and
// the sky gaps around it, and slow soft rays. sun_glow 0 leaves the colour untouched.
global uniform float sun_glow;
const vec2 SUN_AT = vec2(0.89, 0.11);
vec3 with_sun(vec3 color, vec2 screen_uv, vec2 viewport, float density, float clock) {
	if (sun_glow <= 0.0) return color;
	vec2 d = (screen_uv - SUN_AT) * vec2(viewport.x / viewport.y, 1.0);
	float r = length(d);
	float angle = atan(d.y, d.x);
	float rays = pow(0.5 + 0.5 * sin(angle * 9.0 + clock * 0.06), 6.0) * 0.65
		+ pow(0.5 + 0.5 * sin(angle * 5.0 - clock * 0.04 + 1.7), 8.0) * 0.35;
	// Warm wash: cloud tops near the sun turn golden, the sky gaps pale.
	float halo = exp(-r * 4.0);
	float shafts = rays * exp(-r * 2.6) * 0.45;
	vec3 warm = mix(vec3(1.0, 0.9, 0.62), vec3(1.0, 0.95, 0.78), density);
	color = mix(color, warm, clamp(halo * 0.8 + shafts, 0.0, 1.0) * sun_glow);
	// The sun itself: pale-yellow rim, white-hot core.
	float rim = smoothstep(0.1, 0.075, r);
	float disc = smoothstep(0.068, 0.06, r);
	color = mix(color, vec3(1.0, 0.92, 0.6), rim * 0.7 * sun_glow);
	color = mix(color, vec3(1.0, 0.99, 0.9), disc * sun_glow);
	return color;
}
