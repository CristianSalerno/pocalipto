shader_type spatial;
// PLANTAS, ÁRBOLES Y ARBUSTOS de modelos bajados (Quaternius, CC0). Lo usa scripts/3d/flora.gd
// en lugar del material que trae cada modelo, para que todos:
//   - se mezan con el viento global de MundoVivo (más arriba, más se mueven; "rigidez" lo frena),
//   - recorten las hojas con su transparencia sin dibujarse con mezcla (más barato),
//   - se deshagan en puntitos si tapan al jugador desde la cámara de arriba (como corte_camara.gd).
render_mode cull_disabled;

global uniform vec2 viento_direccion;
global uniform float viento_fuerza;
global uniform float viento_tiempo;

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

varying vec3 pos_mundo;

float umbral(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void vertex() {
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
	// MODEL_MATRIX puede estar girado y escalado: el viento se pasa al espacio del modelo
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * mueve) * alto_modelo;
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
	BACKLIGHT = c.rgb * traslucidez;
	float u = umbral(FRAGCOORD.xy);
	if (desvanecer_cerca) {
		float lejos = smoothstep(6.0, 11.0, distance(pos_mundo, pos_camara));
		if ((1.0 - lejos) * (1.0 - fantasma) > u) discard;
	}
	if (radio > 0.0) {
		vec3 objetivo = pos_jugador + vec3(0.0, 0.9, 0.0);
		vec3 d = objetivo - pos_camara;
		float t = dot(pos_mundo - pos_camara, d) / dot(d, d);
		if (t > 0.0 && t < 0.97) {
			float dist = length(pos_mundo - (pos_camara + d * t));
			float r = radio * t;
			float dentro = 1.0 - smoothstep(r * (1.0 - borde), r, dist);
			dentro *= smoothstep(0.97, 0.85, t);
			if (dentro * (1.0 - fantasma) > u) discard;
		}
	}
}
