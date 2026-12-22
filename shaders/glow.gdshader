shader_type canvas_item;

// Soft radial pulse glow from center.
uniform vec4 glow_color : source_color = vec4(1.0, 0.75, 0.3, 1.0);
uniform float intensity = 0.8;
uniform float pulse_speed = 2.0;

void fragment() {
	float dist = length(UV - vec2(0.5));
	float a = pow(clamp(1.0 - dist * 2.0, 0.0, 1.0), 2.0) * (0.75 + 0.25 * sin(TIME * pulse_speed));
	COLOR = vec4(glow_color.rgb, a * intensity);
}
