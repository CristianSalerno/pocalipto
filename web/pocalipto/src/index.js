// Servidor de la página: atiende POST /api/steam (el formulario "Tell me when it is out") y le manda un mail al dueño.
// Todo lo demás son los archivos fijos de public/. Las direcciones de los dueños (separadas por coma) son el secreto CORREO_DUENO del Worker: no está en la página ni en el repositorio, que es público.
// No se guarda nada y en los registros solo queda el código del error, nunca el mail ni el mensaje de la persona.
const TOPE_CUERPO = 4096, TOPE_EMAIL = 254, TOPE_MENSAJE = 500;
// Una sola dirección simple: sin espacios, comas, comillas, saltos de línea ni < >, así no se pueden colar cabeceras
const EMAIL = /^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]{1,64}@(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z][A-Za-z0-9-]{0,61}[A-Za-z0-9]$/;

const responder = (estado, error, extra = {}) => new Response(JSON.stringify(error ? { ok: false, error } : { ok: true }), {
	status: estado,
	headers: { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff", ...extra },
});

// Lee el cuerpo sin pasarse del tope, aunque no digan cuánto mide. Devuelve null si es demasiado grande.
async function leerCuerpo(pedido) {
	if (!pedido.body) return "";
	const lector = pedido.body.getReader(), letras = new TextDecoder();
	let total = 0, texto = "";
	for (;;) {
		const { done, value } = await lector.read();
		if (done) return texto + letras.decode();
		total += value.byteLength;
		if (total > TOPE_CUERPO) { await lector.cancel(); return null; }
		texto += letras.decode(value, { stream: true });
	}
}

async function avisarSteam(pedido, env) {
	if (pedido.method !== "POST") return responder(405, "method", { Allow: "POST" });
	if (pedido.headers.get("Origin") !== new URL(pedido.url).origin) return responder(403, "origin");
	if ((pedido.headers.get("Content-Type") || "").split(";")[0].trim().toLowerCase() !== "application/json") return responder(415, "type");

	const cuerpo = await leerCuerpo(pedido);
	if (cuerpo === null) return responder(413, "size");
	let datos;
	try { datos = JSON.parse(cuerpo); } catch { return responder(400, "json"); }
	if (!datos || typeof datos !== "object" || Array.isArray(datos)) return responder(400, "json");

	// Campo trampa: una persona no lo ve. No se responde "ok", por si lo llenó un gestor de contraseñas.
	if (datos.web) return responder(400, "trap");
	const email = typeof datos.email === "string" ? datos.email.trim() : "";
	if (email.length > TOPE_EMAIL || !EMAIL.test(email) || email.includes("..")) return responder(400, "email");
	if (datos.mensaje !== undefined && typeof datos.mensaje !== "string") return responder(400, "message");
	const mensaje = (datos.mensaje || "").replace(/\r\n?/g, "\n").replace(/[\u0000-\u0009\u000b-\u001f\u007f-\u009f\u2028\u2029\u202a-\u202e\u2066-\u2069]/g, " ").trim();
	if (mensaje.length > TOPE_MENSAJE) return responder(400, "message");

	if (!env.CORREO || !env.CORREO_DUENO || !env.CORREO_REMITENTE) return responder(503, "off");
	try {
		// Por persona, y otro para todos juntos: así nadie llena la casilla del dueño
		const ip = pedido.headers.get("CF-Connecting-IP") || "local";
		for (const [limite, clave] of [[env.LIMITE_PERSONA, ip], [env.LIMITE_TOTAL, "steam"]]) {
			if (limite && !(await limite.limit({ key: clave })).success) return responder(429, "rate", { "Retry-After": "60" });
		}
		await env.CORREO.send({
			from: { email: env.CORREO_REMITENTE, name: "Pocalipto" },
			to: env.CORREO_DUENO.split(",").map((d) => d.trim()).filter(Boolean),
			replyTo: email,
			subject: "Pocalipto en Steam: alguien quiere que le avisen",
			text: `Email: ${email}\n\nMensaje:\n${mensaje || "(sin mensaje)"}\n\n---\nLlegó por el formulario de la página de Pocalipto. Lo escribió un visitante: cuidado con los enlaces.`,
		});
	} catch (fallo) {
		console.error("steam: no se pudo mandar el mail", String(fallo?.code || "sin código"));
		return responder(502, "send");
	}
	return responder(200);
}

export default {
	async fetch(pedido, env) {
		const { pathname } = new URL(pedido.url);
		if (pathname === "/api/steam") return avisarSteam(pedido, env);
		if (pathname.startsWith("/api/")) return responder(404, "missing");
		return env.ASSETS.fetch(pedido);
	},
};
