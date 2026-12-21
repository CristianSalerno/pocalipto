shader_type spatial;
// CONO DE LUZ de las farolas del menú: un cono que brilla un poco (como si hubiera bruma),
// más fuerte arriba junto a la bombilla y que se borra hacia el suelo y por los bordes.
// Un solo material para todas: cada farola cambia su "fuerza" sin crear materiales nuevos.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.62, 0.3);
instance uniform float fuerza = 1.0;

void fragment() {
	float borde = pow(abs(dot(NORMAL, VIEW)), 2.0);
	float bajada = 1.0 - UV.y;  // 1 arriba (bombilla), 0 en el suelo
	ALBEDO = color * 0.16 * fuerza * borde * bajada * bajada;
}
