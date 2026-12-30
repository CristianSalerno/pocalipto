shader_type spatial;
// PLANTAS, ÁRBOLES Y ARBUSTOS de modelos bajados (Quaternius, CC0). Lo usa scripts/3d/flora.gd
// en lugar del material que trae cada modelo, para que todos:
//   - se mezan con el viento global de MundoVivo (más arriba, más se mueven; "rigidez" lo frena),
//   - recorten las hojas con su transparencia sin dibujarse con mezcla (más barato),
//   - se deshagan en puntitos si tapan al jugador desde la cámara de arriba (como corte_camara.gd).
render_mode cull_disabled;
#include "res://shaders/borde.gdshaderinc"

global uniform float noche;
#include "res://shaders/nieve.gdshaderinc"
#include "res://shaders/lluvia_mundo.gdshaderinc"
global uniform vec2 viento_direccion;
global uniform float viento_fuerza;
global uniform float viento_tiempo;
// Quién pasa (jugador, vehículos, gente): xyz = dónde, w = radio. Las pone scripts/3d/pasto_vivo.gd
global uniform vec4 pisada_0;
global uniform vec4 pisada_1;
global uniform vec4 pisada_2;
global uniform vec4 pisada_3;

uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool con_textura = false;
uniform vec4 color : source_color = vec4(1.0);
uniform float recorte = 0.0;  // > 0: las partes con alfa por debajo de esto no se dibujan (hojas)
uniform float rugosidad = 0.85;
uniform float rigidez = 1.0;  // 0 = flojo como el pasto; 1 = planta; 4 = tronco de árbol
uniform float alto_modelo = 1.0;  // metros (para saber qué es "arriba")
uniform float traslucidez = 0.0;  // luz que atraviesa las hojas a contraluz
// Círculo transparente (lo ponen mundo_grande.gd y corte_camara.gd): 0 = apagado
uniform vec3 pos_camara;
uniform vec3 pos_jugador;
uniform float radio = 0.0;
uniform float borde = 0.45;
uniform bool desvanecer_cerca = false;
// Lo que queda a la vista de lo que se oculta (0.1 = se ve un 10%, como un fantasma; ver corte_camara.gd)
uniform float fantasma = 0.1;
// Rocas (ronda final de MUNDO_VIVO.md): textura de piedra pegada al mundo desde los tres lados
// (triplanar), así no hace falta que el modelo tenga coordenadas de textura buenas.
uniform sampler2D piedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool con_piedra = false;
// CORTEZA (interruptor "arboles_nuevos" de scripts/fisica.gd; lo pone scripts/3d/corteza.gd):
//   modo_corteza 0 = nada · 1 = pegada desde los lados (modelos que no traen textura de tronco)
//   · 2 = por las coordenadas de textura (troncos hechos por código, con su relieve de verdad)
// La textura es gris (corteza de Quaternius, CC0): solo pone el detalle, el color lo da el modelo.
// En el modo 2, el alfa del color de vértice dice dónde hay corteza (1) y dónde madera cortada (0).
uniform int modo_corteza = 0;
uniform sampler2D corteza_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D corteza_relieve : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float corteza_media = 0.25;  // brillo medio de la textura (para no oscurecer el color)
uniform float corteza_escala = 1.2;  // veces que se repite por metro (modo 1)
uniform float corteza_contraste = 1.0;
uniform int corteza_eje = 1;  // modo 1: a lo largo de qué eje va el tronco (0 x, 1 y, 2 z)
uniform bool abedul = false;  // corteza blanca con rayitas oscuras de lado
uniform float relieve_bump = 0.0;  // relieve sacado del brillo de la textura (modelos con textura propia)
uniform float encalado = 0.0;  // metros de tronco pintados con cal desde el suelo (0 = nada; álamos de los pueblos)

varying vec3 pos_mundo;
varying vec3 pos_obj;
varying vec3 normal_obj;

float azar2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar2(i), azar2(i + vec2(1.0, 0.0)), f.x), mix(azar2(i + vec2(0.0, 1.0)), azar2(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Relieve "falso": inclina la normal según cómo cambia un brillo h de un píxel al de al lado.
vec3 inclinar(vec3 n, vec3 v, float h, float fuerza) {
	vec3 dpdx = dFdx(v);
	vec3 dpdy = dFdy(v);
	float dhdx = dFdx(h);
	float dhdy = dFdy(h);
	vec3 r1 = cross(dpdy, n);
	vec3 r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 grad = sign(det) * (dhdx * r1 + dhdy * r2);
	return normalize(abs(det) * n - grad * fuerza);
}

float umbral(vec2 p) {
	return fract(52.9829189 * fract(dot(floor(p), vec2(0.06711056, 0.00583715))));
}

void vertex() {
	pos_obj = VERTEX;
	normal_obj = NORMAL;
	vec3 raiz = MODEL_MATRIX[3].xyz;
	float h = clamp(VERTEX.y / alto_modelo, 0.0, 1.0);
	vec2 dir = normalize(viento_direccion + vec2(0.0001));
	// Cada planta tiene su fase (según dónde está): no se mueven todas a la vez
	float fase = dot(raiz.xz, vec2(0.37, 0.21));
	float ola = sin(dot(raiz.xz, dir) * 0.25 - viento_tiempo * 2.0 + fase * 0.2) * 0.5 + 0.5;
	float temblor = sin(viento_tiempo * 6.3 + fase + VERTEX.x * 3.0 + VERTEX.z * 2.0);
	float flojo = 1.0 / max(rigidez, 0.2);
	vec3 mueve = vec3(dir.x, 0.0, dir.y) * (0.1 + viento_fuerza * (0.3 + ola)) * h * h * flojo * 0.35;
	mueve += vec3(temblor, 0.0, -temblor) * 0.02 * h * flojo * (0.3 + viento_fuerza);
	mueve *= alto_modelo;
	// AL PASAR: helechos, arbustos y flores se apartan y se agachan alrededor de quien pasa
	// (los árboles, con rigidez 4 o más, no). Más se mueve lo de arriba, menos el pie.
	float blando = smoothstep(4.5, 2.5, rigidez);
	if (blando > 0.0) {
		vec3 donde = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec4 ps[4] = vec4[4](pisada_0, pisada_1, pisada_2, pisada_3);
		for (int i = 0; i < 4; i++) {
			if (ps[i].w <= 0.0) continue;
			vec2 hacia = donde.xz - ps[i].xz;
			float dist = length(hacia);
			float r = ps[i].w + 0.35;
			float k = (1.0 - smoothstep(r * 0.3, r, dist)) * step(abs(ps[i].y - raiz.y), 1.8);
			vec2 fuera = hacia / max(dist, 0.001);
			mueve.xz += fuera * k * 0.45 * h * blando;
			mueve.y -= k * 0.25 * h * blando * alto_modelo;
		}
	}
	// MODEL_MATRIX puede estar girado y escalado: el viento se pasa al espacio del modelo
	VERTEX += inverse(mat3(MODEL_MATRIX)) * mueve;
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 c = color;
	if (con_textura) {
		c *= texture(textura, UV);
	}
	if (recorte > 0.0 && c.a < recorte) discard;
	ALBEDO = c.rgb * COLOR.rgb;
	ROUGHNESS = rugosidad;
	if (modo_corteza == 2) {
		// Troncos hechos por código: la textura va por sus coordenadas (u alrededor, v a lo largo)
		vec3 t = texture(corteza_tex, UV).rgb;
		float g = dot(t, vec3(0.333)) / corteza_media;
		float marca = 1.0;
		if (abedul) {
			float r = ruido2(vec2(UV.x * 7.0, UV.y * 26.0));
			marca = mix(0.25, 1.0, smoothstep(0.78, 0.7, r));
		}
		vec3 conc = c.rgb * COLOR.rgb * mix(1.0, g, corteza_contraste) * marca;
		ALBEDO = mix(c.rgb * COLOR.rgb, conc, COLOR.a);
		NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), texture(corteza_relieve, UV).rgb, COLOR.a);
		NORMAL_MAP_DEPTH = 1.3;
		ROUGHNESS = mix(0.8, 0.97, COLOR.a);
	} else if (modo_corteza == 1) {
		// Modelos sin textura de tronco: la corteza se pega desde los lados (triplanar en el modelo)
		vec3 p = pos_obj;
		vec3 nn = normal_obj;
		if (corteza_eje == 0) { p = p.yxz; nn = nn.yxz; }
		else if (corteza_eje == 2) { p = p.xzy; nn = nn.xzy; }
		vec3 w = pow(abs(nn), vec3(4.0));
		w /= w.x + w.y + w.z + 0.0001;
		vec3 q = p * corteza_escala;
		vec3 t = texture(corteza_tex, q.zy).rgb * w.x + texture(corteza_tex, q.xz).rgb * w.y + texture(corteza_tex, q.xy).rgb * w.z;
		float h = dot(t, vec3(0.333));
		float g = h / corteza_media;
		float marca = 1.0;
		if (abedul) {
			float ang = atan(p.z, p.x);
			float r = ruido2(vec2(ang * 3.0, p.y * 9.0));
			marca = mix(0.3, 1.0, smoothstep(0.8, 0.7, r));
		}
		ALBEDO *= mix(1.0, g, corteza_contraste) * marca;
		float lejos = 1.0 - smoothstep(12.0, 35.0, length(VERTEX));
		NORMAL = inclinar(NORMAL, VERTEX, h, 0.6 * lejos);
	}
	if (relieve_bump > 0.0 && con_textura) {
		float lejos = 1.0 - smoothstep(12.0, 35.0, length(VERTEX));
		NORMAL = inclinar(NORMAL, VERTEX, dot(c.rgb, vec3(0.333)), relieve_bump * lejos);
	}
	if (encalado > 0.0) {
		// Brochazos: borde desparejo, cal gastada en las grietas y salpicada de tierra abajo
		float vuelta = atan(pos_obj.z, pos_obj.x);
		float filo = encalado + (ruido2(vec2(vuelta * 4.0, 3.0)) - 0.5) * 0.16;
		float cal = 1.0 - smoothstep(filo - 0.03, filo + 0.03, pos_obj.y);
		cal *= 0.96 - 0.35 * smoothstep(0.62, 0.9, ruido2(vec2(vuelta * 6.0, pos_obj.y * 9.0)));
		vec3 blanco = vec3(0.74, 0.73, 0.68) * mix(0.55, 1.0, smoothstep(0.0, 0.35, pos_obj.y));
		ALBEDO = mix(ALBEDO, blanco * (0.8 + 0.8 * dot(c.rgb, vec3(0.333))), cal);
	}
	if (con_piedra) {
		vec3 n = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		n = pow(n, vec3(4.0));
		n /= n.x + n.y + n.z;
		vec3 p = pos_mundo * 0.45;
		vec3 t = texture(piedra, p.zy).rgb * n.x + texture(piedra, p.xz).rgb * n.y + texture(piedra, p.xy).rgb * n.z;
		float g = dot(t, vec3(0.3, 0.59, 0.11));
		ALBEDO *= mix(vec3(g), t, 0.2) * 2.6;  // la foto es de roca rojiza: casi gris
		ROUGHNESS = mix(0.75, 1.0, g);
	}
	float brillo_mojado = 0.5;
	lluvia_planta(pos_mundo, recorte > 0.0 || traslucidez > 0.0 ? 1.0 : 0.0, ALBEDO, ROUGHNESS, brillo_mojado);
	SPECULAR = brillo_mojado;
	float traslado = traslucidez;
	float cuanta_nieve = nieve_sitio(pos_mundo);
	if (cuanta_nieve > 0.002) {
		vec3 nm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		nm.y = con_textura ? abs(nm.y) * 0.45 + 0.55 : nm.y;  // (las hojas son tarjetas: juntan nieve casi todas)
		float k = nieve_tapa(pos_mundo, nm, cuanta_nieve * 0.95);
		ALBEDO = mix(ALBEDO, nieve_color(pos_mundo, noche), k * 0.92);
		ROUGHNESS = mix(ROUGHNESS, 0.85, k);
		traslado *= 1.0 - k * 0.8;
	}
	BACKLIGHT = c.rgb * traslado * mas_contraluz(VIEW, INV_VIEW_MATRIX);
	float u = umbral(FRAGCOORD.xy);
	if (desvanecer_cerca) {
		float lejos = smoothstep(7.6, 9.6, distance(pos_mundo, pos_camara));
		if ((1.0 - lejos) * (1.0 - fantasma) > u) discard;
	}
	if (radio > 0.0) {
		vec3 objetivo = pos_jugador + vec3(0.0, 0.9, 0.0);
		vec3 d = objetivo - pos_camara;
		float t = dot(pos_mundo - pos_camara, d) / dot(d, d);
		if (t > 0.0 && t < 0.97) {
			float dist = length(pos_mundo - (pos_camara + d * t));
			float r = radio * t;
			float dentro = 1.0 - smoothstep(r * (1.0 - borde * 0.65), r, dist);
			dentro = smoothstep(0.15, 0.85, dentro) * smoothstep(0.97, 0.85, t);
			if (dentro * (1.0 - fantasma) > u) discard;
		}
	}
}
