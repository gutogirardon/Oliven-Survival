shader_type canvas_item;
// Escurece a tela menos um retângulo de cantos redondos.

uniform vec2 view = vec2(1280.0, 720.0);
uniform vec4 hole = vec4(0.0);
uniform float corner = 24.0;

void fragment() {
	vec2 center = hole.xy + hole.zw * 0.5;
	vec2 q = abs(UV * view - center) - hole.zw * 0.5 + corner;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
	float open = hole.z > 0.0 ? 1.0 - smoothstep(-6.0, 14.0, d) : 0.0;
	COLOR.a *= 1.0 - open;
}
