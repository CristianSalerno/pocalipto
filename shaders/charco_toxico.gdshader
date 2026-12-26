shader_type spatial;
// Charco radiactivo: caldo verde brillante en lo hondo que se va perdiendo en el barro (sin canto duro).
render_mode blend_mix, depth_draw_never, cull_back;

uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float vivo = 1.0;  // 0 = después de ganar: agua sucia, ya no brilla
instance uniform float radio = 1.0;  // metros
varying vec3 pos_mundo;
varying vec2 local;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	local = VERTEX.xz;
}

void fragment() {
	vec2 p = pos_mundo.xz;
	float grande = texture(ruido, p * 0.045).r;
	float medio = texture(ruido, p * 0.17 + 0.3).r;
	float fino = texture(ruido, p * 0.9).r;
	// Metros desde la orilla hacia dentro, muy torcida
	float d = radio * (0.85 + (grande - 0.5) * 0.9 + (medio - 0.5) * 0.7) - length(local) + (fino - 0.5) * 0.25;
	d = min(d, radio * 1.28 - length(local));
	float barro = smoothstep(-0.05, 0.35 + radio * 0.1, d);          // tierra empapada alrededor
	float caldo = smoothstep(0.2, 0.55 + radio * 0.16, d);           // el líquido
	float hondo = smoothstep(0.5, 1.2 + radio * 0.3, d);
	vec2 corre = vec2(TIME * 0.012, -TIME * 0.009);
	float espuma = smoothstep(0.56, 0.7, texture(ruido, p * 0.5 + corre).r) * caldo;
	vec3 c = mix(vec3(0.045, 0.06, 0.02), vec3(0.2, 0.42, 0.06), caldo);
	c = mix(c, vec3(0.36, 0.75, 0.14), hondo * 0.8);
	c = mix(c, vec3(0.5, 0.62, 0.22), espuma * 0.5);
	c = mix(mix(vec3(0.05, 0.045, 0.025), vec3(0.09, 0.09, 0.05), caldo), c, vivo);
	ALBEDO = c;
	EMISSION = vivo * vec3(0.3, 0.85, 0.12) * (caldo * 0.12 + hondo * 0.55) * (0.7 + 0.6 * medio);
	ROUGHNESS = mix(0.75, 0.08, caldo);
	SPECULAR = 0.5;
	ALPHA = barro * mix(0.7, 0.96, caldo);
}
