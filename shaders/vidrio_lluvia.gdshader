shader_type spatial;
// LLUVIA EN LOS VIDRIOS DE LOS VEHÍCULOS (interruptor "lluvia_vidrio" de scripts/fisica.gd).
// Va como segunda pasada (next_pass) sobre assets/shaders/vehiculo_vidrio.gdshader y solo dibuja el agua:
//   - gotas que caen, se pegan, crecen y se achatan (dos tamaños), sin repetirse nunca;
//   - chorros: gotas gordas que corren dejando un hilo, para abajo con el auto quieto y para arriba
//     (o para atrás, en los vidrios de los lados) cuando el viento de la marcha gana;
//   - cada gota es una lente: muestra dado vuelta y corrido lo que hay detrás;
//   - lo barrido por las escobillas queda limpio y se vuelve a mojar (se calcula, no se guarda nada).
// Todo en metros sobre el plano de cada vidrio (x = a lo ancho, y = hacia arriba del vidrio).
// Quien manda es scripts/3d/vehiculos/lluvia_vidrio.gd. Escrito para Pocalipto, sin copiar de otros.
render_mode cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#define REFRACTA
#ifdef REFRACTA
uniform sampler2D detras : hint_screen_texture, filter_linear_mipmap, repeat_disable;
#endif

uniform float agua = 0.0;      // 0 = vidrio seco … 1 = chorreando
uniform float reloj = 0.0;     // segundos de lluvia fuerte que cayeron encima (bajo techo no avanza)
uniform float lluvia = 0.0;    // lo que está cayendo ahora mismo
uniform vec4 corridas = vec4(0.0);  // metros que ya corrieron los chorros: parabrisas, abajo, atrás, luneta
uniform vec2 viento = vec2(1.0, 0.0);  // x: sentido en el parabrisas (1 baja, -1 sube) · y: 0..1 lados hacia atrás
uniform vec4 barrido = vec4(0.0, 1.0, 1000.0, 0.0);  // vuelta (0..TAU), radianes por segundo, segundos guardadas, segundos trabadas
instance uniform vec4 gota_plano = vec4(0.0);     // normal hacia fuera · w: 0 nada, 1 parabrisas, 2 lado, 3 atrás
instance uniform vec3 gota_centro = vec3(0.0);
instance uniform vec4 gota_brazos = vec4(0.0);    // x del 1.º, x del 2.º (o el mismo), altura del eje, largo (0 = no hay)
instance uniform vec2 gota_angulos = vec2(0.06, 1.75);

varying vec3 v_local;

float azar(vec2 p) {
	p = fract(p * vec2(0.1037, 0.1131) + 0.071);
	p += dot(p, p.yx + 27.19);
	return fract(p.x * p.y * 91.37);
}

vec4 azar4(vec2 p) {
	return vec4(azar(p), azar(p + 37.3), azar(p + 71.9), azar(p + 113.1));
}

void vertex() {
	v_local = VERTEX;
}

// Gotas pegadas. En cada casilla nace una, dura una vuelta y nace otra en otro lado.
// limpio = segundos de lluvia desde que pasó la escobilla: solo quedan las nacidas después.
void gotas(vec2 p, float celda, float ritmo, float semilla, float chica, float grande, float cuantas, float limpio, float pix, inout vec2 cara, inout float hay) {
	vec2 q = p / celda;
	vec2 id = floor(q);
	float vida = reloj * ritmo + azar(id + semilla);
	float turno = floor(vida);
	float edad = vida - turno;
	if (edad > limpio * ritmo) return;
	vec4 h = azar4(id + semilla + mod(turno, 512.0) * vec2(17.0, 5.0));
	float entra = smoothstep(h.w - 0.08, h.w + 0.02, cuantas - 0.03);
	if (entra <= 0.0) return;
	// Pega, se aplasta de golpe y después engorda de a poco; al final se la lleva otra
	float r = mix(chica, grande, h.z * h.z) * (0.62 + 0.38 * smoothstep(0.0, 0.7, edad)) * smoothstep(0.0, 0.015, edad) * smoothstep(1.0, 0.985, edad) * entra;
	if (r < pix * 0.6) return;
	vec2 d = (q - id - 0.5) * celda - (h.xy - 0.5) * max(celda - r * 2.3, 0.0);
	d.y *= d.y > 0.0 ? 0.84 : 1.05;  // panzona abajo
	vec2 n = d / r;
	float l = length(n) * (1.0 + 0.16 * sin(n.x * 2.3 + h.x * 6.3) * sin(n.y * 2.0 + h.y * 6.3) + 0.07 * sin(n.x * 4.1 - n.y * 3.3 + h.z * 6.3));
	float m = 1.0 - smoothstep(1.0 - min(pix / r * 1.4, 0.8), 1.0, l);
	if (m > hay) {
		hay = m;
		cara = n;
	}
}

// Chorros: u = a lo ancho, v = contra la corriente. sentido -1 = van al revés.
void chorros(vec2 p, float corrio, float sentido, float cuantos, float ancho, float semilla, float fresco, float pix, inout vec2 cara, inout float hay, inout float lame) {
	float fila = floor(p.x / ancho);
	vec4 h = azar4(vec2(fila, semilla));
	float c = corrio * (0.55 + 0.9 * h.x) + h.y * 9.0;
	c += 0.028 * sin(c * 32.0 + h.z * 6.3);  // avanza a los tirones
	float largo = 0.34 + 0.2 * h.w;
	float v = p.y + c;
	float tramo = floor(v / largo);
	vec4 g = azar4(vec2(fila + semilla * 3.0, mod(tramo, 4096.0)));
	if (g.w > cuantos) return;
	float dv = (v - (tramo + 0.5) * largo) * sentido + largo * 0.32;  // 0 en la cabeza, + hacia la cola
	float cabeza = p.y - dv * sentido;
	// El camino depende del vidrio, no del tiempo: el hilo queda donde pasó la gota
	float y = p.y;
	float cx = (0.5 + (g.x - 0.5) * 0.3) * ancho + ancho * (0.13 * sin(y * 21.0 + h.x * 6.3) + 0.07 * sin(y * 53.0 + h.y * 6.3) + 0.03 * sin(y * 117.0 + h.z * 6.3));
	float du = p.x - fila * ancho - cx;
	float r = mix(0.0045, 0.0085, g.y) * fresco;
	if (r < 0.0008) return;
	float cola = clamp(dv / (largo * 0.75), 0.0, 1.0);
	if (dv > 0.0 && cola < 1.0) {
		float w = r * 0.95 * (1.0 - cola * 0.45);
		float a = abs(du) / w;
		lame = max(lame, (1.0 - smoothstep(0.9, 1.5, a)) * (1.0 - smoothstep(0.6, 1.0, cola)));
		// el hilo, que se afina
		float wh = w * 0.55 * (1.0 - cola);
		float m = (1.0 - smoothstep(0.55, 1.0, abs(du) / max(wh, 0.0001))) * 0.75 * smoothstep(pix * 0.35, pix * 1.2, wh);
		if (m > hay) { hay = m; cara = vec2(du / max(wh, 0.0001) * 0.8, 0.0); }
		// y las gotitas que va dejando
		float cy = floor(y / 0.011);
		float hz = azar(vec2(cy, fila + semilla));
		vec2 b = vec2(du + (hz - 0.5) * w * 0.7, (fract(y / 0.011) - 0.5) * 0.011);
		float rb = w * (0.35 + 0.45 * hz) * (1.0 - cola * 0.6) * step(0.35, hz);
		if (rb > pix * 0.5) {
			float mb = 1.0 - smoothstep(0.6, 1.0, length(b) / rb);
			if (mb > hay) { hay = mb; cara = b / rb; }
		}
	}
	vec2 d = vec2(du, dv);
	d.y *= d.y > 0.0 ? 0.42 : 0.95;
	float l = length(d) / r;
	float m = 1.0 - smoothstep(1.0 - min(pix / r * 1.4, 0.8), 1.0, l);
	if (m > hay) { hay = m; cara = vec2(d.x, d.y * sentido) / r; }
}

// Hace cuántos segundos pasó la escobilla por aquí (muchos = nunca), y si es el filo de lo barrido
float paso_escobilla(vec2 p, float eje_x, inout float filo) {
	vec2 d = p - vec2(eje_x, gota_brazos.z);
	float r = length(d) / gota_brazos.w;
	float a = (atan(d.y, d.x) - gota_angulos.x) / (gota_angulos.y - gota_angulos.x);
	if (r > 1.03 || r < 0.26 || a < -0.05 || a > 1.03) return 1000.0;
	filo = max(filo, max(smoothstep(0.985, 1.0, r) * smoothstep(1.03, 1.01, r), smoothstep(0.985, 1.0, a) * smoothstep(1.03, 1.01, a)));
	if (r > 1.0 || r < 0.28 || a > 1.0) return 1000.0;
	float sube = acos(clamp(1.0 - 2.0 * a, -1.0, 1.0));
	float baja = TAU - sube;
	float t;
	if (barrido.x >= baja) t = barrido.x - baja;
	else if (barrido.x >= sube) t = barrido.x - sube;
	else t = barrido.x + sube + barrido.z * barrido.y;
	return t / barrido.y + barrido.w;
}

void fragment() {
	int tipo = int(gota_plano.w + 0.5);
	if (tipo == 0 || agua <= 0.002) discard;
	vec3 n = gota_plano.xyz;
	vec3 ey = normalize(vec3(0.0, 1.0, 0.0) - n * n.y);
	vec3 ex = cross(n, ey);
	vec2 p = vec2(dot(v_local - gota_centro, ex), dot(v_local - gota_centro, ey));
	vec2 fw = fwidth(p);
	float pix = max(fw.x, fw.y);

	float filo = 0.0;
	float hace = 1000.0;
	if (tipo == 1 && gota_brazos.w > 0.0) {
		hace = paso_escobilla(p, gota_brazos.x, filo);
		if (gota_brazos.y != gota_brazos.x) hace = min(hace, paso_escobilla(p, gota_brazos.y, filo));
	}
	float limpio = hace > 900.0 ? 1000.0 : hace * max(lluvia, 0.0);
	float fresco = smoothstep(0.25, 1.6, limpio);

	vec2 cara = vec2(0.0);
	float hay = 0.0;
	float lame = 0.0;
	float cuantos = smoothstep(0.2, 1.0, agua) * 0.62;
	if (cuantos > 0.0) {
		if (tipo == 1) {
			float s = viento.x >= 0.0 ? 1.0 : -1.0;
			float f = fresco * smoothstep(0.0, 0.25, abs(viento.x));
			chorros(p, corridas.x, s, cuantos, 0.055, 3.0, f, pix, cara, hay, lame);
			chorros(p + vec2(0.021, 0.0), corridas.x * 1.3, s, cuantos * 0.7, 0.083, 11.0, f, pix, cara, hay, lame);
		} else if (tipo == 3) {
			chorros(p, corridas.w, 1.0, cuantos, 0.055, 5.0, 1.0, pix, cara, hay, lame);
		} else {
			if (viento.y < 0.98) chorros(p, corridas.y, 1.0, cuantos, 0.055, 7.0, 1.0 - viento.y, pix, cara, hay, lame);
			if (viento.y > 0.02) {
				float atras = ex.z > 0.0 ? -1.0 : 1.0;
				vec2 o = vec2(0.0);
				chorros(vec2(p.y + p.x * atras * -0.22, p.x * atras), corridas.z, 1.0, cuantos, 0.05, 13.0, viento.y, pix, o, hay, lame);
				if (o != vec2(0.0)) cara = vec2(o.y * atras, o.x);
			}
		}
	}
	// Las pegadas, salvo donde un chorro acaba de lamer el vidrio
	vec2 cara_g = vec2(0.0);
	float hay_g = 0.0;
	gotas(p, 0.0085, 0.30, 1.0, 0.0012, 0.0036, agua * 1.0, limpio, pix, cara_g, hay_g);
	gotas(p + 0.0031, 0.0150, 0.17, 41.0, 0.0022, 0.0064, agua * 0.9, limpio, pix, cara_g, hay_g);
	gotas(p + 0.0113, 0.031, 0.085, 83.0, 0.0045, 0.0118, agua * 0.7, limpio, pix, cara_g, hay_g);
	hay_g *= 1.0 - lame;
	if (hay_g > hay) { hay = hay_g; cara = cara_g; }

	// Película fina: ondula apenas lo de atrás. De lejos hace de las gotas que ya no se distinguen.
	float lejos = smoothstep(0.0012, 0.006, pix);
	float pelicula = agua * mix(0.62, 0.72, lejos) * smoothstep(0.0, 2.5, limpio) * (1.0 - lame * 0.6);
	float estela = 0.0;
	if (hace < 900.0 && agua > 0.05) {  // recién pasada: un velo a rayas finas que se va enseguida
		vec2 c1 = p - vec2(gota_brazos.x, gota_brazos.z);
		vec2 c2 = p - vec2(gota_brazos.y, gota_brazos.z);
		float r = min(length(c1), length(c2));
		estela = exp(-hace * 5.0) * (0.35 + 0.65 * azar(vec2(floor(r * 420.0), 3.0))) * min(agua * 1.5, 1.0);
	}
	filo *= agua * 0.8 * step(pix, 0.02);
	vec2 onda = vec2(sin(p.y * 61.0 + sin(p.x * 47.0) * 2.0), sin(p.x * 53.0 + sin(p.y * 39.0) * 2.0)) * 0.10;
	vec2 inclina = mix(onda * pelicula * smoothstep(0.5, 2.0, limpio), cara, hay);
	float l = min(length(cara), 1.0);

	mat3 a_vista = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	vec3 vx = normalize(a_vista * ex);
	vec3 vy = normalize(a_vista * ey);
	vec3 base = normalize(a_vista * n);
	float fuera = dot(base, VIEW) >= 0.0 ? 1.0 : -1.0;
	float alfa = max(hay, max(max(pelicula, estela * 0.55), filo * 0.6));
	vec3 empuje = vx * inclina.x + vy * inclina.y;
	NORMAL = normalize(base * fuera + empuje * mix(0.6, 1.1, hay) * (0.35 + 0.65 * l));
	ALBEDO = vec3(0.0);
	ROUGHNESS = mix(0.18, 0.04, hay);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	float orilla = smoothstep(0.62, 1.0, l) * hay;
#ifdef REFRACTA
	// La lente: el borde de la gota mira lejos hacia el otro lado, el centro casi derecho
	vec2 corre = -empuje.xy * vec2(1.0, -1.0) * mix(0.05, 0.07 + 0.20 * l * l, hay);
	corre.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	vec2 uv = SCREEN_UV + corre;
	uv = 1.0 - abs(1.0 - abs(uv));  // rebota en los bordes de la pantalla
	vec3 atras = textureLod(detras, uv, mix(4.2 * pelicula + 1.5 * estela, 1.6, hay)).rgb;
	// Luz que junta la gota: una medialuna clara del lado de abajo (el cielo dado vuelta) y el borde oscuro arriba
	vec3 cielo = textureLod(detras, vec2(SCREEN_UV.x, SCREEN_UV.y * 0.55), 6.0).rgb;
	float luna = smoothstep(0.25, 0.8, l) * smoothstep(0.1, -0.7, cara.y) * hay;
	float sombra = smoothstep(0.45, 1.0, l) * smoothstep(-0.2, 0.8, cara.y) * hay;
	EMISSION = atras * (1.0 - 0.35 * orilla) * (1.0 - 0.45 * sombra) * mix(1.0, 1.1, hay) + cielo * luna * 0.45;
	ALPHA = clamp(alfa * mix(1.0, 0.97, hay), 0.0, 1.0);
#else
	ALBEDO = vec3(0.10, 0.12, 0.13);
	ALPHA = clamp(alfa * mix(0.22, 0.16 + 0.42 * orilla, hay), 0.0, 1.0);
#endif
}
