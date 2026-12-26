// LUZ DE BORDE Y CONTRALUZ (interruptor "luz_borde" en scripts/fisica.gd). Los valores los pone
// scripts/3d/aire.gd una vez por actualización de la luz; con el interruptor apagado valen 0 y todo
// queda igual que antes. No añade luces ni dibujos: son unas pocas sumas en cada shader.
global uniform vec3 borde_color;  // color del cielo, el sol o la luna, ya multiplicado por su fuerza
global uniform vec4 borde_dir;    // xyz: hacia el sol o la luna; w: cuánto borde dan las lámparas
global uniform vec4 contraluz;    // xyz: hacia el sol; w: cuánta luz de más atraviesa hojas y telas (sol bajo)

// Lo que se suma a EMISSION: un filo suave del lado del sol o la luna y de los hombros para arriba.
vec3 borde_emision(vec3 n, vec3 v, mat4 inv_vista, vec3 c, float cuanto) {
	float f = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	f *= f * 0.7;  // ancho y flojo: que no parezca un contorno dibujado
	vec3 nm = mat3(inv_vista) * n;
	float lado = 0.25 + 0.55 * smoothstep(-0.2, 0.8, dot(nm, borde_dir.xyz)) + 0.20 * clamp(nm.y, 0.0, 1.0);
	return borde_color * mix(vec3(0.34), c, 0.45) * (f * lado * cuanto);
}

// Lo que se suma a BACKLIGHT: así el filo también toma el color de una lámpara o linterna que esté
// detrás, y respeta su alcance y su sombra (lo calcula el motor con cada luz).
vec3 borde_lampara(vec3 n, vec3 v, vec3 c, float cuanto) {
	float f = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	return mix(vec3(0.22), c, 0.6) * (f * f * f * cuanto * borde_dir.w);
}

// Hojas, pasto y telas mirando hacia el sol bajo: la luz que las atraviesa se nota más.
float mas_contraluz(vec3 v, mat4 inv_vista) {
	float d = clamp(dot(-(mat3(inv_vista) * v), contraluz.xyz) * 0.5 + 0.5, 0.0, 1.0);
	return 1.0 + contraluz.w * d * d * d;
}
