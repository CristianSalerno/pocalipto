"""CANCIONES CANTADAS de la radio con ACE-Step 1.5 (licencia MIT), en esta Mac y sin internet.
El programa vive fuera del proyecto (~/ace-step). Letras: GUIONES_RADIO.md.
  A=~/ace-step/paquete/app/ACE-Step-1.5
  $A/python_embeded/bin/python3 tools/propaganda/cantar.py $A CARPETA c1 [semilla]
"""
import os, sys, time
os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", TOKENIZERS_PARALLELISM="false")

CANCIONES = {
    "c1": {"bpm": 122, "tono": "A minor", "dura": 75,
        "estilo": "1980s Soviet disco, Eastern European euro-disco, catchy and silly, four-on-the-floor drums, octave synth bass, "
            "analog synth brass, balalaika riff, deep male lead vocal with thick Russian accent, shouting crowd choir answering in the chorus, clear diction",
        "letra": """[Intro]

[Verse 1]
He gets up early, what a crook!
He wrote his name inside a book!
He bought a chair, he owns a pan,
it's very clear: he's a bad, bad man!

[Chorus]
Tax the bad man! (Tax him!)
Tax the bad man! (Tax him!)
Take his boots and his frying pan,
and share it all! Tax the bad man!

[Verse 2]
We took his house, we took his hat,
we took the mouse, we taxed the cat.
Now he has nothing. What's the plan?
Find someone else! He's the new bad man!

[Chorus]
Tax the bad man! (Tax him!)
Tax the bad man! (Tax him!)
Take his boots and his frying pan,
and share it all! Tax the bad man!

[Outro]"""},
    "c2": {"bpm": 92, "tono": "C minor", "dura": 100,
        "estilo": "Soviet anthem, grand Red Army choir, solemn military march, deep bass male choir, tuba, snare drum, orchestral brass, "
            "solo baritone verses with Russian accent, massive powerful choir chorus, clear diction, vintage 1950s recording",
        "letra": """[Intro - snare drum and tuba]

[Verse 1 - solo baritone]
My boots belong to Boris, my bed belongs to Vlad,
my toothbrush is the village's, the village says it's bad.
My soup belongs to seven, my spoon belongs to ten,
I had a door on Monday. We are all outside again.

[Chorus - male choir]
Everything belongs to everyone!
The moon, the mud, the morning sun!
There's none for you, there's none for none!
Everything belongs to everyone!

[Verse 2 - solo baritone]
They came for what I carry, with their hands out, in a crowd.
I said "Comrades, I'll be generous." I said it very loud.
I shared with every neighbour till the magazine was done.

[Break - spoken word]
Especially the bullets.

[Chorus - male choir]
Everything belongs to everyone!
The moon, the mud, the morning sun!
There's none for you, there's none for none!
Everything belongs to everyone!

[Outro]"""},
}


def a_sonido(programa, destino):
    """Segunda parte: de lo compuesto (.pt) al archivo de sonido, por trozos de 1,3 s que se pisan un poco."""
    import torch, soundfile
    from diffusers.models import AutoencoderOobleck
    TROZO, BORDE, PASOS = 32, 8, 1920  # 1 cuadro = 1920 muestras a 48 kHz
    torch.mps.set_per_process_memory_fraction(0.5)
    inicio = time.time()
    latentes = torch.load(destino + ".pt", weights_only=True)
    vae = AutoencoderOobleck.from_pretrained(os.path.join(programa, "checkpoints", "vae")).to("mps").eval()
    total, partes = latentes.shape[-1], []
    with torch.inference_mode():
        for desde in range(0, total, TROZO - 2 * BORDE):
            a, b = max(0, desde - BORDE), min(total, desde + TROZO - BORDE)
            hasta = min(total, desde + TROZO - 2 * BORDE)
            sonido = vae.decode(latentes[:, :, a:b].to("mps")).sample[0].float().cpu()
            partes.append(sonido[:, (desde - a) * PASOS:(hasta - a) * PASOS])
            torch.mps.empty_cache()
    todo = torch.cat(partes, dim=1)
    todo = todo / max(1.0, float(todo.abs().max()))
    soundfile.write(destino, todo.T.numpy(), 48000, subtype="PCM_24")
    os.remove(destino + ".pt")
    print("HECHA %s: %.1f s de sonido, en %d s" % (destino, todo.shape[1] / 48000, time.time() - inicio), flush=True)


def main():
    if sys.argv[1] == "--sonido":
        return a_sonido(sys.argv[2], sys.argv[3])
    programa, carpeta, cual = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]), sys.argv[3]
    semillas = [int(x) for x in sys.argv[4:5]] or [7]
    c = CANCIONES[cual]
    os.makedirs(carpeta, exist_ok=True)
    destino, inicio = os.path.join(carpeta, "%s_%d.flac" % (cual, semillas[0])), time.time()
    sys.path.insert(0, programa)
    import torch
    from acestep.handler import AceStepHandler
    from acestep.inference import GenerationParams, GenerationConfig, generate_music

    # MODO LIVIANO: de fábrica, en Mac carga el modelo al doble de tamaño, lo copia otra vez para MLX
    # y suma un modelo de lenguaje. Aquí va en 16 bits, una sola copia y sin el de lenguaje.
    class Musica(AceStepHandler):
        @property
        def dtype(self):
            return self._tipo
        @dtype.setter
        def dtype(self, tipo):
            self._tipo = torch.bfloat16 if tipo == torch.float32 else tipo

        # Pasarla a sonido va en un programa nuevo que ocupa el lugar de este: así el modelo grande
        # suelta toda la memoria (si no, los dos juntos no entran en 18 GB).
        def tiled_decode(self, latentes, *a, **k):
            torch.save(latentes.detach().float().cpu(), destino + ".pt")
            print("COMPUESTA en %d s" % (time.time() - inicio), flush=True)
            os.execv(sys.executable, [sys.executable, "-B", os.path.abspath(__file__), "--sonido", programa, destino])

    # y cada pieza se lee directo a la gráfica, sin pasar antes entera por la memoria normal
    import transformers
    leer = transformers.AutoModel.from_pretrained
    def leer_directo(*a, **k):
        k.setdefault("dtype", torch.bfloat16)
        return leer(*a, device_map={"": "mps"}, **k)
    transformers.AutoModel.from_pretrained = leer_directo

    torch.mps.set_per_process_memory_fraction(0.8)  # si no alcanza, falla él y no se traba la Mac
    t = time.time()
    musica = Musica()
    estado, bien = musica.initialize_service(project_root=programa, config_path="acestep-v15-turbo", device="mps", use_mlx_dit=False)
    print(estado)
    if not bien:
        sys.exit(1)
    print("LISTO %d s, %.1f GB" % (time.time() - t, torch.mps.driver_allocated_memory() / 1e9), flush=True)
    s = semillas[0]
    p = GenerationParams(caption=c["estilo"], lyrics=c["letra"], vocal_language="en", bpm=c["bpm"], keyscale=c["tono"], timesignature="4",
        duration=c["dura"], inference_steps=8, shift=3.0, seed=s, thinking=False,
        use_cot_metas=False, use_cot_caption=False, use_cot_language=False)
    r = generate_music(musica, None, p, GenerationConfig(batch_size=1, use_random_seed=False, seeds=[s], audio_format="flac"), save_dir=carpeta)
    print("FALLO", r.error, flush=True)  # si va bien no se llega aquí: sigue a_sonido()
    sys.exit(1)


if __name__ == "__main__":
    main()
