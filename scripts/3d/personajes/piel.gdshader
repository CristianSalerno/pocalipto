shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/borde.gdshaderinc"
#include "suciedad.gdshaderinc"
#include "dibujos.gdshaderinc"
// Piel de los personajes. La textura está pintada sobre la piel base #dba178: "tinte" es la proporción
// entre la piel elegida y esa.
uniform sampler2D color_piel : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_piel : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform vec3 tinte = vec3(1.0);
uniform bool con_mano = false;   // brazo con dedos: COLOR.a = 1 antebrazo (textura) .. 0 mano (color pintado en los vértices)
uniform float enfermo : hint_range(0.0, 1.0) = 0.0;
// Infectados (los pone zombificar.gd). Con todo en 0 la piel queda exactamente igual que siempre.
uniform float sangre : hint_range(0.0, 1.0) = 0.0;
uniform float mugre : hint_range(0.0, 1.0) = 0.0;
uniform float semilla = 0.0;
uniform float podrido = 0.0;
uniform bool es_cabeza = false;
// Marcas de la cara y tatuaje (ver dibujos.gdshaderinc y tatuajes_personaje.gd)
uniform int marca = 0;
uniform float semilla_marca = 0.0;
uniform sampler2DArray tatuajes : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tatuaje = vec4(0.0);
uniform vec4 tatuaje_matriz = vec4(0.0);

void fragment() {
	vec3 c = texture(color_piel, UV).rgb * tinte;
	vec3 o = texture(orm, UV).rgb;
	float relieve = 1.0;
	if (con_mano) {
		relieve = COLOR.a;
		c = mix(COLOR.rgb * tinte, c, relieve);
		o = mix(vec3(1.0, 0.62, 0.0), o, relieve);
	}
	if (marca > 0) {
		c = marcar_cara(c, UV, marca, semilla_marca);
	}
	if (tatuaje.x > 0.0 && relieve > 0.01) {
		vec2 q = en_tatuaje(UV, tatuaje, tatuaje_matriz);
		c = mix(c, con_tinta(c, texture(tatuajes, vec3(q, tatuaje.x - 1.0)), q), relieve);
	}
	if (enfermo > 0.0) {
		float g = dot(c, vec3(0.3, 0.55, 0.15));
		vec3 e = mix(vec3(g), c, 0.35) * vec3(0.80, 0.92, 0.74);
		c = mix(c, e * mix(0.55, 1.0, smoothstep(0.2, 0.95, o.r)), enfermo);
	}
	if (sangre + mugre > 0.0) {
		ensuciar_piel(c, o.g, UV, es_cabeza, 1.0 - relieve, enfermo, sangre, mugre, semilla, podrido);
	}
	ALBEDO = c;
	NORMAL_MAP = texture(normal_piel, UV).rgb;
	NORMAL_MAP_DEPTH = relieve;
	AO = o.r;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = o.g;
	SPECULAR = 0.4;
	BACKLIGHT = c * vec3(0.10, 0.035, 0.02);   // la piel deja pasar un poco de luz, rojiza
	EMISSION += borde_emision(NORMAL, VIEW, INV_VIEW_MATRIX, c, AO);
	BACKLIGHT += borde_lampara(NORMAL, VIEW, c, AO);
}
