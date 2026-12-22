shader_type canvas_item;

// Animated top surface for liquid fills. Cheap: TIME/UV only, no loops.
uniform vec4 base_color : source_color = vec4(0.3, 0.8, 1.0, 1.0);
uniform float wave_speed = 2.5;
uniform float wave_amount = 0.06;

void fragment() {
	float wave = sin((UV.x * 18.0) + (TIME * wave_speed * 2.0)) * 0.5 + 0.5;
	float edge = UV.y + (wave - 0.5) * wave_amount;
	vec3 col = base_color.rgb * (0.92 + 0.16 * wave);
	col += vec3(pow(wave, 3.0) * 0.18 * smoothstep(0.8, 1.0, edge));
	float alpha = base_color.a * smoothstep(0.0, 0.12, edge) * (0.82 + 0.18 * smoothstep(0.55, 1.0, edge));
	COLOR = vec4(col, alpha);
}
