shader_type canvas_item;
render_mode blend_mul;
// ACABADO (lote 7, interruptor "imagen"): las esquinas de la pantalla un poco más oscuras
// (viñeta), como una cámara de verdad. Multiplica lo que hay debajo: no gasta casi nada.

uniform float fuerza = 0.35;

void fragment() {
	vec2 p = SCREEN_UV - 0.5;
	p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float v = 1.0 - smoothstep(0.35, 1.05, length(p)) * fuerza;
	COLOR = vec4(vec3(v), 1.0);
}
