shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Canopy of Salt & Glass — Stylized Solarpunk Pelagic Water Shader (GL Compatibility / Android-first).
// Features dual-harmonic swells, scrolling bioluminescent caustics, wave-crest seafoam,
// Fresnel horizon reflections, and live reactivity to `reef_vitality` and `blight_intensity`.

uniform vec4 shallow_color : source_color = vec4(0.14, 0.84, 0.76, 0.90);
uniform vec4 deep_color : source_color = vec4(0.03, 0.30, 0.42, 0.98);
uniform vec4 foam_color : source_color = vec4(0.92, 0.99, 0.97, 1.0);
uniform vec4 blight_color : source_color = vec4(0.58, 0.22, 0.82, 0.95);
uniform float wave_speed : hint_range(0.0, 3.0) = 0.85;
uniform float wave_height : hint_range(0.0, 0.6) = 0.14;
uniform float reef_vitality : hint_range(0.0, 1.0) = 0.65;
uniform float blight_intensity : hint_range(0.0, 1.0) = 0.0;

varying float v_crest;
varying vec2 v_world_xz;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_xz = world_pos.xz;
	float t = TIME * wave_speed;
	float w1 = sin(world_pos.x * 0.28 + t) * cos(world_pos.z * 0.24 + t * 0.8);
	float w2 = sin((world_pos.x + world_pos.z) * 0.52 - t * 1.25) * 0.45;
	float disp = (w1 + w2) * wave_height;
	VERTEX.y += disp;
	v_crest = clamp((w1 + w2) * 0.5 + 0.5, 0.0, 1.0);
}

void fragment() {
	float t = TIME * wave_speed;
	vec2 uv_a = v_world_xz * 0.12 + vec2(t * 0.16, t * 0.11);
	vec2 uv_b = v_world_xz * 0.19 - vec2(t * 0.13, -t * 0.17);
	float caustic = sin(uv_a.x * 6.283 + sin(uv_b.y * 5.0)) * cos(uv_b.x * 6.283 - cos(uv_a.y * 5.0));
	caustic = smoothstep(0.45, 0.92, caustic * 0.5 + 0.5);

	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4);

	// Blend base water palette from bleached grey-teal (low vitality) to vibrant emerald-turquoise (high vitality)
	vec3 bleached_shallow = vec3(0.36, 0.48, 0.50);
	vec3 active_shallow = mix(bleached_shallow, shallow_color.rgb, clamp(reef_vitality * 1.15, 0.0, 1.0));
	active_shallow = mix(active_shallow, blight_color.rgb, blight_intensity * 0.78);

	vec3 water_rgb = mix(deep_color.rgb, active_shallow, clamp(fresnel * 0.85 + 0.32, 0.0, 1.0));
	float foam_mask = smoothstep(0.76, 0.95, v_crest + caustic * 0.22);
	water_rgb = mix(water_rgb, foam_color.rgb, foam_mask * 0.48);

	// Subtle bioluminescent glow on caustic ripples (emerald when healthy, violet under blight)
	vec3 bio_glow = mix(vec3(0.18, 0.95, 0.76), vec3(0.84, 0.36, 1.0), blight_intensity);
	EMISSION = bio_glow * caustic * (0.10 + reef_vitality * 0.16 + blight_intensity * 0.24);
	ALBEDO = water_rgb;
	ROUGHNESS = mix(0.16, 0.34, foam_mask);
	SPECULAR = 0.55;
	ALPHA = mix(deep_color.a, shallow_color.a, clamp(fresnel + foam_mask * 0.2, 0.0, 1.0));
}
