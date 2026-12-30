shader_type spatial;
render_mode cull_back;
// La punta del cigarrillo (scripts/3d/vicios/vicioso.gd): tabaco antes de encender; después, ceniza gris con
// grietas encendidas. "fuerza" 0 apagado · 0.35 encendido · 1 en plena calada.
uniform float fuerza = 0.0;
varying vec3 sitio;

float azar(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float grumo(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(azar(i), azar(i + vec3(1, 0, 0)), f.x), mix(azar(i + vec3(0, 1, 0)), azar(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(azar(i + vec3(0, 0, 1)), azar(i + vec3(1, 0, 1)), f.x), mix(azar(i + vec3(0, 1, 1)), azar(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { sitio = VERTEX; }

void fragment() {
	float n = grumo(sitio * 900.0) * 0.65 + grumo(sitio * 2100.0) * 0.35;
	float arde = smoothstep(0.02, 0.3, fuerza);
	float junto = smoothstep(-0.0075, -0.0005, sitio.z);  // 1 junto al papel, 0 en la punta de ceniza
	vec3 tabaco = mix(vec3(0.16, 0.08, 0.035), vec3(0.36, 0.2, 0.09), n);
	vec3 ceniza = mix(vec3(0.13, 0.125, 0.12), vec3(0.52, 0.5, 0.48), n);
	ceniza = mix(ceniza, vec3(0.035, 0.025, 0.02), smoothstep(0.75, 1.0, junto));
	ALBEDO = mix(tabaco, ceniza, arde);
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	float late = 0.92 + 0.08 * sin(TIME * 7.0 + n * 6.0);
	float grieta = smoothstep(0.66 - 0.6 * fuerza, 0.95 - 0.5 * fuerza, n * 0.75 + junto * 0.4);
	// Rojo casi puro y sin pasar de 1,3: con el filtro del juego (AgX), más fuerte o más naranja se ve blanco.
	vec3 calor = mix(vec3(0.6, 0.015, 0.0), vec3(1.25, 0.13, 0.0), grieta * (0.35 + 0.65 * fuerza));
	EMISSION = calor * mix(0.35 + 0.35 * fuerza, 1.0, grieta) * arde * late;
	ALBEDO *= 1.0 - arde * mix(0.35, 0.9, max(grieta, fuerza));  // lo encendido no refleja: así no se lava con una lámpara
}
