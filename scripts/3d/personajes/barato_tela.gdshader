shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/borde.gdshaderinc"
// Toda la ropa en una sola superficie. UV2.x dice qué prenda: 0 torso, 1 piernas, 2 pies, 3 espalda, 4 sombrero,
// 5 lentes (sin textura). Mismas zonas de color que tela.gdshader.
#include "barato_comun.gdshaderinc"
uniform sampler2D detalle_0 : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D detalle_1 : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D detalle_2 : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D detalle_3 : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D detalle_4 : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D zonas_0 : hint_default_black, filter_linear_mipmap;
uniform sampler2D zonas_1 : hint_default_black, filter_linear_mipmap;
uniform sampler2D zonas_2 : hint_default_black, filter_linear_mipmap;
uniform sampler2D zonas_3 : hint_default_black, filter_linear_mipmap;
uniform sampler2D zonas_4 : hint_default_black, filter_linear_mipmap;
uniform sampler2D normal_0 : hint_normal, filter_linear_mipmap;
uniform sampler2D normal_1 : hint_normal, filter_linear_mipmap;
uniform sampler2D normal_2 : hint_normal, filter_linear_mipmap;
uniform sampler2D normal_3 : hint_normal, filter_linear_mipmap;
uniform sampler2D normal_4 : hint_normal, filter_linear_mipmap;
uniform sampler2D estampa : source_color, hint_default_transparent, filter_linear_mipmap;
uniform vec4 estampa_caja = vec4(0.0);
varying flat vec3 color1;
varying flat vec3 color2;
varying flat vec3 color3;

void vertex() {
	int p = int(UV2.x + 0.5);
	ivec3 c = ivec3(colores_d.w);
	if (p == 0) {
		c = colores_a.xyz;
	} else if (p == 1) {
		c = ivec3(colores_a.w, colores_b.xy);
	} else if (p == 2) {
		c = ivec3(colores_b.zw, colores_c.x);
	} else if (p == 3) {
		c = colores_c.yzw;
	} else if (p == 4) {
		c = colores_d.xyz;
	}
	color1 = a_color(c.x);
	color2 = a_color(c.y);
	color3 = a_color(c.z);
}

void fragment() {
	int p = int(UV2.x + 0.5);
	vec3 d = vec3(1.0);
	vec3 z = vec3(0.0);
	vec3 n = vec3(0.5, 0.5, 1.0);
	float aspero = 0.85;
	if (p == 0) {
		d = texture(detalle_0, UV).rgb;
		z = texture(zonas_0, UV).rgb;
		n = texture(normal_0, UV).rgb;
	} else if (p == 1) {
		d = texture(detalle_1, UV).rgb;
		z = texture(zonas_1, UV).rgb;
		n = texture(normal_1, UV).rgb;
	} else if (p == 2) {
		d = texture(detalle_2, UV).rgb;
		z = texture(zonas_2, UV).rgb;
		n = texture(normal_2, UV).rgb;
		aspero = 0.7;
	} else if (p == 3) {
		d = texture(detalle_3, UV).rgb;
		z = texture(zonas_3, UV).rgb;
		n = texture(normal_3, UV).rgb;
	} else if (p == 4) {
		d = texture(detalle_4, UV).rgb;
		z = texture(zonas_4, UV).rgb;
		n = texture(normal_4, UV).rgb;
	} else {
		aspero = 0.35;
	}
	vec3 tinte = mix(mix(color1, color2, z.r), color3, z.g);
	if (p == 5 && UV.x > 1.5) {   // vidrio de espejo (la pieza lo marca con UV.x pasado de 1): cielo abajo, su color arriba
		tinte = mix(color1, vec3(0.42, 0.78, 0.9), smoothstep(0.35, 0.75, fract(UV.y)));
		aspero = 0.12;
	}
	int dibujo = p == 0 ? int(dibujos.x + 0.5) : (p == 1 ? int(dibujos.y + 0.5) : 0);
	vec2 fino = fwidth(UV);
	if (dibujo > 0) {
		tinte = dibujo_tela(color1, color2, UV, fino, dibujo);
	}
	if (p == 0 && estampa_caja.z > 0.0) {
		vec2 q = (UV - estampa_caja.xy) / estampa_caja.zw;
		if (q.x > 0.0 && q.x < 1.0 && q.y > 0.0 && q.y < 1.0) {
			vec4 e = textureLod(estampa, q, 1.0);
			tinte = mix(tinte, e.rgb, e.a);
		}
	}
	vec3 c = d * mix(tinte, vec3(1.0), z.b);
	if (infeccion.y + infeccion.z > 0.0 && p < 5) {
		ensuciar_tela(c, aspero, UV + float(p) * 0.31, infeccion.y, infeccion.z, infeccion.w, mirada.z);
	}
	ALBEDO = c * mix(1.0, COLOR.r, 0.55);   // pliegues hechos con la malla, igual que tela.gdshader
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.4;
	NORMAL_MAP = n;
	ROUGHNESS = aspero;
	SPECULAR = 0.35;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= 0.6;
	} else {
		EMISSION += borde_emision(NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, AO);
		BACKLIGHT += borde_lampara(NORMAL, VIEW, ALBEDO, AO);
	}
}
