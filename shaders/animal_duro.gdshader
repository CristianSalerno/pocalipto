shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/borde.gdshaderinc"
// LO DURO DE LOS ANIMALES: ojos, trufa, uñas, pezuñas, cuernos, dientes, lengua y plumas.
// El color va pintado en la malla; COLOR.a = brillo. UV2.y = 1 en los ojos.
uniform float infeccion = 0.0;
uniform float muerto = 0.0;
uniform vec3 tinte = vec3(1.0);  // gallinas y loros de otros colores
instance uniform float mojado = 0.0;
instance uniform float herida = 0.0;
instance uniform float golpe = 0.0;
varying float ojo;
varying vec3 reposo;

void vertex() {
	ojo = step(0.5, UV2.y);
	reposo = vec3(UV.x, UV.y, UV2.x);
}

void fragment() {
	vec3 c = COLOR.rgb * mix(tinte, vec3(1.0), ojo);
	float rug = mix(0.85, 0.08, COLOR.a);
	if (infeccion > 0.5) {
		c = mix(c * vec3(0.75, 0.72, 0.5), vec3(0.95, 0.92, 0.6), ojo);
		EMISSION = vec3(0.9, 0.85, 0.45) * 1.2 * ojo;
	}
	c = mix(c, vec3(0.13, 0.006, 0.005), herida * 0.35 * (1.0 - ojo) * step(0.55, fract(sin(dot(floor(reposo * 60.0), vec3(12.9, 78.2, 37.7))) * 43758.5)));
	ALBEDO = mix(c, vec3(0.9, 0.05, 0.03), golpe * 0.6 * (1.0 - ojo));
	ROUGHNESS = mix(rug, min(rug, 0.4), mojado);
	SPECULAR = 0.5;
	if (FRONT_FACING) {
		EMISSION += borde_emision(NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, (1.0 - ojo));
		BACKLIGHT += borde_lampara(NORMAL, VIEW, ALBEDO, (1.0 - ojo));
	}
}
