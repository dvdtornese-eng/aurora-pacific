# Le voci radio del trailer d'apertura (giro 5, 10/12): quattro battute in inglese dei piloti dei P-51.
#
# Davide (10/12, scheda): «Voce libera Kokoro (Apache 2.0)». Le voci sono sintetizzate con Kokoro-82M
# (https://huggingface.co/hexgrad/Kokoro-82M, pesi Apache 2.0, uso commerciale libero; riga in CREDITS.md), poi
# passate per una «radio del 1942»: banda stretta 400-2900 Hz, presenza a 1,7 kHz, compressione forte, un filo di
# saturazione, fruscio di fondo, il clic dello squelch all'inizio e lo sbuffo di rumore quando si lascia il tasto.
# Scrive src/apertura/suoni/voce*.mp3 (mono 32 kHz) e src/apertura/voci-dati.js (durata, istante in cui la voce
# comincia dentro al file, testo). Rifarle dà lo stesso risultato solo con la stessa versione di Kokoro.
#
# Serve un Python 3.12 (kokoro chiede numpy 1.26, che per il 3.13 non c'è) con: torch (CPU), kokoro, soundfile e il
# modello inglese di spaCy (en_core_web_sm, si trova anche su huggingface.co/spacy). Il modello di Kokoro si scarica
# da solo da Hugging Face al primo uso. ffmpeg nel PATH.
#
# uso: python -I strumenti/voci-trailer.py
import os, json, subprocess, tempfile
import numpy as np
import soundfile as sf

SR = 32000
QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, '..', 'src', 'apertura', 'suoni')
DATI = os.path.join(QUI, '..', 'src', 'apertura', 'voci-dati.js')
CLIC = 0.09          # s di squelch prima che la voce cominci
CODA = 0.24          # s di rumore quando si lascia il tasto
TETTO = -1.0         # dBFS di picco

# nome: (voce di Kokoro, velocità, testo). Il capo (am_michael) e il gregario (am_fenrir); dove cadono nel trailer
# lo dice copione.js (TRAILER.suoni)
BATTUTE = {
  'voce1': ('am_michael', 1.1, "Bandits, eleven o'clock high, out of the sun!"),
  'voce2': ('am_fenrir', 1.12, 'Break, break! Here they come!'),
  'voce3': ('am_fenrir', 1.12, "Got him! He's going down!"),
  'voce4': ('am_michael', 1.08, 'Enemy carrier, dead ahead. All Mustangs, follow me down!'),
}


def sintetizza(pipe, voce, velocita, testo):
  pezzi = [a for _, _, a in pipe(testo, voice=voce, speed=velocita)]
  a = np.concatenate([p.numpy() for p in pezzi]).astype(np.float32)
  # via i silenzi in testa e in coda (sotto -45 dB)
  soglia = 10 ** (-45 / 20) * np.max(np.abs(a))
  dove = np.nonzero(np.abs(a) > soglia)[0]
  return a[max(0, dove[0] - 240):dove[-1] + 480]


def radio(wav_in, wav_out, durata):
  # la voce ritardata del clic, il rumore lungo quanto il file: fruscio basso, clic all'inizio, sbuffo alla fine
  fine = durata
  rumore = (f"anoisesrc=d={fine:.3f}:c=pink:r={SR}:a=0.6:seed=7,highpass=f=500,lowpass=f=3600,"
            f"volume='0.018+0.30*between(t,0,0.035)+0.10*between(t,0.035,{CLIC:.3f})+0.22*between(t,{fine - CODA + 0.04:.3f},{fine:.3f})':eval=frame[n]")
  voce = (f"[0:a]aresample={SR},adelay={int(CLIC * 1000)},apad=whole_dur={fine:.3f},"
          "highpass=f=400,highpass=f=400,lowpass=f=2900,lowpass=f=2900,equalizer=f=1700:t=q:w=1.2:g=5,"
          "acompressor=threshold=0.08:ratio=6:attack=3:release=60:makeup=4,"
          "asoftclip=type=atan:threshold=0.7[v]")
  subprocess.run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', wav_in, '-filter_complex',
                  f"{voce};{rumore};[v][n]amix=inputs=2:normalize=0,atrim=0:{fine:.3f}[o]", '-map', '[o]', '-ac', '1',
                  '-ar', str(SR), wav_out], check=True)


def main():
  from kokoro import KPipeline
  pipe = KPipeline(lang_code='a', repo_id='hexgrad/Kokoro-82M')
  dati = {}
  with tempfile.TemporaryDirectory() as tmp:
    for nome, (voce, velocita, testo) in BATTUTE.items():
      a = sintetizza(pipe, voce, velocita, testo)
      grezzo = os.path.join(tmp, nome + '-grezzo.wav'); sf.write(grezzo, a, 24000)
      durata = CLIC + len(a) / 24000 + CODA
      filtrato = os.path.join(tmp, nome + '.wav'); radio(grezzo, filtrato, durata)
      b, _ = sf.read(filtrato, dtype='float32')
      b *= 10 ** (TETTO / 20) / max(1e-6, np.max(np.abs(b)))
      n = int(0.02 * SR); b[-n:] *= np.linspace(1, 0, n)          # niente clic all'ultimo campione
      sf.write(filtrato, b, SR)
      mp3 = os.path.join(USCITA, nome + '.mp3')
      subprocess.run(['ffmpeg', '-y', '-hide_banner', '-loglevel', 'error', '-i', filtrato, '-ac', '1', '-ar', str(SR),
                      '-b:a', '48k', mp3], check=True)
      dati[nome] = {'file': nome + '.mp3', 'voce': voce, 'testo': testo, 'colpo': CLIC, 'durata': round(len(b) / SR, 3)}
      print(nome, voce, f'{len(b) / SR:.2f} s', os.path.getsize(mp3), 'byte')
  with open(DATI, 'w') as f:
    f.write('// GENERATO da strumenti/voci-trailer.py: non modificare a mano.\n')
    f.write('// Le voci radio del trailer (Kokoro-82M, Apache 2.0): colpo = dove comincia a parlare dentro al file (s),\n')
    f.write('// dopo il clic dello squelch.\n')
    f.write('export const VOCI = ' + json.dumps(dati, indent=1, ensure_ascii=False) + ';\n')


if __name__ == '__main__':
  main()
