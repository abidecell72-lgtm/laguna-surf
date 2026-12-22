shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;

// Laguna Surf — Riptide GP2-Style Glossy Stadium Ocean Shader (Godot 4.8 GL Compatibility)
// Features:
// - Dual-layer scrolling seamless water normal map (real crisp organic ripples)
// - Dynamic track curve bending (matches curved stadium seawalls & turns!)
// - Submerged stadium pool grid lines visible subtly through the center channel
// - Sky + grandstand + overhead steel dome rib reflection streaks
// - Glowing red/amber portal light reflection shimmer + warm floodlight streaks
// - 4-octave Gerstner swells + wake normal distortion + seawall breaking foam

uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap;

uniform float scroll_z = 0.0;
uniform float wave_time = 0.0;
uniform float wave_amp = 0.72;
uniform float track_curve = 0.0;
uniform float boat_x = 0.0;
uniform float boat_y = 0.0;
uniform float boost_amount = 0.0;
uniform float stadium_glow = 0.45;
uniform float portal_glow = 0.35;

// Dynamic stadium lighting moods (blended smoothly by main.gd)
uniform vec3 deep_color : source_color = vec3(0.045, 0.145, 0.255);
uniform vec3 mid_color : source_color = vec3(0.075, 0.285, 0.440);
uniform vec3 crest_color : source_color = vec3(0.240, 0.540, 0.680);
uniform vec3 sky_horizon : source_color = vec3(0.560, 0.740, 0.900);
uniform vec3 sky_top : source_color = vec3(0.140, 0.360, 0.680);
uniform vec3 fog_color : source_color = vec3(0.460, 0.640, 0.800);
uniform vec3 sun_color : source_color = vec3(1.000, 0.940, 0.820);
uniform vec3 sun_dir = vec3(0.32, 0.52, -0.79);

varying vec3 v_world_pos;
varying float v_wave_h;
varying float v_crest_sharp;
varying float v_local_x;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x),
		f.y
	);
}

// Track centerline curve offset matching main.gd get_curve_x(z)!
float curve_offset(float z_cam) {
	float z_ahead = min(0.0, z_cam);
	return track_curve * z_ahead * z_ahead * 0.00145;
}

// 4-Octave Gerstner wave height (must match main.gd get_wave_height!)
float sample_wave(float x, float z_world, float t) {
	float p1 = (x * 0.125 + z_world * 0.088) + t * 2.15;
	float p2 = (-x * 0.082 + z_world * 0.155) + t * 2.85;
	float p3 = (x * 0.235 - z_world * 0.195) + t * 3.45;
	float p4 = (x * 0.045 + z_world * 0.310) - t * 4.00;

	float g1 = (sin(p1) + 0.24 * sin(2.0 * p1)) * 0.46;
	float g2 = (sin(p2) + 0.20 * sin(2.0 * p2)) * 0.26;
	float g3 = sin(p3) * 0.16;
	float g4 = sin(p4) * 0.12;
	return (g1 + g2 + g3 + g4) * wave_amp;
}

void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	float zw = wp.z - scroll_z;
	float cx = curve_offset(wp.z);
	float local_x = wp.x - cx;
	float h = sample_wave(local_x, zw, wave_time);

	// Gerstner horizontal pinch near crests for sharp rolling ridges
	float p1 = (local_x * 0.125 + zw * 0.088) + wave_time * 2.15;
	float pinch = cos(p1) * 0.26 * wave_amp;
	VERTEX.x -= pinch * 0.65;
	VERTEX.z -= pinch * 0.45;
	VERTEX.y += h;

	v_wave_h = h;
	v_local_x = local_x;
	v_crest_sharp = clamp((h / max(0.01, wave_amp) + 0.16) * 0.98, 0.0, 1.25);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = vec2(v_local_x, v_world_pos.z - scroll_z);
	vec3 V = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	vec3 L = normalize(sun_dir);

	// Analytic Gerstner swell slope
	float eps = 0.48;
	float h0 = sample_wave(p.x, p.y, wave_time);
	float hx = sample_wave(p.x + eps, p.y, wave_time);
	float hz = sample_wave(p.x, p.y + eps, wave_time);
	float dhx = (hx - h0) / eps;
	float dhz = (hz - h0) / eps;

	// Dual-layer seamless water normal map (sharp glossy micro-ripples)
	vec2 uv1 = p * 0.058 + vec2(wave_time * 0.036, wave_time * 0.052);
	vec2 uv2 = vec2(p.x * 0.042 - p.y * 0.032, p.x * 0.032 + p.y * 0.042) + vec2(-wave_time * 0.028, wave_time * 0.038);
	vec3 n1 = texture(normal_map, uv1).rgb * 2.0 - 1.0;
	vec3 n2 = texture(normal_map, uv2).rgb * 2.0 - 1.0;
	vec2 ripple = (n1.xy + n2.xy) * 0.46;

	// Dynamic Wake Normal Distortion right behind the hydroplane hull
	float wake_foam = 0.0;
	if (v_world_pos.z > 0.8 && v_world_pos.z < 36.0 && boat_y < 1.9) {
		float behind = v_world_pos.z - 0.8;
		float spread = 0.82 + behind * 0.25;
		float dx_b = v_world_pos.x - boat_x;
		float adx = abs(dx_b);
		float v_edge = abs(adx - spread * 0.68);
		float wn = vnoise(vec2(v_world_pos.x * 1.45, p.y * 1.1 + wave_time * 2.6));
		float v_arm = exp(-v_edge * 2.1) * smoothstep(36.0, 2.0, v_world_pos.z) * (0.64 + 0.46 * wn);
		float center_jet = exp(-adx * adx * 1.55) * smoothstep(18.0, 0.8, v_world_pos.z) * (0.82 + boost_amount * 0.48);
		float air_fade = smoothstep(1.9, 0.1, boat_y);
		wake_foam = clamp((v_arm * 0.85 + center_jet * 0.92) * air_fade, 0.0, 0.96);

		float dir_sign = dx_b >= 0.0 ? 1.0 : -1.0;
		ripple.x += dir_sign * v_arm * 0.56 * air_fade;
		ripple.y += center_jet * 0.28 * air_fade;
	}

	vec3 N = normalize(vec3(-(dhx + ripple.x), 1.0, -(dhz + ripple.y)));

	// Depth gradient following the curved arena channel
	float abs_x = abs(v_local_x);
	float channel = smoothstep(20.0, 4.8, abs_x);

	// Subsurface glossy slate-blue water body
	float crest_f = smoothstep(-0.34 * wave_amp, 0.82 * wave_amp, v_wave_h);
	vec3 water = mix(deep_color, mid_color, 0.24 + 0.56 * channel + 0.20 * crest_f);
	water = mix(water, crest_color, crest_f * (0.28 + 0.34 * channel));

	// Subtle submerged stadium concrete pool floor grid lines (Riptide GP2 cue!)
	float gx = abs(fract(v_local_x * 0.125 + 0.5) - 0.5);
	float gz = abs(fract(p.y * 0.08 + 0.5) - 0.5);
	float pool_grid = (1.0 - smoothstep(0.0, 0.032, min(gx, gz))) * 0.12 * channel;
	water = mix(water, deep_color * 0.62, pool_grid);

	// Subtle underwater caustics
	float c1 = abs(vnoise(p * 0.38 + vec2(wave_time * 0.16, 0.0)) - 0.5);
	float c2 = abs(vnoise(p * 0.44 - vec2(0.0, wave_time * 0.20)) - 0.5);
	float caust = (1.0 - smoothstep(0.0, 0.14, min(c1, c2))) * 0.16 * channel;
	water += crest_color * caust;

	// Clean dashed stadium racing-lane guide lines curving with track!
	float edge_line = smoothstep(0.32, 0.05, abs(abs_x - 13.8)) * 0.24;
	water += vec3(0.96, 0.98, 1.0) * edge_line * step(0.55, fract(p.y * 0.055));

	// Crisp breaking whitecaps on tall rolling wave peaks
	float fn = vnoise(p * 0.68 + vec2(wave_time * 0.18, wave_time * 0.46));
	float whitecap = smoothstep(0.46, 0.88, v_crest_sharp + (fn - 0.5) * 0.44);
	water = mix(water, vec3(0.94, 0.97, 1.00), clamp(whitecap * 0.54, 0.0, 0.72));

	// Seawall surf foam along curved concrete stadium embankments
	float wall_dist = abs(abs_x - 19.2);
	float wall_noise = vnoise(vec2(p.y * 0.55, wave_time * 1.5));
	float wall_foam = exp(-wall_dist * 1.4) * (0.50 + 0.50 * wall_noise);
	water = mix(water, vec3(0.92, 0.96, 1.00), clamp(wall_foam * 0.78, 0.0, 0.84));

	// Schlick Fresnel reflection: Bright Sky + Curved Steel Arch Ribs + Grandstands!
	float ndv = max(dot(N, V), 0.0);
	float fres = clamp(0.10 + 0.78 * pow(1.0 - ndv, 3.1), 0.10, 0.82);
	vec3 R = reflect(-V, N);
	vec3 sky_refl = mix(sky_horizon, sky_top, clamp(R.y * 1.35, 0.0, 1.0));
	// Curved overhead stadium rib bands reflected subtly in the water
	float rib_refl = pow(max(0.0, sin((p.y + R.z * 18.0) * 0.14)), 14.0);
	sky_refl = mix(sky_refl, sky_refl * 0.55, rib_refl * 0.30 * smoothstep(0.15, 0.65, R.y));
	// Side grandstand band reflection near grazing horizon
	float stand_band = smoothstep(0.02, 0.18, abs(R.x)) * (1.0 - smoothstep(0.04, 0.32, R.y));
	sky_refl = mix(sky_refl, sky_refl * 0.50, stand_band * 0.48);

	// Warm glowing stadium floodlight streaks shimmering across side ripples
	float fl_pattern = pow(max(0.0, sin(p.y * 0.095)), 10.0);
	float side_refl = smoothstep(9.5, 19.2, abs_x) * clamp(1.0 - abs(R.y - 0.16) * 3.0, 0.0, 1.0);
	vec3 flood_refl = vec3(1.0, 0.86, 0.56) * fl_pattern * side_refl * stadium_glow * (1.65 + ndv * 0.4);

	// Signature red/orange portal start/gantry reflection shimmering in the center channel!
	float ahead_band = smoothstep(-10.0, -34.0, v_world_pos.z) * smoothstep(-145.0, -52.0, v_world_pos.z);
	float center_lane = exp(-v_local_x * v_local_x * 0.025);
	float portal_ripple = 0.58 + 0.42 * sin(p.y * 0.38 + wave_time * 3.2 + ripple.x * 5.0);
	vec3 portal_refl = vec3(1.0, 0.24, 0.18) * ahead_band * center_lane * portal_ripple * portal_glow;

	vec3 col = mix(water, sky_refl, fres) + flood_refl + portal_refl;

	// Sharp dual-lobe GGX-style sun glint trail
	vec3 H = normalize(L + V);
	float ndh = max(dot(N, H), 0.0);
	float spec_tight = pow(ndh, 210.0) * 1.15;
	float spec_broad = pow(ndh, 28.0) * 0.14;
	col += sun_color * (spec_tight + spec_broad);

	// Composite hydrojet rooster-tail + V-wake foam
	col = mix(col, vec3(0.95, 0.98, 1.0), wake_foam);

	// Atmospheric distance fog
	float dist = length(v_world_pos.xz - CAMERA_POSITION_WORLD.xz);
	float fog = clamp(1.0 - exp(-pow(dist * 0.0046, 1.5)), 0.0, 0.90);
	col = mix(col, fog_color, fog);

	ALBEDO = col;
}
