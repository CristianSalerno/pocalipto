// TRATAMIENTO VISUAL "Chernóbil" (30/12/2026): el acabado de la imagen, en una sola pasada sobre el 3D
// ya dibujado. Va debajo del HUD, así que los textos y los iconos no se tocan. Los valores los pone
// scripts/3d/tratamiento.gd. Con LIGERO (calidad gráfica baja) solo hace el color: sin nitidez,
// volumen, resplandor ni copias borrosas de la pantalla.

#ifdef LIGERO
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear;
#else
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_linear_mipmap;
#endif
uniform float nitidez = 0.0;      // realza el detalle fino (recupera lo que se pierde al ampliar el 3D)
uniform float claridad = 0.0;     // contraste local: da volumen a los tonos medios
uniform float halo = 0.0;         // resplandor suave alrededor de lo más claro
uniform vec3 color_halo = vec3(1.0, 0.8, 0.6);
uniform float contraste = 0.0;    // curva en S (0 = nada)
uniform float exposicion = 1.0;
uniform float saturacion = 1.0;
uniform float viveza = 0.0;       // sube solo los colores apagados
uniform float plata = 0.0;        // "bleach bypass": película revelada sin quitar la plata
uniform vec3 sombras = vec3(0.0);  // color que se suma a las sombras
uniform vec3 luces = vec3(1.0);    // color que multiplica a las luces
uniform float vineta = 0.0;
uniform float grano = 0.0;
uniform float aberracion = 0.0;   // separación de colores en las esquinas, en píxeles

float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

#ifndef LIGERO
vec3 borroso(vec2 uv, vec2 px, float nivel) {
	vec2 d = px * exp2(nivel) * 0.75;
	return (textureLod(pantalla, uv + d * vec2(0.5, 1.0), nivel).rgb
		+ textureLod(pantalla, uv + d * vec2(-1.0, 0.5), nivel).rgb
		+ textureLod(pantalla, uv + d * vec2(-0.5, -1.0), nivel).rgb
		+ textureLod(pantalla, uv + d * vec2(1.0, -0.5), nivel).rgb) * 0.25;
}
#endif

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 p = uv - 0.5;
	vec3 c = textureLod(pantalla, uv, 0.0).rgb;
	float l;
#ifndef LIGERO
	if (aberracion > 0.0) {
		vec2 a = p * dot(p, p) * 4.0 * aberracion * px.y * vec2(px.x / px.y, 1.0);
		c.r = textureLod(pantalla, uv + a, 0.0).r;
		c.b = textureLod(pantalla, uv - a, 0.0).b;
	}
	// Nitidez que se adapta: menos donde ya hay mucho contraste (sin bordes blancos)
	vec3 n = textureLod(pantalla, uv + vec2(0.0, -px.y), 0.0).rgb;
	vec3 s = textureLod(pantalla, uv + vec2(0.0, px.y), 0.0).rgb;
	vec3 e = textureLod(pantalla, uv + vec2(px.x, 0.0), 0.0).rgb;
	vec3 o = textureLod(pantalla, uv + vec2(-px.x, 0.0), 0.0).rgb;
	float l0 = lum(c), ln = lum(n), ls = lum(s), le = lum(e), lo = lum(o);
	float mn = min(l0, min(min(ln, ls), min(le, lo)));
	float mx = max(l0, max(max(ln, ls), max(le, lo)));
	float cuanta = sqrt(clamp(min(mn, 1.0 - mx) / max(mx, 0.001), 0.0, 1.0));
	c += clamp((l0 - (ln + ls + le + lo) * 0.25) * nitidez * 2.0 * cuanta, -0.12, 0.12);
	// Contraste local (sobre todo en los tonos medios)
	vec3 medio = borroso(uv, px, 5.0);
	l = lum(c);
	c *= 1.0 + clamp((l - lum(medio)) * claridad * smoothstep(0.0, 0.25, l) * (1.0 - smoothstep(0.6, 1.0, l)), -0.35, 0.35) / max(l, 0.08);
	// Resplandor de lente
	vec3 ancho = borroso(uv, px, 6.0);
	c += color_halo * ancho * smoothstep(0.35, 0.95, lum(ancho)) * halo * (1.0 - c);
#endif
	// Color
	c = clamp(c * exposicion, 0.0, 1.0);
	c = mix(c, c * c * (3.0 - 2.0 * c), contraste);
	l = lum(c);
	float sat = max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b));
	c = mix(vec3(l), c, saturacion + viveza * (1.0 - sat) * smoothstep(0.05, 0.3, l));
	vec3 pl = mix(2.0 * c * l, 1.0 - 2.0 * (1.0 - c) * (1.0 - l), step(0.5, l));
	c = mix(c, pl, plata);
	l = clamp(lum(c), 0.0, 1.0);
	c += sombras * (1.0 - l) * (1.0 - l) * smoothstep(0.0, 0.12, l + 0.02);
	c *= mix(vec3(1.0), luces, smoothstep(0.15, 0.85, l));
	// Lente
	p.x *= px.y / px.x;
	c *= 1.0 - smoothstep(0.35, 1.1, length(p)) * vineta;
	float g = fract(sin(dot(floor(FRAGCOORD.xy / 1.5) + fract(TIME) * 61.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	c += g * grano * (1.0 - 0.6 * l);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
