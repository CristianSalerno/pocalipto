"""CANCIONES CANTADAS de la radio con ACE-Step 1.5 (licencia MIT), en esta Mac y sin internet.
El programa vive fuera del proyecto (~/ace-step). Letras: GUIONES_RADIO.md.
  A=~/ace-step/paquete/app/ACE-Step-1.5
  $A/python_embeded/bin/python3 tools/propaganda/cantar.py $A CARPETA c1 [semilla]
"""
import os, sys, time
os.environ.update(HF_HUB_OFFLINE="1", TRANSFORMERS_OFFLINE="1", TOKENIZERS_PARALLELISM="false")

CANCIONES = {
    "c1": {"bpm": 126, "tono": "A minor", "dura": 75,
        "estilo": "traditional Soviet Russian folk dance, wild kazachok energy, balalaika orchestra, bayan accordion, domra tremolo, stomping boots, hand claps, oompah tuba, minor key, accelerating tempo, bold baritone soloist and roaring Red Army men's choir answering with shouts of hey, male vocals in English with thick Russian accent, clear diction, vintage mono 1960s Melodiya vinyl recording",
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
    "c2": {"bpm": 84, "tono": "C minor", "dura": 115,
        "estilo": "Soviet patriotic anthem, Red Army choir, huge deep basso profundo male choir, solemn slow march, balalaika orchestra, bayan accordion, brass band, timpani, snare drum, solo baritone verses, minor key, male vocals in English with thick Russian accent, clear diction, vintage mono 1960s Melodiya vinyl recording",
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
    "c3": {"bpm": 132, "tono": "D minor", "dura": 70,
        "estilo": "drunken Russian village wedding song, chastushka, garmon accordion, balalaika, spoons percussion, hand claps, tuba oompah, rowdy male drinking choir, whistles, minor key, male vocals in English with thick Russian accent, clear diction, vintage mono 1960s Melodiya vinyl recording",
        "letra": """[Intro - accordion]

[Verse 1]
The baker's in his hammock and the bread is in the wheat,
the doctor's gone out fishing, so be careful with your feet!
The fireman says "Tomorrow", and the fire says "Today",
but nobody's unhappy, for there's nobody to pay!

[Chorus - drinking choir]
Hey! Nobody has to work!
Hey! The boss is now a clerk!
Hey! The clerk is in the park,
and that is why we're singing in the dark!

[Verse 2 - instruments leave one by one]
The drummer's on his holiday, the tuba's gone to bed,
the man who wrote the second verse

[Outro - one quiet voice, no instruments]
Hey. Nobody has to work."""},
    "c4": {"bpm": 76, "tono": "E minor", "dura": 80,
        "estilo": "Russian work song, Volga boatmen style barge hauler chant, slow heavy shovel hits on the beat, tired lonely bass soloist, call and response with lazy deep male choir, sparse balalaika, bayan accordion drone, minor key, male vocals in English with thick Russian accent, clear diction, vintage mono 1960s Melodiya vinyl recording",
        "letra": """[Intro - shovel hits]

[Verse - call and response]
Who gets up at five a.m.?
(Not us! Not us!)
Who's been paying all of them?
(Thank you! Thank you!)
Whose is the money that I made?
(It's ours! It's ours!)
And who decided what I'm paid?
(We did! For hours!)

[Chorus - male choir]
From each according to his back,
to each according to his snack!
You can rest when the work is through!

[Outro - solo]
And when is that?
(It's up to you!)"""},
    "c5": {"bpm": 72, "tono": "A minor", "dura": 90,
        "estilo": "old Russian romance ballad, Soviet restaurant singer, seven-string guitar, weeping gypsy violin, bayan accordion, slow waltz feeling, melancholic dramatic crooner baritone, minor key, male vocals in English with thick Russian accent, clear diction, vintage mono 1960s Melodiya vinyl recording",
        "letra": """[Intro - violin and guitar]

[Verse 1]
I followed you from Tuesday, through the ash and through the rain.
I lost a shoe, I lost an arm, I shared them, no complaint.
You think I want to eat you, dear. You run, you scream, you hide.
I only want what's mine, my love: the half you keep inside.

[Chorus]
Spare change, spare change,
it was never yours at all.
Spare change, spare change,
I can hear the kopeks call.
I do not want your brain, my love,
I voted, and I'm through.
There's fifty kopeks in your coat,
and all of us are due.

[Outro - violin]"""},
    "c6": {"bpm": 116, "tono": "G major", "dura": 56,
        "estilo": "cheerful Soviet newsreel march, 1950s parade, brass band, glockenspiel, snare drum, bright mixed choir singing in unison, optimistic and proud, propaganda film soundtrack, English lyrics with Russian accent, clear diction, vintage mono 1950s recording",
        "letra": """[Intro - brass fanfare]

[Verse - choir]
We planned a hundred tractors and we almost built a wheel!
We planned a feast for millions and we shared a single meal!
We ended all the hunger, for the hungry all have died!
We ended all the traffic, for there's nobody to drive!

[Chorus - full choir]
The plan is working! The plan is great!
It's only sixty-one years late!
And if you're cold, and if you're sad,
remember, it's the other man who's bad!

[Outro - brass fanfare]"""},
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
