shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Resplandor de los ojos de los infectados (ver ojos_brillantes.gd). De día mide cero y no se dibuja.
#include "suciedad.gdshaderinc"
global uniform float noche;
instance uniform vec4 color : source_color = vec4(1.0, 0.6, 0.1, 1.0);
instance uniform vec4 datos = vec4(1.0, 1.0, 0.0, 0.0);   // ojo izquierdo y derecho encendidos, semilla, radiactivo
const float TAMANO = 0.034;        // metros, de cerca
const float MINIMO = 0.0095;       // de lejos: parte del alto de la pantalla que ocupa como poco
varying float fuerza;

void vertex() {
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float lejos = PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : max(-v.z, 0.05);
	vec3 frente = normalize((MODELVIEW_MATRIX * vec4(0.0, 0.0, -1.0, 0.0)).xyz);
	float de_frente = smoothstep(-0.05, 0.45, dot(frente, normalize(-v.xyz)));   // de espaldas no se ven
	float prende = max(smoothstep(0.35, 0.85, noche), datos.w * 0.35);
	float encendido = UV2.x > 0.5 ? datos.y : datos.x;
	fuerza = de_frente * prende * encendido * parpadeo(datos.z, TIME);
	// se ven enteros hasta 22 m y se van apagando hasta 38 m
	// de lejos la cámara desenfoca (mundo_3d.gd, desde 19 m): más grandes y más fuertes, para que la luz no se pierda
	float borroso = smoothstep(17.0, 28.0, lejos);
	float minimo = MINIMO * mix(1.0, 1.5, borroso) * lejos / PROJECTION_MATRIX[1][1];
	float medida = max(TAMANO, minimo);
	fuerza *= mix(0.55, 1.0, smoothstep(4.0, 14.0, lejos)) * (1.0 - smoothstep(22.0, 38.0, lejos)) * mix(1.0, 5.0, borroso);
	v.xy += UV * medida * step(0.01, fuerza);
	v.xyz *= 1.0 - 0.05 / lejos;   // un poco hacia la cámara: que no lo tapen los párpados
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	float r = length(UV);
	float centro = 1.0 - smoothstep(0.05, 0.38, r);
	float halo = pow(max(1.0 - r, 0.0), 2.5);
	ALBEDO = mix(color.rgb, vec3(1.0), centro * 0.35) * (centro * 2.2 + halo * 0.75) * fuerza;
}
