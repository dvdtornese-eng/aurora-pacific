"""Assaggi di voci più naturali (Qwen3-TTS, Apache 2.0), da far ascoltare a Davide prima di rifare le missioni.
Gira su GitHub (.github/workflows/voci-assaggi.yml): il cloud di lavoro non raggiunge i modelli.
Ogni voce si disegna dalla sua descrizione (nessuna persona vera imitata), poi la si copia sulle battute, come si farebbe per tutte."""
import gc, pathlib, time
import soundfile as sf, torch
from qwen_tts import Qwen3TTSModel

OUT = pathlib.Path('assaggi'); OUT.mkdir(exist_ok=True)
CAPO = 'A man in his forties, American English, a US Navy squadron commander in 1942. Deep grounded chest voice, a little rough, relaxed and confident, talking plainly to his own pilots. Natural, never theatrical.'
PILOTA = 'A young American fighter pilot in his twenties in 1942, male. Shouting over his radio in a dogfight: urgent, strained, breathless, fast. Natural, not a narrator.'
CAPO_JA = 'A Japanese man in his forties, a naval aviation squadron leader in 1942, native Japanese. Low hard voice, shouting orders over the radio in combat: urgent, commanding, strained.'
IO_JA = 'A young Japanese man in his twenties, a navy pilot in 1942, native Japanese. Quiet tired voice, speaking to himself in the cockpit, low, close, slow, with small pauses. Natural and human.'
# nome, lingua, descrizione, frase di prova della voce, battuta del gioco
RIGHE = [
    ('briefing_en', 'English', CAPO, 'All right, listen up. We have a long morning ahead of us, and I want every one of you back aboard.',
     'Radar has picked up a large formation to the northwest. Take off right away, and climb.'),
    ('radio_grido_en', 'English', PILOTA, "He's on my tail! I can't shake him! Get him off me, now!",
     'From the side, Two! You saw what happened to Three!'),
    ('radio_grido_ja', 'Japanese', CAPO_JA, '敵機だ！右下にいるぞ！油断するな、俺に続け！', 'また来た！南東だ！戦闘機もいる！全機、続け！'),
    ('radio_piano_ja', 'Japanese', IO_JA, '海は静かだ。母艦はもう見えない。帰れるだろうか。', '燃料計を見る。船を見る。それから、燃料計を見るのをやめる。'),
]

def carica(nome):
    return Qwen3TTSModel.from_pretrained(f'Qwen/Qwen3-TTS-12Hz-1.7B-{nome}', device_map='cpu', dtype=torch.float32, attn_implementation='sdpa')

def salva(nome, t0, w, sr):
    sf.write(OUT / f'{nome}.wav', w, sr)
    print(nome, round(len(w) / sr, 2), 's di voce in', round(time.time() - t0), 's', flush=True)

torch.manual_seed(1942)
m, rif = carica('VoiceDesign'), {}
for nome, lingua, voce, prova, battuta in RIGHE:
    for cosa, testo in (('rif', prova), ('diretta', battuta)):
        t0 = time.time(); w, sr = m.generate_voice_design(text=testo, language=lingua, instruct=voce)
        salva(f'{nome}_{cosa}', t0, w[0], sr)
        if cosa == 'rif':
            rif[nome] = (w[0], sr)
del m; gc.collect()
m = carica('Base')
for nome, lingua, voce, prova, battuta in RIGHE:
    p = m.create_voice_clone_prompt(ref_audio=rif[nome], ref_text=prova)
    t0 = time.time(); w, sr = m.generate_voice_clone(text=battuta, language=lingua, voice_clone_prompt=p)
    salva(f'{nome}_copiata', t0, w[0], sr)
