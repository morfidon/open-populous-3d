shader_type canvas_item;
render_mode unshaded, blend_mix;

uniform vec2 pressure_axis = vec2(0.0);

// Full width of the playing area, independent of monitor aspect. Leave
// the central action untouched. A broad elliptical feather avoids bands
// of solid black on the long edges and a rectangular border on ultrawide.
void fragment() {
	vec2 at = UV * 2.0 - vec2(1.0);
	float r2 = dot(at, at);
	float shoulder = smoothstep(0.20, 1.45, r2);
	float corners = smoothstep(0.68, 2.0, r2);
	COLOR.a *= (shoulder * 0.79 + corners * 0.21) * (1.0 + dot(at, pressure_axis));
}
