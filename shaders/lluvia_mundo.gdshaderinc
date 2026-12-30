// EL MUNDO MOJADO (interruptor "lluvia_mundo" de scripts/fisica.gd): charcos, anillos de gotas y plantas mojadas.
// Lo comparten el suelo, las carreteras, las calles y las plantas. El valor lo registra y lo mueve
// scripts/3d/lluvia_mundo.gd; con el interruptor apagado es todo 0 y nada cambia. Escrito para Pocalipto.
global uniform vec4 lluvia_mundo;  // x mojado (0..1) · y cuánto se llenaron los charcos (0..1) · z lo que cae ahora · w reloj

vec3 lluvia_azar(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yxz + 33.33);
	return fract((q.xxy + q.yzz) * q.zyx);
}

// Un anillo por casilla: cae la gota, el círculo se abre y se apaga. Devuelve la inclinación del agua.
vec2 lluvia_anillo(vec2 p, float celda, float ritmo, float cuantas) {
	vec2 q = p / celda;
	vec2 id = floor(q);
	float vida = lluvia_mundo.w * ritmo + lluvia_azar(mod(id, 512.0)).z;
	float turno = floor(vida);
	float edad = vida - turno;
	vec3 h = lluvia_azar(mod(id, 512.0) + mod(turno, 256.0) * vec2(7.0, 3.0));
	if (h.z > cuantas) return vec2(0.0);
	vec2 d = q - id - 0.5 - (h.xy - 0.5) * 0.35;
	float l = length(d);
	float lejos = l - edad * 0.34;
	float onda = sin(lejos * 62.0) * smoothstep(0.075, 0.0, abs(lejos + 0.02));
	return d / max(l, 0.001) * onda * (1.0 - edad) * (1.0 - edad) * smoothstep(0.0, 0.05, edad);
}

// Un charco donde el suelo hace hueco. hueco: 0..1 (ruido), sitio: 0..1 (cuánto se puede juntar aquí).
// Cambia el color, el relieve (en el sistema del suelo: x, -z) y la aspereza. Devuelve cuánta agua tapa (0..1).
float lluvia_charco(vec2 p, float hueco, float sitio, float lejos, inout vec3 color, inout vec2 rg, inout float asp) {
	if (lluvia_mundo.y < 0.01 || sitio < 0.01) return 0.0;
	float nivel = mix(0.80, 0.585, lluvia_mundo.y) + (1.0 - sitio) * 0.3;
	float orilla = smoothstep(nivel - 0.03, nivel, hueco) * min(lluvia_mundo.y * 3.0, 1.0);  // barro oscuro alrededor
	color *= 1.0 - 0.28 * orilla;
	asp = mix(asp, 0.3, orilla * 0.6);
	float agua = smoothstep(nivel, nivel + 0.009, hueco);
	if (agua <= 0.0) return 0.0;
	float hondo = smoothstep(nivel, nivel + 0.12, hueco);
	color = mix(color, color * mix(vec3(0.80), vec3(0.58, 0.57, 0.54), hondo), agua);
	asp = mix(asp, 0.03, agua);
	vec2 n = vec2(0.0);
	float cerca = 1.0 - smoothstep(9.0, 24.0, lejos);
	if (lluvia_mundo.z > 0.02 && cerca > 0.0) {
		float cae = 0.25 + lluvia_mundo.z * 0.75;
		n = lluvia_anillo(p, 0.31, 1.5, cae) + lluvia_anillo(p + vec2(3.7, 1.9), 0.19, 2.1, cae) * 0.7 + lluvia_anillo(p * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)), 0.43, 1.15, cae);
		n *= cerca * 0.32;
	}
	n += (vec2(sin(p.x * 5.1 + p.y * 2.3 + lluvia_mundo.w * 1.7), sin(p.y * 4.3 - p.x * 2.9 + lluvia_mundo.w * 1.3))) * 0.006;
	rg = mix(rg, vec2(0.5) + n * vec2(1.0, -1.0), agua);
	return agua;
}

// Hojas y troncos mojados: más oscuros y con brillo, a manchas. cuero: 1 = hoja, 0 = corteza (chupa más agua)
void lluvia_planta(vec3 p, float cuero, inout vec3 color, inout float asp, inout float brillo) {
	float m = lluvia_mundo.x;
	if (m < 0.01) return;
	float mancha = 0.5 + 0.5 * sin(p.x * 9.0 + sin(p.y * 5.0) * 2.0) * sin(p.z * 8.0 + sin(p.y * 1.7 + p.x * 3.0) * 2.0);
	float k = m * mix(mix(0.75, 1.0, mancha), 1.0, m * m);
	color *= mix(vec3(1.0), mix(vec3(0.50, 0.47, 0.44), vec3(0.66, 0.74, 0.62), cuero), k);
	asp = mix(asp, mix(0.42, 0.24, cuero) + mancha * 0.12, k);
	brillo = mix(brillo, 0.6, k);
}
