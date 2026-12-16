# Prepara la banca dei suoni registrati del GIOCO (15/12, «spari ed effetti fanno pena»: prompt approvato da Davide).
#
# Le registrazioni nuove sono quelle che Davide ha messo nella cartella «AURORA PACIFIC/AUDIO MUSICA EFFETTI» sul Mac
# (14/12), tutte da Pixabay: Pixabay Content License, uso commerciale permesso anche dentro un'app, non si rivendono da
# sole (crediti in CREDITS.md). Gli originali NON stanno nel repository: si passa la cartella come argomento.
# I suoni del trailer (Freesound CC0, src/apertura/suoni) il gioco li usa così come sono, non passano di qui.
#
# Per non fare trenta richieste i suoni sono raccolti in pochi FOGLI (un file per famiglia: armi, colpi, motori,
# passaggi, radio), come i fogli di sprite della grafica: ogni pezzo sta a un suo posto nel foglio, con 60 ms di silenzio
# davanti (il decodificatore di qualche browser sposta tutto di 25-50 ms: si parte sempre dal silenzio, mai a metà di un
# colpo) e i cicli hanno 0,15 s di imbottitura periodica attorno (il punto di ripresa non scatta). Tutto mono 32 kHz,
# 80 kbps. Scrive src/audio/fogli/*.mp3 e src/audio/banca-dati.js (dove sta ogni pezzo, in secondi).
#
# uso: python3 -I strumenti/suoni-gioco.py CARTELLA_ORIGINALI
import sys, os, json, subprocess, numpy as np

SR = 32000
QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, '..', 'src', 'audio', 'fogli')
DATI = os.path.join(QUI, '..', 'src', 'audio', 'banca-dati.js')
PRIMA = 0.06       # s di silenzio davanti a ogni pezzo del foglio
DOPO = 0.04        # s di silenzio dietro
CODA = 0.15        # s di imbottitura periodica attorno ai cicli
TETTO = -1.0       # dBFS di picco massimo di ogni pezzo

# i file originali (numero Pixabay: autore, titolo come lo scrive Pixabay nel nome del file)
FONTI = {
  'mg':        'dragon-studio-machine-gun-sfx-631486.mp3',
  'continuo':  'ya_dmutro-continuous-automatic-gun-battle-sound-effect-439302.mp3',
  'aa':        'freesound_community-antiair-85147.mp3',
  'battaglia': 'imagne_impossible-weapon-ambience-world-war-ii-battlefield-01-153373.mp3',
  'spitfire':  'freesound_community-spitfire-close-1-34153.mp3',
  'radiale':   'designerschoice-aeromil-cu_ad4-skyraider-by_nicholas-judy_tdc-475640.mp3',
  'bomber':    'soundreality-bomber-222738.mp3',
  'radente':   'freesound_community-low-airplane-fly-by-90354.mp3',
  'sopra':     'freesound_community-war-planes-overhead-33188.mp3',
  'mayday':    'applehillstudios-military-radio-voice-mayday-mayday-543331.mp3',
  'radio':     'u_wxn5lzrjy3-military-radio-communication-222904.mp3',
  'allarme':   'freesound_community-military_alarm-6380.mp3',
  # le cinque registrazioni che il gioco non usava ancora (16/12: «usare tutti i 29 file»)
  'jeep':      'freesound_community-jeep-cj5-1965-final-19997.mp3',
  'cabina':    'freesound_community-airplane-sound-67522.mp3',
  'fuoco':     'freesound_community-ambientgunfire-24696.mp3',
  'elica':     'pwlpl-small-propeller-airplane-so-359217.mp3',
  'decollo':   'scottishperson-sound-effect-ww2-fighter-plane-takeoff-333260.mp3',
}

# I FOGLI. Ogni pezzo: (fonte, da, a, tipo, livello, opzioni)
#  tipo 'colpo'  : un suono singolo, livello = dBFS della finestra di 100 ms più forte
#  tipo 'colpi'  : il tratto da..a tagliato ai suoi attacchi in pezzi lunghi opzioni['lungo'] (le varianti di uno sparo)
#  tipo 'ciclo'  : un anello, livello = dBFS medio; opzioni['x'] = s di incrocio, ['piatto'] = toglie il Doppler
# Il livello allinea i pezzi della stessa famiglia; il volume vero lo decide il mixer (audio/gioco.js)
FOGLI = {
  'armi': {
    # gli spari delle .50 del giocatore: 13 colpi singoli ben staccati (11 al secondo), poi la coda che rimbomba
    'mg':      ('mg', 0.0, 1.10, 'colpi', -9.0, {'lungo': 0.16, 'max': 10}),
    'coda':    ('mg', 1.09, 3.30, 'colpo', -12.0, {'fine': 1.2}),
    # il ruggito delle sei mitragliatrici insieme mentre si tiene premuto (fuoco continuo fitto, un anello)
    'ruggito': ('continuo', 1.0, 5.6, 'ciclo', -18.0, {'x': 0.35}),
    # la contraerea leggera: i colpi di un cannoncino a raffica
    'aa':      ('aa', 0.0, 0.70, 'colpi', -9.0, {'lungo': 0.2, 'max': 6, 'salto': 6}),
    'aaCoda':  ('aa', 0.70, 2.95, 'colpo', -16.0, {'fine': 1.0}),
  },
  'colpi': {
    # boati di una battaglia vera: esplosioni medie e lontane (si sceglie a caso)
    'boato1': ('battaglia', 28.63, 31.4, 'colpo', -10.0, {'fine': 1.0}),
    'boato2': ('battaglia', 60.31, 63.0, 'colpo', -10.0, {'fine': 1.0}),
    'boato3': ('battaglia', 82.62, 85.3, 'colpo', -10.0, {'fine': 1.0}),
    'boato4': ('battaglia', 16.65, 19.3, 'colpo', -10.0, {'fine': 1.0}),
    'boato5': ('battaglia', 14.63, 17.0, 'colpo', -10.0, {'fine': 0.9}),
    'boato6': ('battaglia', 3.13, 5.6, 'colpo', -10.0, {'fine': 0.9}),
    # lo scoppio del flak (16/12: quello del trailer era un «whump» morbido preceduto da 1,6 s di brusio): quattro
    # scoppi veri con attacco netto (il picco arriva entro 15-45 ms) e un tonfo che decade in 0,1-0,5 s. Il colpo è a 0:
    # lo scoppio parte subito (cade 15-45 ms dopo il lampo, trascurabile). flak1 viene da 'fuoco' (ambientgunfire),
    # gli altri da 'battaglia'
    'flak1': ('fuoco', 47.474, 48.194, 'colpo', -10.0, {'fine': 0.43}),
    'flak2': ('battaglia', 74.46, 75.15, 'colpo', -10.0, {'fine': 0.55}),
    'flak3': ('battaglia', 33.946, 34.866, 'colpo', -10.0, {'fine': 0.4}),
    'flak4': ('battaglia', 77.834, 78.584, 'colpo', -10.0, {'fine': 0.45}),
  },
  'motori': {
    # Merlin (P-51D, e il P-38 che ha due V12 Allison): due anelli, giri bassi e alti, mescolati con la manetta
    'merlinBasso': ('spitfire', 27.8, 31.8, 'ciclo', -16.0, {'x': 0.5}),
    'merlinAlto':  ('spitfire', 11.0, 15.0, 'ciclo', -16.0, {'x': 0.5}),
    # radiale (P-47, F4U: R-2800; lo Skyraider ha un radiale Wright come loro)
    'radiale':     ('radiale', 4.4, 8.6, 'ciclo', -16.0, {'x': 0.5}),
    # il rombo dei quadrimotori (B-17): la registrazione è un passaggio, il Doppler si toglie (tono fermo)
    'quadrimotore': ('bomber', 1.6, 9.6, 'ciclo', -16.0, {'x': 0.6, 'piatto': True}),
  },
  'passaggi': {
    # aerei che passano vicini: colpo = il momento del passaggio (massimo dell'inviluppo lento)
    # (tagliati a 4 s prima del passaggio e 3-4 dopo: in memoria ogni secondo pesa 96 KB)
    'radente': ('radente', 3.3, 11.3, 'colpo', -10.0, {'fine': 1.5, 'inizio': 0.8, 'colpo': 'picco'}),
    'sopra1':  ('sopra', 0.0, 6.6, 'colpo', -10.0, {'fine': 1.2, 'inizio': 0.5, 'colpo': 'picco'}),
    'sopra2':  ('sopra', 9.4, 16.4, 'colpo', -10.0, {'fine': 1.2, 'inizio': 0.8, 'colpo': 'picco'}),
  },
  'radio': {
    # la scarica di statica prima di ogni riga radio: rumore a banda stretta senza il fischio che scivolava (1,2 → 2,6 kHz)
    # dello squelch del trailer. Resta una debole riga a circa 1,26 kHz (tra le tracce meno tonali della sorgente: le altre
    # finestre di 0,28 s sono uguali o peggiori); se un giorno si sente come «bip», si taglia un altro tratto o si abbassa
    'statica': ('radio', 0.625, 0.90, 'colpo', -14.0, {'inizio': 0.03, 'fine': 0.10}),
    'mayday':  ('mayday', 0.0, 2.06, 'colpo', -10.0, {'fine': 0.1}),
    'allarme': ('allarme', 2.5, 9.5, 'colpo', -14.0, {'fine': 1.5, 'inizio': 0.3}),
  },
  'ambienti': {
    # la jeep al minimo: l'anello segue il mezzo a terra in movimento più vicino (basi, colonne)
    'jeep':         ('jeep', 4.625, 7.66, 'ciclo', -16.0, {'x': 0.5}),
    # il rombo che si sente dentro l'abitacolo
    'cabina':       ('cabina', 34.0, 38.965, 'ciclo', -20.0, {'x': 0.4}),
    # sparatorie lontane, di sottofondo (il tratto 0-73 s dell'originale è fuoco vicino e va in saturazione)
    'fuocoLontano': ('fuoco', 96.3, 100.3, 'ciclo', -22.0, {'x': 0.6}),
    # un aereo piccolo lontano (tono fermo: il Doppler del passaggio sta fuori dal tratto)
    'elicaLontana': ('elica', 3.8, 8.05, 'ciclo', -22.0, {'x': 0.3, 'piatto': True}),
    # il decollo di un caccia dalle piste (8 s: rampa, plateau, discesa); il colpo è il massimo del rombo
    'decollo':      ('decollo', 1.1, 9.1, 'colpo', -10.0, {'inizio': 0.5, 'fine': 1.8, 'colpo': 'picco'}),
  },
}


def leggi(f, da, a):
  cmd = ['ffmpeg', '-v', 'error', '-ss', str(da), '-to', str(a), '-i', f, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-']
  return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, dtype=np.float32).astype(np.float64)


def db(v):
  return 20 * np.log10(v + 1e-12)


def piu_forte(x, ms):
  h = int(ms / 1000 * SR)
  if len(x) <= h: return db(np.sqrt(np.mean(x ** 2)))
  passo = max(1, h // 4)
  return max(db(np.sqrt(np.mean(x[i:i + h] ** 2))) for i in range(0, len(x) - h, passo))


def attacchi(x, salto=9.0):
  """gli istanti (s) in cui l'energia (finestre di 2,5 ms) sale di colpo"""
  h = int(0.0025 * SR); n = len(x) // h
  e = db(np.sqrt((x[:n * h].reshape(n, h) ** 2).mean(axis=1)))
  out = []
  for i in range(8, n):
    if e[i] - e[i - 8:i].mean() > salto and e[i] > e.max() - 30 and (not out or i - out[-1] > 20): out.append(i)
  return [i * h / SR for i in out]


def picco(x):
  h = int(0.2 * SR); n = len(x) // h
  e = np.sqrt((x[:n * h].reshape(n, h) ** 2).mean(axis=1))
  return (np.argmax(e) + 0.5) * h / SR


def appiattisci(x):
  """toglie il Doppler di un passaggio: segue la fondamentale (40-110 Hz) a finestre di 0,5 s e ricampiona il tratto
  con una velocità che cambia piano, così il tono resta fermo su quello mediano; poi toglie anche il crescere e il calare
  del volume (media su 1 s), così l'anello ha un rombo uguale dall'inizio alla fine"""
  W = SR // 2; passo = SR // 8; f0 = []; t = []
  for i in range(0, len(x) - W, passo):
    s = x[i:i + W] * np.hanning(W); S = np.abs(np.fft.rfft(s, 8 * W)); fr = np.fft.rfftfreq(8 * W, 1 / SR)
    m = (fr > 40) & (fr < 110); f0.append(fr[m][np.argmax(S[m])]); t.append((i + W / 2) / SR)
  f0 = np.array(f0); t = np.array(t)
  # liscia (mediana mobile, poi media)
  f0 = np.array([np.median(f0[max(0, k - 4):k + 5]) for k in range(len(f0))])
  f0 = np.convolve(np.pad(f0, 4, mode='edge'), np.ones(9) / 9, mode='valid')
  rif = np.median(f0)
  # per ogni campione dell'originale, dove cade nell'uscita: dove il tono era alto il tratto si allunga (tono più basso)
  g = np.interp(np.arange(len(x)) / SR, t, f0 / rif)
  tau = np.concatenate([[0.0], np.cumsum(g)[:-1]])
  y = np.interp(np.arange(int(tau[-1])), tau, x)
  # volume fermo: divide per l'inviluppo lento (finestre di 1 s, mediato)
  h = SR // 4; n = len(y) // h
  e = np.sqrt((y[:n * h].reshape(n, h) ** 2).mean(axis=1))
  e = np.convolve(np.pad(e, 2, mode='edge'), np.ones(5) / 5, mode='valid')
  inv = np.interp(np.arange(len(y)), (np.arange(n) + 0.5) * h, e)
  return y / np.maximum(inv, inv.max() * 0.05) * np.median(e)


def anello(x, x_s):
  X = int(x_s * SR); L = len(x) - X
  t = np.linspace(0, np.pi / 2, X)
  y = x[:L].copy()
  y[:X] = x[:X] * np.sin(t) + x[L:L + X] * np.cos(t)
  P = int(CODA * SR)
  return np.concatenate([y[-P:], y, y[:P]]), L / SR


def livella(x, obiettivo, ms):
  g = obiettivo - piu_forte(x, ms)
  pk = db(np.abs(x).max()) + g
  if pk > TETTO: g -= pk - TETTO
  return x * 10 ** (g / 20), g


def sfuma(y, inizio, fine):
  ni = int(inizio * SR); nf = int(fine * SR)
  y = y.copy()
  if ni: y[:ni] *= np.linspace(0, 1, ni)
  if nf: y[-nf:] *= np.linspace(1, 0, nf) ** 1.5
  return y


def scrivi_mp3(y, percorso):
  pcm = np.clip(y, -1, 1).astype(np.float32).tobytes()
  subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-',
                  '-c:a', 'libmp3lame', '-b:a', '80k', percorso], input=pcm, check=True)


def main():
  cartella = sys.argv[1]
  os.makedirs(USCITA, exist_ok=True)
  dati = {}; peso = 0
  for foglio, pezzi in FOGLI.items():
    nastro = []; pos = 0.0; voci = {}
    def metti(y):
      nonlocal pos
      p0 = pos + PRIMA
      nastro.append(np.zeros(int(PRIMA * SR))); nastro.append(y); nastro.append(np.zeros(int(DOPO * SR)))
      pos = p0 + len(y) / SR + DOPO
      return round(p0, 4)
    for nome, (fonte, da, a, tipo, liv, op) in pezzi.items():
      x = leggi(os.path.join(cartella, FONTI[fonte]), da, a); x = x - x.mean()
      if tipo == 'colpi':
        ist = attacchi(x, op.get('salto', 9.0))[:op.get('max', 99)]
        lungo = op['lungo']; varianti = []
        for k, t in enumerate(ist):
          # ogni pezzo finisce 3 ms prima dell'attacco del colpo dopo (sennò dentro ci sono due spari)
          fino = lungo if k + 1 >= len(ist) else min(lungo, ist[k + 1] - t - 0.003)
          i0 = max(0, int((t - 0.004) * SR)); y = x[i0:i0 + int((fino + 0.004) * SR)]
          y, g = livella(y, liv, 30)
          y = sfuma(y, 0.001, max(0.015, len(y) / SR * 0.3))
          varianti.append([metti(y), round(len(y) / SR, 4)])
        voci[nome] = {'varianti': varianti}
        print(f'{foglio}/{nome}: {len(varianti)} colpi agli istanti {[round(t, 3) for t in ist]}')
      elif tipo == 'ciclo':
        if op.get('piatto'): x = appiattisci(x)
        x, g = livella(x, liv, 2000)
        y, L = anello(x, op['x'])
        p0 = metti(y)
        voci[nome] = {'ciclo': [round(p0 + CODA, 4), round(p0 + CODA + L, 4)]}
        print(f'{foglio}/{nome}: anello di {L:.2f} s, guadagno {g:+.1f} dB')
      else:
        x, g = livella(x, liv, 100)
        y = sfuma(x, op.get('inizio', 0.003), op.get('fine', 0.3))
        c = op.get('colpo', 0.0)
        c = picco(x) if c == 'picco' else float(c)
        p0 = metti(y)
        voci[nome] = {'da': p0, 'durata': round(len(y) / SR, 4), 'colpo': round(c, 3)}
        print(f'{foglio}/{nome}: {len(y) / SR:.2f} s, colpo a {c:.2f} s, guadagno {g:+.1f} dB')
    y = np.concatenate(nastro)
    p = os.path.join(USCITA, foglio + '.mp3')
    scrivi_mp3(y, p)
    peso += os.path.getsize(p)
    dati[foglio] = {'file': foglio + '.mp3', 'durata': round(len(y) / SR, 3), 'voci': voci}
    print(f'== {foglio}.mp3 {len(y) / SR:.1f} s, {os.path.getsize(p) // 1024} KB')
  print(f'totale {peso // 1024} KB')
  testo = json.dumps(dati, separators=(',', ':'))
  righe = ['// GENERATO da strumenti/suoni-gioco.py: non modificare a mano.',
           '// La banca dei suoni registrati del gioco (Pixabay, vedi CREDITS.md): per ogni foglio (src/audio/fogli/*.mp3) dove',
           '// sta ogni pezzo, in secondi dall\'inizio del file. varianti: [inizio, durata] di ogni colpo; ciclo: [inizio, fine]',
           '// dell\'anello; da/durata/colpo: un suono singolo e l\'istante del colpo (o del passaggio) dentro di lui.',
           'export const BANCA = ' + testo + ';', '']
  with open(DATI, 'w') as f: f.write('\n'.join(righe))


main()
