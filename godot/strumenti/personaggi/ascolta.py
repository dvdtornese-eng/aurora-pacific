# Fa riascoltare le voci inglesi a un programma che non sa che cosa dovevano dire: se non capisce una battuta, spesso non la
# capirebbe neanche chi gioca. Non sostituisce l'orecchio di una persona: non giudica tono, accento e recitazione.
#   pip install pocketsphinx (BSD, porta con sé il modello inglese); serve ffmpeg
#   python -I ascolta.py [chiave ...]          esce con 1 se una battuta è capita per meno di un terzo
import difflib, json, pathlib, re, subprocess, sys
from pocketsphinx import Decoder

VOCI = pathlib.Path(__file__).resolve().parents[2] / 'personaggi/voci'
POCO = 1 / 3
d = Decoder(samprate=16000, loglevel='FATAL')
parole = capite = 0
male = []
for chiave, b in json.loads((VOCI / 'battute.json').read_text())['battute'].items():
    if sys.argv[1:] and chiave not in sys.argv[1:]: continue
    pcm = subprocess.run(['ffmpeg', '-v', 'error', '-i', VOCI / f'en/{chiave}.ogg', '-ar', '16000', '-ac', '1', '-f', 's16le', '-'],
                         check=True, capture_output=True).stdout
    d.start_utt(); d.process_raw(pcm, full_utt=True); d.end_utt()
    sentite = (d.hyp().hypstr if d.hyp() else '').lower().split()
    scritte = re.sub(r"[^a-z' ]", ' ', ' '.join(f['en'] for f in b['frasi']).lower().replace('-', ' ')).split()
    giuste = sum(m.size for m in difflib.SequenceMatcher(None, scritte, sentite, autojunk=False).get_matching_blocks())
    parole += len(scritte); capite += giuste
    if giuste < len(scritte) * POCO: male.append(chiave)
    print(f"{giuste:3}/{len(scritte):<3} {b['voci']['en']:11} {chiave}: {' '.join(sentite)}")
print(f'capite {capite} parole su {parole} ({100 * capite // max(parole, 1)}%)' + (f"; da rifare: {', '.join(male)}" if male else ''))
sys.exit(bool(male))
