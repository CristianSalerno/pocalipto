shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/borde.gdshaderinc"
// Guantes de lana y mangas de abrigo (ropa_invierno.gd). El tejido se dibuja aquí, sin texturas.
// UV.y va en metros a lo largo del brazo (0 = la boca de la manga, negativo hacia el codo).
uniform int tejido = 0;   // 0 lana tejida, 1 acolchado, 2 paño, 3 piel, 4 deportiva de dos rayas, 5 traje nuclear, 6 guante nuclear
uniform vec3 color1 : source_color = vec3(0.3);
uniform vec3 color2 : source_color = vec3(1.0);

float azar(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1, 0)), f.x), mix(azar(i + vec2(0, 1)), azar(i + vec2(1, 1)), f.x), f.y);
}

// el trébol de radiación (1 = pintado); p en metros, r = radio
float trebol(vec2 p, float r) {
	float d = length(p) / r;
	float a = abs(mod(atan(p.x, p.y) + 3.14159265, 2.0943951) - 1.0471976);   // tres aspas de 60 grados
	float aspa = step(0.3, d) * step(d, 1.0) * step(a, 0.5235988);
	return max(aspa, step(d, 0.19));
}

// alto de la tela en metros, para el relieve
float relieve(vec2 uv) {
	if (tejido == 0) {   // puntos en V
		vec2 p = uv / vec2(0.0042, 0.0036);
		float x = abs(fract(p.x) - 0.5) * 2.0;
		float y = fract(p.y + x * 0.6);
		return 0.0007 * sqrt(max(0.0, sin(x * PI) * sin(y * PI)));
	}
	vec2 m = vec2(uv.x * 0.32, uv.y);   // la vuelta del brazo son unos 32 cm
	if (tejido == 1) {   // bastones de algodón cosidos a lo largo
		float x = fract(uv.x * 9.0);
		float costura = pow(abs(x * 2.0 - 1.0), 3.0);
		return 0.004 * (1.0 - costura) + 0.0012 * ruido(m * vec2(60.0, 130.0)) + 0.0018 * costura * sin(uv.y * 520.0) * 0.4;
	}
	if (tejido == 2) {
		return 0.0011 * ruido(m * 700.0) + 0.002 * ruido(m * 40.0);
	}
	if (tejido == 3) {
		return 0.005 * ruido(m * vec2(420.0, 60.0)) + 0.004 * ruido(m * vec2(130.0, 28.0));
	}
	if (tejido == 5) {   // tela sellada: arrugas grandes y suaves
		return 0.0035 * ruido(m * vec2(24.0, 55.0)) + 0.0008 * ruido(m * 160.0);
	}
	if (tejido == 6) {   // goma, con aros en el puño
		return 0.0008 * ruido(uv * 220.0) + 0.0012 * smoothstep(0.2, 0.8, abs(fract(uv.y * 90.0) - 0.5) * 2.0) * step(uv.y, 0.045);
	}
	return 0.0025 * ruido(m * vec2(28.0, 70.0));
}

void fragment() {
	vec3 c = color1;
	float aspero = 0.95;
	float h = relieve(UV);
	if (tejido == 0) {
		c *= 0.72 + 480.0 * h;
	} else if (tejido == 1) {
		c *= 0.62 + 95.0 * h + 0.1 * ruido(UV * vec2(300.0, 900.0));
		c = mix(c, color2, step(-0.028, UV.y) * 0.75);
	} else if (tejido == 2) {
		c *= 0.7 + 0.45 * ruido(UV * vec2(260.0, 800.0));
	} else if (tejido == 3) {
		c *= 0.35 + 110.0 * h;
	} else if (tejido == 5) {
		float y = -UV.y;   // metros desde la boca
		c *= 0.9 + 0.1 * ruido(UV * vec2(90.0, 280.0));
		float cinta = step(y, 0.05);
		float franja = step(0.5, fract(UV.x * 14.0 + y * 45.0)) * (step(y, 0.009) + step(0.041, y));
		c = mix(c, mix(color2, vec3(0.02), clamp(franja, 0.0, 1.0)), cinta);
		vec2 q = vec2((fract(UV.x * 5.0) - 0.5) * 0.064, y - 0.025);
		c = mix(c, vec3(0.02), trebol(q, 0.0125) * cinta);
		aspero = mix(0.7, 0.45, cinta);
	} else if (tejido == 6) {
		c *= 0.92 + 0.08 * ruido(UV * 300.0);
		float franja = step(0.5, fract(UV.x * 55.0 + UV.y * 55.0)) * step(UV.y, 0.012);
		c = mix(c, color2, franja);
		float d = length(UV2);
		c = mix(c, color2, step(0.0235, d) * step(d, 0.0255));
		c = mix(c, color2, trebol(UV2, 0.021));
		aspero = 0.38;
	} else {
		float x = abs(fract(UV.x + 0.25) - 0.5);
		float raya = step(0.018, x) * step(x, 0.052);   // dos. Ni una más: la tercera es de otra marca
		c = mix(c, color2, raya);
		float puno = step(-0.035, UV.y);
		c = mix(c, color1 * (0.7 + 0.3 * step(0.5, fract(UV.x * 60.0))), puno);
		aspero = 0.5;
	}
	float mugre = ruido(UV * vec2(9.0, 26.0));
	ALBEDO = c * mix(0.78, 1.0, mugre);
	ROUGHNESS = aspero;
	SPECULAR = 0.3;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	// relieve a partir de cómo cambia el alto en la pantalla
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy, n);
	vec3 r2 = cross(n, dx);
	float det = dot(dx, r1);
	vec3 grad = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * n - grad);
	if (!FRONT_FACING) {
		ALBEDO *= 0.5;
	} else {
		EMISSION += borde_emision(NORMAL, VIEW, INV_VIEW_MATRIX, ALBEDO, 1.0);
		BACKLIGHT += borde_lampara(NORMAL, VIEW, ALBEDO, 1.0);
	}
}
