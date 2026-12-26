shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/borde.gdshaderinc"
// Ropa, calzado, sombreros y lentes. La textura de color es casi blanca (tejido, costuras, mugre) y se
// tiñe por zonas: base = color1, zonas.r = color2, zonas.g = color3, zonas.b = sin teñir (color propio).
#include "dibujos.gdshaderinc"
uniform int dibujo = 0;   // dibujo de la tela (0 = el de la prenda, ver dibujos.gdshaderinc)
uniform sampler2D detalle : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tela : hint_normal, filter_linear_mipmap;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap;
uniform sampler2D zonas : hint_default_black, filter_linear_mipmap;
uniform vec3 color1 : source_color = vec3(1.0);
uniform vec3 color2 : source_color = vec3(1.0);
uniform vec3 color3 : source_color = vec3(1.0);
uniform sampler2D estampa : source_color, hint_default_transparent, filter_linear_mipmap_anisotropic;
uniform vec4 estampa_caja = vec4(0.0);   // rectángulo de la UV donde va el dibujo: x, y, ancho, alto

void fragment() {
	vec4 d = texture(detalle, UV);
	vec3 z = texture(zonas, UV).rgb;
	vec3 tinte = mix(mix(color1, color2, z.r), color3, z.g);
	vec2 fino = fwidth(UV);
	if (dibujo > 0) {
		tinte = dibujo_tela(color1, color2, UV, fino, dibujo);
	}
	if (estampa_caja.z > 0.0) {
		vec2 p = (UV - estampa_caja.xy) / estampa_caja.zw;
		// se lee afuera del recorte: adentro, el borde de la caja tomaba el mipmap equivocado y dejaba rayitas
		vec4 e = texture(estampa, p);
		vec2 dentro = step(vec2(0.0), p) * step(p, vec2(1.0));
		tinte = mix(tinte, e.rgb, e.a * dentro.x * dentro.y);
	}
	vec3 o = texture(orm, UV).rgb;
	// COLOR.r: oscuridad de los pliegues, hecha con la malla (las mallas sin color la traen en 1).
	float pliegue = COLOR.r;
	ALBEDO = d.rgb * mix(tinte, vec3(1.0), z.b) * mix(1.0, pliegue, 0.55);
	NORMAL_MAP = texture(normal_tela, UV).rgb;
	AO = o.r * pliegue;
	AO_LIGHT_AFFECT = 0.4;
	ROUGHNESS = o.g;
	METALLIC = o.b;
	SPECULAR = 0.35;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= 0.6;
	} else {
		EMISSION += borde_emision(NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, AO);
		BACKLIGHT += borde_lampara(NORMAL, VIEW, ALBEDO, AO);
	}
}
