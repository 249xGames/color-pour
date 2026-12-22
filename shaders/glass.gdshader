shader_type canvas_item;

// Diagonal glass highlight + fake edge fresnel. Transparent, additive-friendly.
uniform float strength = 0.16;

void fragment() {
	float d = UV.x * 0.7 + UV.y;
	float hl = smoothstep(0.32, 0.48, d) * smoothstep(0.68, 0.52, d);
	float ex = pow(abs(UV.x - 0.5) * 2.0, 3.0);
	float ey = pow(abs(UV.y - 0.5) * 2.0, 3.0);
	COLOR = vec4(1.0, 1.0, 1.0, (hl * 0.9 + ex * 0.25 + ey * 0.2) * strength);
}
