/* Motor por modelado físico: cada cilindro empuja aire por caños de ida y vuelta (guías de onda) hasta el escape.
 * Pasado a C desde "enginesound" (src/gen.rs) de DasEtwas, https://github.com/DasEtwas/enginesound
 *   MIT License - Copyright (c) 2020 DasEtwas (el texto completo está en LICENCIA_enginesound.txt, al lado)
 * Cambios nuestros: carga del motor (con y sin gas), golpeteo de gasoil, bancadas desparejas y fallos en ralentí.
 * Lo compila y lo llama generar.py. Lee los datos por la entrada (ver leer()) y escribe float32 por la salida. */
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define PI2 6.283185307179586f
#define PI4 12.566370614359172f
#define TOPE 20.0f

static uint32_t semilla = 2463534242u;
static float ruido(void) {
	semilla ^= semilla << 13; semilla ^= semilla >> 17; semilla ^= semilla << 5;
	return semilla / 2147483648.0f - 1.0f;
}

typedef struct { float a, ultimo; } Bajo;
static void bajo_en(Bajo *f, float hz, float sr) { float k = PI2 * hz / sr; f->a = k / (k + 1.0f); f->ultimo = 0; }
static float bajo(Bajo *f, float x) { f->ultimo += (x - f->ultimo) * f->a; return f->ultimo; }

typedef struct { float *d; int n, p; } Linea;
typedef struct { Linea c0, c1; float alfa, beta, s0, s1; } Tubo;
static void linea_en(Linea *l, float seg, float sr) { l->n = (int)(seg * sr); if (l->n < 2) l->n = 2; l->d = calloc(l->n, sizeof(float)); l->p = 0; }
static void tubo_en(Tubo *t, float metros, float alfa, float beta, float sr) {
	linea_en(&t->c0, metros / 343.0f, sr); linea_en(&t->c1, metros / 343.0f, sr); t->alfa = alfa; t->beta = beta; t->s0 = t->s1 = 0;
}
static float frena(float x) { float a = fabsf(x); return a > TOPE ? copysignf(-1.0f / (a - TOPE + 1.0f) + 1.0f + TOPE, x) : x; }
static void saca(Tubo *t, float *a, float *b) {
	t->s1 = frena(t->c1.d[(t->c1.p + 1) % t->c1.n]); t->s0 = frena(t->c0.d[(t->c0.p + 1) % t->c0.n]);
	*a = t->s1 * (1.0f - fabsf(t->alfa)); *b = t->s0 * (1.0f - fabsf(t->beta));
}
static void mete(Tubo *t, float x0, float x1) {
	t->c0.d[t->c0.p] = t->s1 * t->alfa + x0; t->c1.d[t->c1.p] = t->s0 * t->beta + x1;
	t->c0.p = (t->c0.p + 1) % t->c0.n; t->c1.p = (t->c1.p + 1) % t->c1.n;
}

static float v_escape(float c) { return c > 0.75f && c < 1.0f ? -sinf(c * PI4) : 0.0f; }
static float v_admision(float c) { return c > 0.0f && c < 0.25f ? sinf(c * PI4) : 0.0f; }
static float vuelta(float x) { return x - floorf(x); }

typedef struct { float desfase, fuerza, tiro, suma; Tubo esc, adm, ext; float sonido, sale; } Cilindro;

static float leer(void) { float x = 0; if (scanf("%f", &x) != 1) { fprintf(stderr, "faltan datos\n"); exit(1); } return x; }

int main(void) {
	float sr = leer(), seg = leer(), rpm = leer();
	int nc = (int)leer();
	float quema = leer(), quema_t = leer(), piston = leer(), r_adm = leer(), temblor = leer(), falla = leer(), golpeteo = leer();
	float v_adm = leer(), v_esc = leer(), v_vib = leer(), l_adm = leer(), l_recto = leer(), refleja = leer();
	Cilindro *c = calloc(nc, sizeof(Cilindro));
	for (int i = 0; i < nc; i++) {
		c[i].desfase = leer(); c[i].fuerza = leer(); float l_ext = leer();
		tubo_en(&c[i].esc, 0.09f, 0.95f, 0.06f, sr); tubo_en(&c[i].adm, l_adm, 0.8f, -0.3f, sr); tubo_en(&c[i].ext, l_ext, 0.0f, 0.02f, sr);
		c[i].tiro = 1.0f;
	}
	int ns = (int)leer();
	Tubo *s = calloc(ns, sizeof(Tubo)), recto;
	for (int i = 0; i < ns; i++) tubo_en(&s[i], leer(), 0.0f, refleja, sr);
	tubo_en(&recto, l_recto, 0.05f, 0.05f, sr);
	Bajo f_ruido, f_vib, f_temblor, f_dc, f_golpe, f_golpe2;
	bajo_en(&f_ruido, 5000, sr); bajo_en(&f_vib, 250, sr); bajo_en(&f_temblor, 25, sr); bajo_en(&f_dc, 12, sr); bajo_en(&f_golpe, 4200, sr); bajo_en(&f_golpe2, 900, sr);
	float pos = 0, colector = 0, paso = rpm / (sr * 120.0f), golpe = 0;
	long previo = (long)(sr * 1.0f), total = (long)(sr * seg) + previo;
	for (long k = 0; k < total; k++) {
		pos = vuelta(pos + paso);
		float ra = bajo(&f_ruido, ruido()) * r_adm, tem = temblor * bajo(&f_temblor, ruido());
		float antes = colector / nc, admision = 0, vibra = 0;
		colector = 0;
		for (int i = 0; i < nc; i++) {
			float g = vuelta(pos + tem + c[i].desfase), x = cosf(g * PI4) * piston;
			if (g < 0.5f) c[i].suma = 0;
			else {
				if (c[i].suma == 0) { c[i].suma = 1; float r = ruido() * 0.5f + 0.5f; c[i].tiro = r < falla ? 0.25f : 1.0f - 0.25f * (ruido() * 0.5f + 0.5f); golpe += golpeteo * c[i].tiro; }
				if (g < quema_t * 0.5f + 0.5f) x += sinf(PI2 * (g - 0.5f) / quema_t) * quema * c[i].tiro * c[i].fuerza;
			}
			c[i].sonido = x;
			c[i].esc.alfa = 0.95f + (-0.01f - 0.95f) * v_escape(g); c[i].adm.alfa = 0.8f + (0.01f - 0.8f) * v_admision(g);
			float e0, e1, a0, a1, x0, x1;
			saca(&c[i].esc, &e0, &e1); saca(&c[i].adm, &a0, &a1); saca(&c[i].ext, &x0, &x1);
			c[i].sale = x0; mete(&c[i].ext, e1, antes);
			admision += a1; colector += x1; vibra += x;
		}
		float r0, r1, m0 = 0, m1 = 0;
		saca(&recto, &r0, &r1);
		for (int i = 0; i < ns; i++) { float a, b; saca(&s[i], &a, &b); m0 += a; m1 += b; }
		for (int i = 0; i < nc; i++) {
			mete(&c[i].esc, (1.0f - fabsf(c[i].esc.alfa)) * c[i].sonido * 0.5f, c[i].sale);
			mete(&c[i].adm, (1.0f - fabsf(c[i].adm.alfa)) * c[i].sonido * 0.5f, admision / nc + ra * v_admision(vuelta(pos + c[i].desfase)));
		}
		mete(&recto, colector, m0);
		colector += r0;
		for (int i = 0; i < ns; i++) mete(&s[i], r1 / ns, 0);
		golpe *= expf(-1.0f / (sr * 0.0022f));
		float cl = bajo(&f_golpe, ruido() * golpe); cl -= bajo(&f_golpe2, cl);
		float y = admision * v_adm + bajo(&f_vib, vibra) * v_vib + m1 * v_esc + cl;
		y -= bajo(&f_dc, y);
		if (k >= previo) fwrite(&y, 4, 1, stdout);
	}
	return 0;
}
