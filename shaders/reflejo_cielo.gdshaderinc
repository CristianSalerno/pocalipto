// LAS NUBES EN EL AGUA (interruptor "reflejo_agua"): el motor refleja el degradé del cielo y el halo
// del sol, pero no las nubes (shaders/cielo.gdshader las deja fuera del reflejo). Es la misma cuenta
// que hace el cielo, con los mismos valores: los pasa scripts/3d/aire.gd.
uniform float reflejo = 0.0;  // 0 = apagado (como antes)
uniform vec3 cenit : source_color = vec3(0.36, 0.47, 0.6);
uniform vec3 horizonte : source_color = vec3(0.72, 0.72, 0.7);
uniform vec3 color_nubes : source_color = vec3(0.85, 0.84, 0.82);
uniform float nubes = 0.0;
uniform sampler2D ruido_cielo : hint_default_black, repeat_enable, filter_linear_mipmap;
global uniform vec2 nubes_corridas;

vec3 cielo_liso(vec3 d) {
	return mix(horizonte, cenit, smoothstep(-0.02, 0.5, d.y));
}

// rgb: color de la nube; a: cuánto tapa
vec4 nube_en(vec3 d, float lod) {
	float alto = max(d.y, 0.0);
	vec2 p = d.xz / (alto + 0.12) * 0.18;
	float n = textureLod(ruido_cielo, p + nubes_corridas, lod).r * 0.65
		+ textureLod(ruido_cielo, p * 2.6 + nubes_corridas * 2.2 + 0.37, lod + 1.0).r * 0.35;
	float tapa = smoothstep(1.0 - nubes * 0.8 - 0.1, 1.0 - nubes * 0.8 + 0.22, n) * smoothstep(0.0, 0.1, alto);
	return vec4(mix(color_nubes * 0.72, color_nubes, smoothstep(0.0, 0.35, tapa)), tapa * 0.9);
}
