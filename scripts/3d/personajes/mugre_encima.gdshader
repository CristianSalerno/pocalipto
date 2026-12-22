shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Capa de mugre y sangre que se dibuja encima de la ropa y el pelo del personaje en detalle (material_overlay),
// para ensuciarlos sin tocar sus materiales. En el modo barato va dentro de barato_tela.gdshader.
#include "suciedad.gdshaderinc"
uniform float sangre = 0.0;
uniform float mugre = 0.0;
uniform float semilla = 0.0;

void vertex() {
	VERTEX += NORMAL * 0.0006;
}

void fragment() {
	float m = smoothstep(0.3, 0.72, grumos(UV * 6.0 + semilla * vec2(5.0, 13.0))) * mugre * 0.6;
	float s = sangre_en(UV, 7.0, semilla + 0.37, sangre * 0.62) * 0.9;
	ALBEDO = mix(BARRO, SANGRE * (0.75 + 0.5 * ruido_s(UV * 60.0)), s);
	ROUGHNESS = mix(0.95, 0.5, s);
	SPECULAR = 0.3;
	ALPHA = max(m, s);
}
