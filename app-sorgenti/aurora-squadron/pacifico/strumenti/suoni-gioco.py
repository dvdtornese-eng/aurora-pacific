# Prepara la banca dei suoni registrati del GIOCO (15/12, «spari ed effetti fanno pena»: prompt approvato da Davide).
#
# (23/12) Solo registrazioni che si possono ripubblicare, già nel repository (che è pubblico): quelle CC0 del gioco Godot
# (godot/audio/suoni, origini nel suo RISORSE.json), quelle CC0 di Freesound del trailer (src/apertura/suoni) e una voce
# sintetica Qwen3-TTS (Apache 2.0). Prima erano suoni Pixabay, che vietano di distribuire i file da soli.
#
# Per non fare trenta richieste i suoni sono raccolti in pochi FOGLI (un file per famiglia: armi, colpi, motori,
# passaggi, radio), come i fogli di sprite della grafica: ogni pezzo sta a un suo posto nel foglio, con 60 ms di silenzio
# davanti (il decodificatore di qualche browser sposta tutto di 25-50 ms: si parte sempre dal silenzio, mai a metà di un
# colpo) e i cicli hanno 0,15 s di imbottitura periodica attorno (il punto di ripresa non scatta). Tutto mono 32 kHz,
# 80 kbps. Scrive src/audio/fogli/*.mp3 e src/audio/banca-dati.js (dove sta ogni pezzo, in secondi).
#
# uso: python3 -I strumenti/suoni-gioco.py
import sys, os, json, subprocess, numpy as np

SR = 32000
QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.abspath(os.path.join(QUI, '..', '..', '..', '..'))
USCITA = os.path.join(QUI, '..', 'src', 'audio', 'fogli')
DATI = os.path.join(QUI, '..', 'src', 'audio', 'banca-dati.js')
PRIMA = 0.06       # s di silenzio davanti a ogni pezzo del foglio
DOPO = 0.04        # s di silenzio dietro
CODA = 0.15        # s di imbottitura periodica attorno ai cicli
TETTO = -1.0       # dBFS di picco massimo di ogni pezzo

# le fonti, percorsi dalla radice del repository; 'filtro' è un filtro audio di ffmpeg. Le controlla strumenti/controlla-licenze.mjs
G = 'godot/audio/suoni/'
T = 'app-sorgenti/aurora-squadron/pacifico/src/apertura/suoni/'
FONTI = {
  'mg':        G + 'mg50_mia.ogg',
  'mg_coda':   G + 'mg50_coda.ogg',
  'continuo':  G + 'mg50.ogg',
  'aa':        G + 'cannone20.ogg',
  'aa_coda':   G + 'cannone20_coda.ogg',
  'boato_a':   T + 'boato.mp3',
  'boato_b':   G + 'lontana1.ogg',
  'boato_c':   G + 'lontana2.ogg',
  'boato_d':   T + 'esplosione1.mp3',
  'boato_e':   T + 'esplosione2.mp3',
  'boato_f':   G + 'esplosione1.ogg',
  'flak1':     G + 'flak1.ogg',
  'flak2':     G + 'flak2.ogg',
  'flak3':     G + 'flak3.ogg',
  'flak4':     G + 'flak4.ogg',
  'linea_b':   G + 'motore_linea_basso.ogg',
  'linea_a':   G + 'motore_linea_alto.ogg',
  'radiale':   G + 'motore_radiale_crociera.ogg',
  'bomber':    G + 'motore_quadrimotore_alto.ogg',
  'radente':   T + 'passaggio1.mp3',
  'sopra_a':   T + 'passaggio2.mp3',
  'sopra_b':   T + 'passaggio3.mp3',
  'statica':   G + 'fruscio.ogg',
  'mayday':    {'file': 'godot/personaggi/voci/en/op3-m1_radio_aiuto_2.ogg', 'filtro': 'highpass=f=350,lowpass=f=2800,acompressor=threshold=-18dB:ratio=4'},
  'allarme':   G + 'sirena.ogg',
  'jeep':      {'file': G + 'sala_macchine.ogg', 'filtro': 'asetrate=%d*1.15,aresample=%d'},
  'cabina':    G + 'cabina.ogg',
  'fuoco':     T + 'sbarramento.mp3',
  'elica':     {'file': G + 'motore_radiale_basso.ogg', 'filtro': 'lowpass=f=1400'},
  'decollo':   T + 'giri.mp3',
}

# I FOGLI. Ogni pezzo: (fonte, da, a, tipo, livello, opzioni)
#  tipo 'colpo'  : un suono singolo, livello = dBFS della finestra di 100 ms più forte
#  tipo 'colpi'  : il tratto da..a tagliato ai suoi attacchi in pezzi lunghi opzioni['lungo'] (le varianti di uno sparo)
#  tipo 'ciclo'  : un anello, livello = dBFS medio; opzioni['x'] = s di incrocio, ['piatto'] = toglie il Doppler
# Il livello allinea i pezzi della stessa famiglia; il volume vero lo decide il mixer (audio/gioco.js)
FOGLI = {
  'armi': {
    # gli spari delle .50 del giocatore: colpi singoli presi dalla raffica, poi la coda che rimbomba
    'mg':      ('mg', 0.0, 2.0, 'colpi', -9.0, {'lungo': 0.11, 'max': 10, 'salto': 4}),
    'coda':    ('mg_coda', 0.0, 0.78, 'colpo', -12.0, {'fine': 0.5}),
    # il ruggito delle mitragliatrici insieme mentre si tiene premuto (un anello)
    'ruggito': ('continuo', 0.05, 1.98, 'ciclo', -18.0, {'x': 0.3}),
    # la contraerea leggera: i colpi di un cannoncino a raffica
    'aa':      ('aa', 0.0, 2.0, 'colpi', -9.0, {'lungo': 0.2, 'max': 6, 'salto': 4}),
    'aaCoda':  ('aa_coda', 0.0, 0.83, 'colpo', -16.0, {'fine': 0.5}),
  },
  'colpi': {
    # esplosioni medie e lontane (si sceglie a caso)
    'boato1': ('boato_a', 0.0, 2.8, 'colpo', -10.0, {'fine': 1.0}),
    'boato2': ('boato_b', 0.0, 2.7, 'colpo', -10.0, {'fine': 1.0}),
    'boato3': ('boato_c', 0.0, 2.7, 'colpo', -10.0, {'fine': 1.0}),
    'boato4': ('boato_d', 0.0, 2.65, 'colpo', -10.0, {'fine': 1.0}),
    'boato5': ('boato_e', 0.0, 2.4, 'colpo', -10.0, {'fine': 0.9}),
    'boato6': ('boato_f', 0.0, 2.5, 'colpo', -10.0, {'fine': 0.9}),
    # lo scoppio del flak: attacco netto e tonfo che decade
    'flak1': ('flak1', 0.0, 0.8, 'colpo', -10.0, {'fine': 0.43}),
    'flak2': ('flak2', 0.0, 0.8, 'colpo', -10.0, {'fine': 0.5}),
    'flak3': ('flak3', 0.0, 0.92, 'colpo', -10.0, {'fine': 0.4}),
    'flak4': ('flak4', 0.0, 0.8, 'colpo', -10.0, {'fine': 0.45}),
  },
  'motori': {
    # motori in linea (P-51D, P-38): due anelli, giri bassi e alti, mescolati con la manetta
    'merlinBasso': ('linea_b', 0.2, 4.2, 'ciclo', -16.0, {'x': 0.5}),
    'merlinAlto':  ('linea_a', 0.2, 4.2, 'ciclo', -16.0, {'x': 0.5}),
    'radiale':     ('radiale', 0.0, 4.5, 'ciclo', -16.0, {'x': 0.5}),
    'quadrimotore': ('bomber', 0.0, 5.3, 'ciclo', -16.0, {'x': 0.6}),
  },
  'passaggi': {
    # aerei che passano vicini: colpo = il momento del passaggio (massimo dell'inviluppo lento)
    'radente': ('radente', 0.0, 8.0, 'colpo', -10.0, {'fine': 1.5, 'inizio': 0.5, 'colpo': 'picco'}),
    'sopra1':  ('sopra_a', 2.0, 8.6, 'colpo', -10.0, {'fine': 1.2, 'inizio': 0.5, 'colpo': 3.2}),
    'sopra2':  ('sopra_b', 1.0, 8.0, 'colpo', -10.0, {'fine': 1.5, 'inizio': 0.8, 'colpo': 3.5}),
  },
  'radio': {
    'statica': ('statica', 0.5, 0.78, 'colpo', -14.0, {'inizio': 0.03, 'fine': 0.10}),
    'mayday':  ('mayday', 0.0, 4.0, 'colpo', -10.0, {'fine': 0.1}),
    'allarme': ('allarme', 0.0, 6.2, 'colpo', -14.0, {'fine': 1.5, 'inizio': 0.3}),
  },
  'ambienti': {
    # un motore al minimo (sala macchine, accelerata): segue il mezzo a terra in movimento più vicino
    'jeep':         ('jeep', 0.2, 3.0, 'ciclo', -16.0, {'x': 0.4}),
    'cabina':       ('cabina', 0.0, 4.5, 'ciclo', -20.0, {'x': 0.4}),
    'fuocoLontano': ('fuoco', 1.0, 5.0, 'ciclo', -22.0, {'x': 0.6}),
    'elicaLontana': ('elica', 0.0, 2.88, 'ciclo', -22.0, {'x': 0.3}),
    # il decollo di un caccia dalle piste: il colpo è il massimo del rombo
    'decollo':      ('decollo', 0.0, 6.66, 'colpo', -10.0, {'inizio': 0.5, 'fine': 1.8, 'colpo': 'picco'}),
  },
}


def leggi(f, da, a):
  filtro = f.get('filtro') if isinstance(f, dict) else None
  via = os.path.join(RADICE, f['file'] if isinstance(f, dict) else f)
  cmd = ['ffmpeg', '-v', 'error', '-i', via, '-ac', '1']
  if filtro: cmd += ['-af', filtro.replace('%d', str(SR))]
  cmd += ['-ar', str(SR), '-ss', str(da), '-to', str(a), '-f', 'f32le', '-']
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
      x = leggi(FONTI[fonte], da, a); x = x - x.mean()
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
           '// La banca dei suoni registrati del gioco (CC0 e Apache 2.0, vedi CREDITS.md): per ogni foglio (src/audio/fogli/*.mp3) dove',
           '// sta ogni pezzo, in secondi dall\'inizio del file. varianti: [inizio, durata] di ogni colpo; ciclo: [inizio, fine]',
           '// dell\'anello; da/durata/colpo: un suono singolo e l\'istante del colpo (o del passaggio) dentro di lui.',
           'export const BANCA = ' + testo + ';', '']
  with open(DATI, 'w') as f: f.write('\n'.join(righe))


main()
