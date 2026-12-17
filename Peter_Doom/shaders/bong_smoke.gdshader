shader_type canvas_item;
// Smoke that fills the bong's chamber from the bottom up.
// Draw it on a Sprite2D whose texture is the chamber mask (assets/sprites/weapon/bong_chamber_mask.png):
// the mask's alpha says where smoke may show. `fill` (0..1) is the charge level.

uniform sampler2D smoke_tex : repeat_enable, filter_linear;
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform vec2 chamber_y = vec2(0.231, 0.951);   // UV y of the chamber's top and bottom
uniform float density : hint_range(0.0, 1.0) = 0.85;
uniform vec3 smoke_color : source_color = vec3(0.93, 0.94, 0.97);

void fragment() {
	float mask = texture(TEXTURE, UV).a;
	float level = mix(chamber_y.y, chamber_y.x, fill);
	// wobbly surface of the smoke
	float wave = (texture(smoke_tex, vec2(UV.x * 2.0 + TIME * 0.25, TIME * 0.07)).r - 0.5) * 0.05;
	float below = smoothstep(0.0, 0.05, UV.y - (level + wave));
	// two scrolling layers of cloud texture, drifting upward at different speeds
	vec2 p1 = vec2(UV.x * 2.2 + TIME * 0.10, UV.y * 1.4 - TIME * 0.28);
	vec2 p2 = vec2(UV.x * 3.4 - TIME * 0.07, UV.y * 2.2 - TIME * 0.45);
	float n = texture(smoke_tex, p1).r * 0.6 + texture(smoke_tex, p2).r * 0.4;
	float a = mask * below * clamp(density * (0.45 + n * 0.9), 0.0, 1.0) * step(0.001, fill);
	COLOR = vec4(smoke_color * (0.78 + 0.3 * n), a);
}
