shader_type spatial;
render_mode cull_disabled;
// Todas las armas de época comparten este material. Cada pieza lleva en el modelo de qué está hecha
// (número de material y color, en las UV) y lo gastado del canto y la sombra (color de vértice).
// Los modelos salen de _referencias/blender/armas/.
#include "arma_tabla.gdshaderinc"

varying flat float v_id;
varying vec3 v_color;
varying vec3 v_lugar;

void vertex() {
	v_id = floor(UV.x * 64.0);
	v_color = vec3(UV.y, UV2.x, UV2.y);
	v_lugar = VERTEX;
}

vec3 a_lineal(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, step(c, vec3(0.04045)));
}

float azar(vec3 p) {
	return fract(sin(dot(p, vec3(12.99, 78.23, 37.72))) * 43758.5453);
}

float ruido(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(azar(i), azar(i + vec3(1, 0, 0)), f.x), mix(azar(i + vec3(0, 1, 0)), azar(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(azar(i + vec3(0, 0, 1)), azar(i + vec3(1, 0, 1)), f.x), mix(azar(i + vec3(0, 1, 1)), azar(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void fragment() {
	vec3 t = TABLA_ARMA[clamp(int(v_id + 0.5), 0, 16)];
	vec3 color = a_lineal(v_color);
	float rug = t.x;
	float metal = t.y;
	float canto = COLOR.r;
	float grano = ruido(v_lugar * 90.0);
	float mancha = ruido(v_lugar * 24.0 + 7.0);
	float lejos = smoothstep(0.7, 2.2, -VERTEX.z);   // de lejos el desgaste se ve parejo, sin motas
	if (t.z > 0.5 && t.z < 2.5) {
		// madera: la veta corre a lo largo de la pieza
		vec3 q = t.z < 1.5 ? v_lugar : v_lugar.xzy;
		float veta = ruido(vec3(q.x * 210.0, q.y * 210.0, q.z * 11.0));
		float anillos = 0.5 + 0.5 * sin((q.y + ruido(vec3(q.xy * 20.0, q.z * 6.0)) * 0.012) * 900.0);
		color *= 0.66 + 0.40 * veta + 0.14 * anillos;
		color = mix(color, color * vec3(1.5, 1.4, 1.25), canto * 0.55);
		rug += 0.2 * (veta - 0.5);
	} else if (t.z > 2.5 && t.z < 3.5) {
		// acero: canto pulido por el uso y óxido en manchas
		color = mix(color, vec3(0.27, 0.265, 0.25), canto * mix(0.55 * smoothstep(0.15, 0.85, grano), 0.28, lejos));
		rug = mix(rug + (grano - 0.5) * 0.12, 0.24, canto * 0.6);
		float oxido = smoothstep(0.66, 0.86, mancha + (grano - 0.5) * 0.35) * (1.0 - canto * 0.5);
		color = mix(color, vec3(0.20, 0.066, 0.02), oxido * mix(0.75, 0.45, lejos));
		metal = mix(metal, 0.1, oxido * mix(0.75, 0.45, lejos));
		rug = mix(rug, 0.9, oxido * mix(0.75, 0.45, lejos));
	} else if (t.z > 3.5 && t.z < 4.5) {
		float trama = 0.5 + 0.5 * sin(v_lugar.x * 2600.0) * sin((v_lugar.y + v_lugar.z) * 2600.0);
		color *= 0.8 + 0.25 * trama;
	} else if (t.z > 4.5) {
		// pintura que salta por los cantos
		float salta = smoothstep(0.35, 0.6, canto + (grano - 0.5) * 0.8 + (mancha - 0.5) * 0.3);
		color = mix(color, vec3(0.23, 0.12, 0.07), salta);
		metal = mix(metal, 0.5, salta);
		rug = mix(rug, 0.7, salta);
	}
	color *= mix(0.45, 1.0, COLOR.g) * (0.94 + 0.12 * COLOR.b);
	ALBEDO = color;
	ROUGHNESS = clamp(rug, 0.12, 1.0);
	METALLIC = metal;
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.3;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
