shader_type spatial;
render_mode cull_disabled, depth_draw_never;
// Los vidrios de los vehículos: tinte leve, mugre en los bordes y rajaduras según los golpes.
global uniform float noche;
uniform sampler2D manchas : filter_linear_mipmap, repeat_enable;
uniform float suciedad = 0.4;
uniform float mojado = 0.0;
uniform float semilla = 0.0;
// VR-01: el vidrio de los faros tiene estrías y se enciende (ver vehiculo.gdshader)
uniform float opticas = 0.0;
uniform float luces = 0.0;
uniform vec4 focos[6];
uniform float dentro = 0.0;    // 1 = la cámara va adentro: vidrio limpio donde se mira
instance uniform vec3 pieza_en = vec3(0.0);
instance uniform float rajado = 0.0;  // 0 sano … 1 a punto de caerse

varying vec3 v_color;
varying vec3 v_lugar;
varying vec3 v_local;
varying vec3 v_normal;

void vertex() {
	v_color = vec3(UV.y, UV2.x, UV2.y);
	v_local = VERTEX;
	v_lugar = VERTEX + pieza_en;
	v_normal = NORMAL;
}

float azar(float n) { return fract(sin(n * 91.345) * 47453.5453); }

// Telaraña de rajaduras alrededor de un golpe
float telarana(vec2 p, float s) {
	float r = length(p);
	float a = atan(p.y, p.x) / TAU * 13.0;
	float gajo = floor(a);
	float f = abs(fract(a) - 0.5 + (azar(gajo + s) - 0.5) * 0.5 + sin(r * 21.0 + gajo) * 0.03);
	float metros = f / length(vec2(cos(r * 21.0 + gajo) * 0.63, 2.07 / max(r, 0.02)));  // distancia a la raja, en metros
	float grosor = mix(0.0045, 0.0005, dentro) * (1.0 - smoothstep(0.15, 0.9, r) * 0.6);
	float rayos = 1.0 - smoothstep(0.0, grosor, metros);
	rayos *= smoothstep(0.0, 0.03, r + 0.012);
	float anillo = fract(r * 9.0 + azar(gajo + s * 3.0) * 0.45);
	float vueltas = (1.0 - smoothstep(0.0, mix(0.05, 0.009, dentro), abs(anillo - 0.5))) * step(azar(gajo * 7.0 + floor(r * 9.0)), 0.6);
	return max(rayos, vueltas * 0.8);
}

void fragment() {
	vec3 n = abs(v_normal);
	vec2 uv = n.y > max(n.x, n.z) ? v_lugar.xz : (n.x > n.z ? v_lugar.zy : v_lugar.xy);
	vec3 m = texture(manchas, uv * 0.9 + semilla).rgb;
	float de_frente = abs(dot(NORMAL, VIEW));
	float mugre = suciedad * smoothstep(0.35, 0.8, m.r) * mix(0.55, 0.10, dentro);
	float tinte = mix(0.24, 0.035, dentro);
	float borde = pow(1.0 - de_frente, 4.0);
	vec3 base = v_color * v_color;
	float roja = step(0.25, base.r - base.b);  // los plásticos de atrás tiñen más
	vec3 color = mix(mix(base * 0.35, vec3(0.16, 0.13, 0.09), clamp(mugre * 1.6, 0.0, 1.0)), base, roja);
	float alfa = max(tinte, roja * 0.55) + mugre + borde * mix(0.45, 0.12, dentro);
	float raja = 0.0;
	if (rajado > 0.0) {
		vec2 p = n.x > n.z ? v_local.zy : v_local.xy;
		vec2 centro = vec2(azar(semilla + 1.0) - 0.5, azar(semilla + 2.0) - 0.5) * 0.3;
		vec2 medio = n.x > n.z ? vec2(0.45, 0.45) : vec2(0.0, 0.0);
		vec2 q = p - medio * 0.0 - centro;
		raja = telarana(q, semilla) * step(length(q), 0.15 + rajado * 1.1);
		raja = max(raja, telarana(q - vec2(0.35, 0.12), semilla + 4.0) * step(0.5, rajado) * step(length(q - vec2(0.35, 0.12)), rajado * 0.6));
		color = mix(color, vec3(0.75, 0.8, 0.8) * mix(1.0, 0.35, dentro), raja);
		alfa = max(alfa + rajado * 0.05, raja * mix(0.75, 0.30, dentro));
	}
	ALBEDO = color;
	ALPHA = clamp(alfa, 0.0, 0.95);
	ROUGHNESS = mix(0.05, 0.6, clamp(mugre * 2.0, 0.0, 1.0));
	SPECULAR = mix(0.6, 0.15, dentro);
	METALLIC = 0.0;
	if (opticas > 0.5 && v_color.g > 0.75 && rajado < 0.95) {
		float cerca = 0.0;
		float hay = 0.0;
		for (int i = 0; i < 6; i++) {
			if (focos[i].w > 0.0) {
				float d = distance(v_lugar.xy, focos[i].xy) + abs(v_lugar.z - focos[i].z) * 0.35;
				cerca = max(cerca, exp(-d * d / 0.0042));
				hay = max(hay, 1.0 - smoothstep(0.16, 0.24, d));
			}
		}
		float q = v_lugar.x / 0.013;
		float ver = (1.0 - smoothstep(0.3, 0.8, fwidth(q))) * hay;
		float s = fract(q) - 0.5;
		NORMAL = normalize(NORMAL + vec3(s * 0.75 * ver, 0.0, 0.0));
		float filo = smoothstep(0.30, 0.5, abs(s)) * ver;
		ALBEDO = mix(ALBEDO, vec3(0.62, 0.68, 0.70), hay * 0.4);
		ALPHA = clamp(ALPHA * mix(1.0, 0.6, hay) + hay * (0.05 + 0.13 * filo + luces * (0.12 + 0.5 * cerca)), 0.0, 0.95);
		SPECULAR = mix(SPECULAR, 0.8, hay);
		EMISSION = vec3(1.0, 0.84, 0.60) * luces * hay * (0.5 + 7.0 * cerca) * (0.75 + 0.5 * filo);
	}
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
