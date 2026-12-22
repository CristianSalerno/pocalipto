shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Lo que les sale del cuerpo a los infectados radiactivos (brotes.gd): carne estirada, herida abierta y hongos.
// COLOR.r = qué tan adentro del brote (0 = borde, se confunde con la piel), COLOR.g = altura,
// COLOR.b = 0 carne, hasta 0.45 fondo de la herida, 0.7 hongo por arriba, 0.82 hongo por abajo, 0.95 tallo
#include "suciedad.gdshaderinc"
global uniform float noche;
instance uniform vec3 piel = vec3(0.7, 0.36, 0.19);
varying vec3 lugar;
varying float altura;

float azar3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ruido3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(azar3(i), azar3(i + vec3(1, 0, 0)), f.x), mix(azar3(i + vec3(0, 1, 0)), azar3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(azar3(i + vec3(0, 0, 1)), azar3(i + vec3(1, 0, 1)), f.x), mix(azar3(i + vec3(0, 1, 1)), azar3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	lugar = VERTEX;
}

void fragment() {
	vec3 p = lugar + 3.0;
	float n1 = ruido3(p * 34.0);
	float n2 = ruido3(p * 90.0);
	float n3 = ruido3(p * 260.0);
	float pulso = 0.75 + 0.25 * sin(TIME * 1.7 + MODEL_MATRIX[3].x * 3.0 + n1 * 2.0);
	vec3 brillo = vec3(0.0);
	vec3 c;
	float aspero;
	float relieve;
	if (COLOR.b < 0.55) {
		// --- carne
		float hondo = smoothstep(0.08, 0.38, COLOR.b);
		vec3 enferma = mix(vec3(dot(piel, vec3(0.3, 0.55, 0.15))), piel, 0.35) * vec3(0.80, 0.92, 0.74);
		c = enferma * (0.30 + 0.38 * n1 + 0.22 * n3);
		c = mix(c, vec3(0.10, 0.11, 0.045) * (0.6 + n3), smoothstep(0.50, 0.78, ruido3(p * 21.0 + 5.0)) * smoothstep(0.1, 0.5, COLOR.r) * 0.7);   // podrida, verdosa
		c = mix(c, enferma * vec3(0.62, 0.17, 0.14), smoothstep(0.02, 0.35, COLOR.r) * (0.35 + 0.6 * n2));   // inflamada
		c = mix(c, vec3(0.050, 0.014, 0.028), smoothstep(0.40, 0.70, n1 * 0.7 + n2 * 0.3) * smoothstep(0.1, 0.6, COLOR.r) * 0.75);   // moretones
		vec3 q = p * 46.0 + vec3(n2, n1, n3) * 0.9;
		float vena = abs(ruido3(q * 0.9) - 0.5);
		c = mix(c, vec3(0.035, 0.012, 0.030), (1.0 - smoothstep(0.012, 0.05, vena)) * smoothstep(0.05, 0.3, COLOR.r) * 0.7);
		aspero = mix(0.55, 0.30, COLOR.r) + 0.2 * n3;
		relieve = n1 * 0.5 + n2 * 0.35 + n3 * 0.15 + smoothstep(0.05, 0.0, vena) * 0.25;
		// se raja donde está más estirada: borde muerto, carne viva y al fondo la luz
		float raja = abs(ruido3(p * 27.0 + vec3(n2, n3, n1) * 0.55) - 0.5);
		float ancho = 0.105 * smoothstep(0.35, 0.9, COLOR.r) * smoothstep(0.28, 0.75, ruido3(p * 15.0 + 9.0)) * (1.0 - hondo);
		float abre = ancho > 0.012 ? 1.0 - raja / ancho : -1.0;
		c = mix(c, vec3(0.03, 0.010, 0.010), smoothstep(-0.7, -0.05, abre));
		c = mix(c, CARNE * (0.4 + 1.3 * n3), smoothstep(-0.02, 0.18, abre));
		vec3 pus = mix(vec3(0.09, 0.30, 0.02), vec3(0.34, 0.40, 0.04), n2);
		float luz = smoothstep(0.25, 0.85, abre);
		relieve -= smoothstep(-0.3, 0.8, abre) * 0.9;
		// el fondo de la herida: carne mojada con pus que hierve despacio
		float hierve = ruido3(p * 60.0 + vec3(0.0, -TIME * 0.25, TIME * 0.1)) * 0.65 + ruido3(p * 130.0 + vec3(TIME * 0.2, 0.0, 0.0)) * 0.35;
		c = mix(c, CARNE * (0.3 + 1.5 * n2), smoothstep(0.02, 0.2, COLOR.b));
		luz = max(luz, hondo * smoothstep(0.38, 0.72, hierve + hondo * 0.12));
		c = mix(c, pus * 0.5, luz);
		aspero = mix(aspero, 0.18, max(luz, smoothstep(0.0, 0.3, COLOR.b)));
		brillo = pus * luz * luz * (0.8 + noche * 0.9) * (0.35 + 0.9 * n2) * pulso;
		// la luz de adentro se trasluce en la carne de alrededor
		float trasluce = max(exp(-raja * 16.0) * smoothstep(0.02, 0.09, ancho), smoothstep(0.0, 0.12, COLOR.b)) * smoothstep(0.3, 0.8, COLOR.r);
		brillo += vec3(0.10, 0.14, 0.012) * trasluce * (0.25 + noche * 0.45) * pulso;
		// donde asoma de la ropa o de la piel, sangre seca
		c = mix(c, SANGRE * (0.6 + n2), smoothstep(0.42, 0.20, COLOR.r + (n2 - 0.5) * 0.25) * smoothstep(0.0, 0.06, COLOR.r) * 0.92);
	} else {
		// --- hongos
		vec3 viejo = mix(vec3(0.085, 0.040, 0.020), vec3(0.17, 0.095, 0.045), COLOR.g);
		vec3 filo = vec3(0.25, 0.19, 0.09);
		float aros = sin(COLOR.r * 24.0 + n1 * 5.0) * 0.5 + 0.5;
		aspero = 0.8;
		relieve = n2 * 0.6 + n3 * 0.4 + aros * 0.3;
		if (COLOR.b < 0.76) {
			c = mix(viejo * (0.45 + 0.5 * n2), viejo * 1.25, aros * 0.6);
			c = mix(CARNE * 0.6, c, smoothstep(0.05, 0.45, COLOR.r + n1 * 0.2));
			c = mix(c, filo, smoothstep(0.78, 0.98, COLOR.r + (n2 - 0.5) * 0.15));
			brillo = vec3(0.16, 0.36, 0.04) * smoothstep(0.86, 1.0, COLOR.r) * (0.15 + noche * 0.35) * pulso;
		} else if (COLOR.b < 0.9) {
			float lamina = 0.5 + 0.5 * sin(COLOR.a * 170.0 + n1 * 9.0 + n2 * 2.5);
			lamina = mix(0.5, lamina, 0.35 + 0.4 * n1);
			c = mix(viejo * 0.8, filo * 0.6, 0.25 + 0.5 * lamina) * (0.5 + 0.7 * n2);
			c = mix(CARNE * 0.5, c, smoothstep(0.1, 0.6, COLOR.r + (n1 - 0.5) * 0.4));
			relieve = lamina;
			brillo = vec3(0.16, 0.45, 0.04) * smoothstep(0.9, 0.15, COLOR.r) * (1.0 - lamina) * (0.12 + noche * 0.45) * pulso;
		} else {
			c = mix(CARNE * 0.7, viejo * 1.3, smoothstep(0.0, 0.6, COLOR.r));
			float punta = smoothstep(0.72, 0.95, COLOR.r);
			c = mix(c, vec3(0.24, 0.26, 0.07) * (0.5 + 0.8 * n2), punta);
			aspero = mix(0.7, 0.3, punta);
			brillo = vec3(0.2, 0.42, 0.04) * punta * (0.35 + noche * 0.8) * pulso;
		}
	}
	// relieve fino sin textura: se inclina la normal según cómo cambia "relieve" en la pantalla
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, NORMAL);
	vec3 r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 g = sign(det) * (clamp(dFdx(relieve), -0.5, 0.5) * r1 + clamp(dFdy(relieve), -0.5, 0.5) * r2);
	NORMAL = normalize(abs(det) * NORMAL - g * 0.0035);
	ALBEDO = c;
	EMISSION = brillo;
	ROUGHNESS = clamp(aspero, 0.12, 1.0);
	SPECULAR = 0.45;
	BACKLIGHT = c * vec3(0.12, 0.05, 0.02);
}
