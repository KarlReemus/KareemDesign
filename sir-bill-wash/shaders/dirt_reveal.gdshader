shader_type canvas_item;
// Wall base + two dirt layers that wash away where the spray mask has accumulated.

uniform sampler2D mask_tex : filter_linear, repeat_disable;
uniform sampler2D dirt_a : source_color, filter_linear, repeat_disable;
uniform sampler2D dirt_b : source_color, filter_linear, repeat_disable;
uniform float thr_a = 0.3;
uniform float thr_b = 0.6;
uniform float has_b = 0.0;
uniform float finish = 0.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float m = max(texture(mask_tex, UV).r, finish);
	vec4 da = texture(dirt_a, UV);
	vec4 db = texture(dirt_b, UV);
	float ka = da.a * (1.0 - smoothstep(thr_a * 0.55, thr_a, m));
	float kb = db.a * has_b * (1.0 - smoothstep(thr_b * 0.55, thr_b, m));

	float wet = smoothstep(0.03, 0.25, m) * (1.0 - finish * 0.7);
	vec3 col = base.rgb * (1.0 - 0.10 * wet);
	col = mix(col, da.rgb, ka);
	col = mix(col, db.rgb, kb);

	// bright foam edge right where dirt is dissolving
	float foam_a = smoothstep(thr_a * 0.45, thr_a * 0.7, m) * (1.0 - smoothstep(thr_a * 0.7, thr_a * 1.05, m)) * da.a;
	float foam_b = smoothstep(thr_b * 0.45, thr_b * 0.7, m) * (1.0 - smoothstep(thr_b * 0.7, thr_b * 1.05, m)) * db.a * has_b;
	col += (foam_a + foam_b) * 0.16;
	COLOR = vec4(col, 1.0);
}
