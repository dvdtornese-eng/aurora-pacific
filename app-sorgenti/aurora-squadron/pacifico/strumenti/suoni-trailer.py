# Prepara i suoni registrati del trailer d'apertura (giro 3, 10/12).
#
# Le registrazioni vengono da Freesound, tutte CC0 (dominio pubblico, uso commerciale libero): l'elenco con autore e
# numero sta qui sotto in TAGLI e in CREDITS.md. Gli originali NON stanno nel repository (34 MB): si scaricano
# dalla pagina https://freesound.org/s/<numero>/ e si mettono in CARTELLA/<numero>/hq.mp3.
#
# Per ogni taglio: un pezzo dell'originale, mono 32 kHz, livello allineato (sonorità dei 400 ms più forti a -14 dBFS,
# picco al massimo -1 dBFS), dissolvenze, e per i suoni a ciclo un incrocio che fa combaciare fine e inizio
# (il ciclo è periodico: si aggiungono 0.15 s di coda prima e di testa dopo, così il punto di ripresa non scatta
# nemmeno se il browser sposta l'inizio di qualche millisecondo). Scrive src/apertura/suoni/*.mp3 e
# src/apertura/campioni-dati.js (durate, punti del ciclo, istante del colpo dentro al file).
#
# uso: python3 -I strumenti/suoni-trailer.py CARTELLA_ORIGINALI
import sys, os, json, subprocess, numpy as np

SR = 32000
QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, '..', 'src', 'apertura', 'suoni')
DATI = os.path.join(QUI, '..', 'src', 'apertura', 'campioni-dati.js')
CODA = 0.15          # s di imbottitura periodica attorno ai cicli
OBIETTIVO = -14.0    # dBFS della finestra di 400 ms più forte
TETTO = -1.0         # dBFS di picco massimo

# nome: (numero Freesound, autore, titolo, da, a, tipo, opzioni)
#  tipo 'ciclo': da..a contiene il ciclo + l'incrocio (opzione x, s)
#  tipo 'colpo': suono singolo; colpo = 'attacco' (salto d'energia più grande), 'picco' (massimo dell'inviluppo
#  lento, per i passaggi) o un numero in secondi dall'inizio del taglio
TAGLI = {
  # cicli
  'merlin':      ('276597', 'squashy555', 'merlin engine', 40.0, 46.6, 'ciclo', {'x': 0.6}),
  'abitacolo':   ('479495', 'craigsmith', 'R02-20 Inside a Cockpit', 3.0, 9.6, 'ciclo', {'x': 0.6}),
  'vento':       ('481141', 'craigsmith', 'R22-11 Blustery Wind Loop', 30.0, 36.6, 'ciclo', {'x': 0.6}),
  'mare':        ('438819', 'craigsmith', 'G53-09 Steady Ocean Waves', 31.0, 39.6, 'ciclo', {'x': 0.6}),
  'fuoco':       ('675765', 'craigsmith', 'S22-07 Heavy fire crackle', 2.0, 8.5, 'ciclo', {'x': 0.5}),
  'sbarramento': ('486024', 'craigsmith', 'R12-19 Intense Artillery Fire', 16.0, 24.6, 'ciclo', {'x': 0.6}),
  # passaggi e motore
  'passaggio1':  ('437786', 'craigsmith', 'G04-20 P-51 Mustang Passes 3 Times', 4.6, 13.4, 'colpo', {'colpo': 'picco', 'fine': 1.2}),
  'passaggio2':  ('437796', 'craigsmith', 'G04-29 WWII Fighter By with Whoosh', 5.0, 14.8, 'colpo', {'colpo': 'picco', 'fine': 1.5}),
  'passaggio3':  ('160241', 'beerbelly38', 'Spitfire fly by 1', 13.5, 24.5, 'colpo', {'colpo': 'picco', 'fine': 1.8, 'inizio': 1.0}),
  'picchiata':   ('437781', 'craigsmith', 'G04-17 Fighter Dives with Whine', 1.2, 10.0, 'colpo', {'colpo': 0.0, 'fine': 1.2, 'inizio': 0.3}),
  'tossisce':    ('675745', 'craigsmith', 'S27-26 Small fighter prop motor sputters', 0.3, 8.4, 'colpo', {'colpo': 0.0, 'fine': 0.8, 'inizio': 0.05}),
  'giri':        ('437792', 'craigsmith', 'G04-25 WWII Fighter Revs Engine', 21.0, 27.6, 'colpo', {'colpo': 'attacco', 'fine': 1.0, 'inizio': 0.2}),
  # armi e colpi
  'raffica':     ('183656', 'qubodup', '50 Caliber MG', 31.50, 33.05, 'colpo', {'colpo': 'attacco', 'fine': 0.25}),
  'raffica2':    ('486053', 'craigsmith', 'R30-43 Rapid-Fire Machine Gun', 33.04, 34.35, 'colpo', {'colpo': 'attacco', 'fine': 0.3}),
  'raffica3':    ('486053', 'craigsmith', 'R30-43 Rapid-Fire Machine Gun', 12.76, 13.85, 'colpo', {'colpo': 'attacco', 'fine': 0.3}),
  'cannoncino':  ('854186', 'qubodup', 'Autocannon Three Shot Burst', 0.0, 1.7, 'colpo', {'colpo': 'attacco', 'fine': 0.4}),
  'impatti':     ('675944', 'craigsmith', 'S20-47 50 cal Browning bullet impacts', 2.4, 4.3, 'colpo', {'colpo': 'attacco', 'fine': 0.3}),
  'flak1':       ('483296', 'craigsmith', 'R30-12 Large Gun Shells Fly By and Explode', 6.10, 9.10, 'colpo', {'colpo': 1.64, 'fine': 0.8}),
  'flak2':       ('483296', 'craigsmith', 'R30-12 Large Gun Shells Fly By and Explode', 10.55, 13.45, 'colpo', {'colpo': 1.69, 'fine': 0.8}),
  'esplosione1': ('486018', 'craigsmith', 'R12-02 Large Explosions', 0.40, 3.70, 'colpo', {'colpo': 'attacco', 'fine': 1.2}),
  'esplosione2': ('486018', 'craigsmith', 'R12-02 Large Explosions', 16.12, 19.70, 'colpo', {'colpo': 'attacco', 'fine': 1.2}),
  'boato':       ('438538', 'craigsmith', 'G33-32 Distant Bomb Explosion', 25.60, 31.20, 'colpo', {'colpo': 'attacco', 'fine': 2.0}),
  'tuffo':       ('482852', 'craigsmith', 'R23-15 Several Water Splashes', 7.30, 9.60, 'colpo', {'colpo': 'attacco', 'fine': 0.5}),
  'sirena':      ('675782', 'craigsmith', 'S29-08 Navy ship classic danger whistle siren', 3.0, 9.5, 'colpo', {'colpo': 0.0, 'fine': 1.5, 'inizio': 0.4}),
}


def leggi(f, da, a):
  cmd = ['ffmpeg', '-v', 'error', '-ss', str(da), '-to', str(a), '-i', f, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-']
  return np.frombuffer(subprocess.run(cmd, capture_output=True, check=True).stdout, dtype=np.float32).astype(np.float64)


def rms_db(x):
  return 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


def livello(x):
  """sonorità: la finestra di 400 ms più forte"""
  h = int(0.4 * SR)
  if len(x) <= h: return rms_db(x)
  passo = int(0.05 * SR)
  return max(rms_db(x[i:i + h]) for i in range(0, len(x) - h, passo))


def inviluppo(x, ms):
  h = max(1, int(ms / 1000 * SR))
  n = len(x) // h
  return np.sqrt((x[:n * h].reshape(n, h) ** 2).mean(axis=1) + 1e-12), h


def trova_colpo(x, modo):
  if isinstance(modo, (int, float)): return float(modo)
  if modo == 'picco':
    e, h = inviluppo(x, 200)
    return (np.argmax(e) + 0.5) * h / SR
  # attacco: il salto di energia più grande (10 ms contro i 40 ms prima) nel primo 70% del taglio
  e, h = inviluppo(x, 10)
  d = 20 * np.log10(e)
  salto = np.array([d[i] - d[max(0, i - 4):i].mean() if i >= 1 else 0 for i in range(len(d))])
  salto[int(len(d) * 0.7):] = -99
  forte = d > d.max() - 18
  salto[~forte] = -99
  return np.argmax(salto) * h / SR


def ciclo(x, x_s):
  X = int(x_s * SR); L = len(x) - X
  t = np.linspace(0, np.pi / 2, X)
  y = x[:L].copy()
  y[:X] = x[:X] * np.sin(t) + x[L:L + X] * np.cos(t)
  P = int(CODA * SR)
  return np.concatenate([y[-P:], y, y[:P]]), L / SR


def scrivi_mp3(y, percorso):
  pcm = np.clip(y, -1, 1).astype(np.float32).tobytes()
  subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-',
                  '-c:a', 'libmp3lame', '-b:a', '56k', percorso], input=pcm, check=True)


def main():
  cartella = sys.argv[1]
  os.makedirs(USCITA, exist_ok=True)
  dati = {}
  peso = 0
  for nome, (num, autore, titolo, da, a, tipo, op) in TAGLI.items():
    x = leggi(os.path.join(cartella, num, 'hq.mp3'), da, a)
    x = x - x.mean()
    g = OBIETTIVO - livello(x)
    picco = 20 * np.log10(np.abs(x).max() + 1e-12) + g
    if picco > TETTO: g -= picco - TETTO
    x = x * 10 ** (g / 20)
    voce = {'file': nome + '.mp3', 'fonte': num}
    if tipo == 'ciclo':
      y, L = ciclo(x, op['x'])
      voce.update(ciclo=[round(CODA, 4), round(CODA + L, 4)])
    else:
      y = x.copy()
      ni = int(op.get('inizio', 0.005) * SR); nf = int(op.get('fine', 0.3) * SR)
      if ni: y[:ni] *= np.linspace(0, 1, ni)
      if nf: y[-nf:] *= np.linspace(1, 0, nf) ** 1.5
      voce.update(colpo=round(trova_colpo(x, op.get('colpo', 'attacco')), 3))
    voce['durata'] = round(len(y) / SR, 3)
    p = os.path.join(USCITA, nome + '.mp3')
    scrivi_mp3(y, p)
    peso += os.path.getsize(p)
    dati[nome] = voce
    print(f"{nome:12s} {num:7s} {voce['durata']:6.2f}s  guadagno {g:+5.1f} dB  " +
          (f"ciclo {voce['ciclo']}" if tipo == 'ciclo' else f"colpo a {voce['colpo']:.3f}s") +
          f"  {os.path.getsize(p) // 1024} KB")
  print(f'totale {peso // 1024} KB')
  righe = ['// GENERATO da strumenti/suoni-trailer.py: non modificare a mano.',
           '// Suoni registrati del trailer (Freesound, tutti CC0): durata, ciclo [inizio, fine] in s, colpo = istante',
           '// del colpo dentro al file (attacco dello sparo o dello scoppio, massimo di un passaggio).',
           'export const CAMPIONI = ' + json.dumps(dati, indent=1).replace('"file"', 'file').replace('"fonte"', 'fonte')
           .replace('"ciclo"', 'ciclo').replace('"colpo"', 'colpo').replace('"durata"', 'durata') + ';', '']
  with open(DATI, 'w') as f: f.write('\n'.join(righe))


main()
