shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/borde.gdshaderinc"
// Cuerpo, manos, cabeza y ojos en una sola superficie. UV2.x dice qué es: 0 cuerpo, 1 cabeza, 2 ojos.
// UV2.y = 1 en las manos (ahí se junta la sangre). Tiene que verse como piel.gdshader y ojos.gdshader.
#include "barato_comun.gdshaderinc"
global uniform float noche;   // 0 = día, 1 = noche (la pone mundo_3d.gd)
uniform sampler2D cuerpo_color : source_color, filter_linear_mipmap;
uniform sampler2D cuerpo_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D cuerpo_orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D cabeza_color : source_color, filter_linear_mipmap;
uniform sampler2D cabeza_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D cabeza_orm : hint_default_white, filter_linear_mipmap;
uniform sampler2DArray tatuajes : source_color, filter_linear_mipmap;
varying flat vec3 tono;
varying flat vec3 iris;

void vertex() {
	tono = a_color(colores_cuerpo.x) / a_color(14393720);   // #dba178, la piel con la que se pintó
	iris = a_color(colores_cuerpo.y);
}

void fragment() {
	if (UV2.x > 1.5) {
		vec2 p = (UV - 0.5) * 2.0;
		float r = length(p);
		vec3 c = mix(iris * mix(1.25, 0.6, smoothstep(0.2, 0.47, r)), mix(vec3(0.71, 0.64, 0.55), vec3(0.48, 0.07, 0.05), 0.2 * smoothstep(0.45, 0.95, r)), smoothstep(0.45, 0.5, r));
		c = mix(vec3(0.012), c, smoothstep(0.17, 0.20, r));
		float nube = 1.0 - smoothstep(0.38, 0.60, r);
		c = mix(c, mix(vec3(0.50, 0.53, 0.47), vec3(0.20, 0.21, 0.17), smoothstep(0.30, 0.46, r) * (1.0 - smoothstep(0.46, 0.56, r))), nube * mirada.x * 0.9);
		c = mix(c, c * vec3(0.95, 0.62, 0.50), smoothstep(0.5, 0.9, r) * mirada.x);
		EMISSION = iris * mirada.y * (1.0 - smoothstep(0.45, 0.55, r));
		if (mirada.w > 0.0) {
			float luz;
			bool muerto = int(mirada.w / 10.0) == (UV2.y > 0.5 ? 2 : 1);
			c = ojo_infectado(p, iris, mod(mirada.w, 10.0), infeccion.w, muerto, luz);
			EMISSION = iris * luz * (0.25 + noche * 5.0 + mirada.y * 2.0) * parpadeo(infeccion.w, TIME);
		}
		ALBEDO = c;
		ROUGHNESS = 0.12;
		SPECULAR = 0.6;
	} else {
		bool cabeza = UV2.x > 0.5;
		vec3 c;
		vec3 o;
		vec3 n;
		if (cabeza) {
			c = texture(cabeza_color, UV).rgb;
			o = texture(cabeza_orm, UV).rgb;
			n = texture(cabeza_normal, UV).rgb;
		} else {
			c = texture(cuerpo_color, UV).rgb;
			o = texture(cuerpo_orm, UV).rgb;
			n = texture(cuerpo_normal, UV).rgb;
		}
		c *= tono;
		if (cabeza) {
			c = marcar_cara(c, UV, int(dibujos.z + 0.5), dibujos.w);
		}
		if (tatuaje.x != 0.0 && (tatuaje.x < 0.0) == cabeza) {
			vec2 q = en_tatuaje(UV, tatuaje, tatuaje_matriz);
			c = con_tinta(c, texture(tatuajes, vec3(q, abs(tatuaje.x) - 1.0)), q);
		}
		if (infeccion.x > 0.0) {
			vec3 e = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.35) * vec3(0.80, 0.92, 0.74);
			c = mix(c, e * mix(0.55, 1.0, smoothstep(0.2, 0.95, o.r)), infeccion.x);
		}
		if (infeccion.y + infeccion.z > 0.0) {
			ensuciar_piel(c, o.g, UV, cabeza, UV2.y, infeccion.x, infeccion.y, infeccion.z, infeccion.w, mirada.z);
		}
		ALBEDO = c;
		NORMAL_MAP = n;
		AO = o.r;
		AO_LIGHT_AFFECT = 0.35;
		ROUGHNESS = o.g;
		SPECULAR = 0.4;
		BACKLIGHT = c * vec3(0.10, 0.035, 0.02);
		EMISSION += borde_emision(NORMAL, VIEW, INV_VIEW_MATRIX, c, AO);
		BACKLIGHT += borde_lampara(NORMAL, VIEW, c, AO);
	}
}
