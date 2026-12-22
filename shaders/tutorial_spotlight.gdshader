shader_type canvas_item;
// Dim layer with a soft elliptical spotlight hole for the tutorial tour.
// hole_center / hole_radii are in UV space; alpha fades out inside the hole.
uniform vec2 hole_center = vec2(0.5, 0.5);
uniform vec2 hole_radii = vec2(0.20, 0.15);
uniform float dim_alpha = 0.45;

void fragment() {
	vec2 d = (UV - hole_center) / max(hole_radii, vec2(0.001));
	float dist = length(d);
	float a = dim_alpha * smoothstep(1.0, 1.3, dist);
	COLOR = vec4(vec3(0.05, 0.05, 0.12), a);
}
