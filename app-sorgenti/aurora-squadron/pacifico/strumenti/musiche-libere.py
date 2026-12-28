# Prepara la musica di volo e quella del trailer dai brani di Kevin MacLeod già tagliati ad anello per il gioco Godot
# (godot/audio/suoni/musica_*.ogg, CC BY 4.0, crediti in CREDITS.md). (23/12) Prima c'erano brani Pixabay, che vietano di
# distribuire i file da soli: in un repository pubblico non possono stare. I brani del menu (At Launch, Americana,
# Thaxted) restano solo del menu, come aveva chiesto Davide.
# uso: python3 -I strumenti/musiche-libere.py
import os, subprocess, numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.abspath(os.path.join(QUI, '..', '..', '..', '..'))
FONTI = os.path.join(RADICE, 'godot', 'audio', 'suoni')
USCITA = os.path.join(QUI, '..', 'src', 'musica')
SR = 44100
LUFS = -15.4          # lo stesso volume percepito dei brani di prima
# nome del file qui: (anello di partenza, quante volte di seguito)
VOLO = {
  'kevin-macleod-five-armies': ('musica_ingaggio', 3),
  'kevin-macleod-exciting-trailer': ('musica_ingaggio2', 4),
  'kevin-macleod-the-escalation': ('musica_tensione', 4),
  'kevin-macleod-heroic-age': ('musica_menu', 3),
}


def leggi(nome):
  r = subprocess.run(['ffmpeg', '-v', 'error', '-i', os.path.join(FONTI, nome + '.ogg'), '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True)
  return np.frombuffer(r.stdout, dtype=np.float32).reshape(-1, 2).astype(np.float64)


def lufs(y):
  r = subprocess.run(['ffmpeg', '-nostats', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-af', 'ebur128', '-f', 'null', '-'],
                     input=y.astype(np.float32).tobytes(), capture_output=True, check=True)
  return float([l for l in r.stderr.decode().split('\n') if l.strip().startswith('I:')][-1].split()[1])


def scrivi(y, nome):
  g = 10 ** ((LUFS - lufs(y)) / 20)
  pcm = (y * g).astype(np.float32).tobytes()
  via = os.path.join(USCITA, nome + '.mp3')
  subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-af', 'alimiter=limit=0.89:level=false',
                  '-map_metadata', '-1', '-c:a', 'libmp3lame', '-b:a', '96k', via], input=pcm, check=True)
  print(f'{nome}: {len(y) / SR:.1f} s, {os.path.getsize(via) // 1024} KB')


def sfuma(y, inizio, fine):
  y = y.copy(); a, b = int(inizio * SR), int(fine * SR)
  if a: y[:a] *= np.linspace(0, 1, a)[:, None]
  if b: y[-b:] *= np.linspace(1, 0, b)[:, None]
  return y


for nome, (anello, volte) in VOLO.items():
  scrivi(sfuma(np.tile(leggi(anello), (volte, 1)), 0.01, 2.5), nome)

# Il trailer (apertura/copione.js): 38,3 s, attacco calmo, poi il brano pieno, e un colpo forte a 32,57 s dove entra il
# titolo. Sono due tagli dello stesso «Five Armies»: la parte calma e quella piena, fatta partire dal punto che porta il
# suo colpo più forte proprio lì.
DURATA, PIENO, COLPO, INCROCIO = 38.3, 9.3, 32.57, 0.6
calmo, pieno = leggi('musica_respiro'), leggi('musica_ingaggio')
h = SR // 100
e = np.sqrt((pieno[:len(pieno) // h * h].reshape(-1, h * 2) ** 2).mean(axis=1) + 1e-12)
db = 20 * np.log10(e)
salto = np.array([db[i] - db[max(0, i - 8):i].mean() if i >= 8 else 0 for i in range(len(db))])
salto[db < db.max() - 8] = 0
colpo = int(np.argmax(salto)) * h / SR
inizio = (colpo - (COLPO - PIENO)) % (len(pieno) / SR)
corpo = np.tile(pieno, (3, 1))[int((inizio - INCROCIO) % (len(pieno) / SR) * SR):][:int((DURATA - PIENO + INCROCIO) * SR)]
testa = np.tile(calmo, (2, 1))[:int(PIENO * SR)]
X = int(INCROCIO * SR); t = np.linspace(0, np.pi / 2, X)[:, None]
misto = testa[-X:] * np.cos(t) + corpo[:X] * np.sin(t)
y = np.concatenate([testa[:-X], misto, corpo[X:]])
print(f'trailer: colpo del brano a {colpo:.2f} s, parte piena da {inizio:.2f} s')
scrivi(sfuma(y, 0.05, 1.8), 'apertura-macleod')
