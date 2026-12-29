# Misure sui WAV registrati da misura.sh.  uso: python3 -I analizza.py cartella_esiti [ascolto.mp3]
#                                        oppure python3 -I analizza.py cartella_esiti --solo volume|doppler|radio|ritardo|cadenza|voce|primo_piano|picchiata|telefono|sirena|atollo
import glob
import json
import os
import re
import subprocess
import sys

import numpy as np

GIOCO = os.path.abspath(os.path.join(os.path.dirname(__file__), '../../..'))
DIR = sys.argv[1]
SR = 48000
C = 343.0
rossi = []


def carica(nome):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{DIR}/{nome}.wav', '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'],
                       capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).astype(np.float64)


def leggi(via, filtri=''):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', via, *(['-af', filtri] if filtri else []), '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'],
                       capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).astype(np.float64)


def esito(nome):
    return json.loads(re.search(r'ESITO (\{.*\})', open(f'{DIR}/{nome}.log', encoding='utf-8').read()).group(1))


def potenza(y, da=300, a=3400):
    """potenza media nella banda (Hz)"""
    s = np.abs(np.fft.rfft(y)) ** 2
    f = np.fft.rfftfreq(len(y), 1 / SR)
    return 2 * s[(f >= da) & (f < a)].sum() / len(y) ** 2


def tratto(x, da, a):
    return x[int(da * SR):int(a * SR)]


def giudica(bene, testo):
    print(('  VERDE  ' if bene else '  ROSSO  ') + testo)
    if not bene:
        rossi.append(testo)


ALTOPARLANTE = 'highpass=f=450:p=2,highpass=f=300:p=1,'     # all'incirca quello di un iPhone


def ebur(nome, da=None, a=None, filtri=''):
    taglio = [] if da is None else ['-ss', str(da), '-to', str(a)]
    r = subprocess.run(['ffmpeg', '-hide_banner', '-nostats', *taglio, '-i', f'{DIR}/{nome}.wav', '-af', filtri + 'ebur128=peak=true',
                        '-f', 'null', '-'], capture_output=True, text=True).stderr
    fine = r[r.rindex('Summary:'):]
    lufs = float(re.search(r'I:\s+(-?[\d.]+) LUFS', fine).group(1))
    picco = float(re.search(r'Peak:\s+(-?[\d.]+|-inf) dBFS', fine).group(1))
    return lufs, picco


def volume(solo_picco=False):
    if solo_picco:
        lufs, picco = ebur('caos')
        giudica(picco <= -1.0, f'caos: picco vero {picco:.1f} dBTP (max -1)')
        return
    for nome in ('demo', 'caos'):
        lufs, picco = ebur(nome)
        giudica(picco <= -1.0, f'{nome}: picco vero {picco:.1f} dBTP (max -1); {lufs:.1f} LUFS su tutto')
    # il combattimento: dall'ingaggio all'esplosione dello Zero
    lufs, picco = ebur('demo', 18, 37)
    giudica(-20 <= lufs <= -14, f'combattimento (18-37 s): {lufs:.1f} LUFS (fra -20 e -14)')
    calmo, _ = ebur('demo', 0, 13)
    print(f'         volo calmo (0-13 s): {calmo:.1f} LUFS; caos (30 aerei): {ebur("caos")[0]:.1f} LUFS')


def frequenza(y):
    s = np.log(np.abs(np.fft.rfft(y * np.hanning(len(y)), 1 << 19)) + 1e-12)
    i = int(np.argmax(s))
    d = 0.5 * (s[i - 1] - s[i + 1]) / (s[i - 1] - 2 * s[i] + s[i + 1])
    return (i + d) * SR / (1 << 19)


def doppler():
    # lo Zero: x = -600 + 150 t, a 40 m di lato e circa 13 davanti all'ascolto (la camera sta 13 m dietro al giocatore)
    x = carica('doppler')

    def atteso(da, a):
        t = np.linspace(da, a, 400)
        te = t.copy()
        for _ in range(30):     # istante in cui è partito il suono che arriva in t
            px = -600 + 150 * te + 13.0
            te = t - np.sqrt(px ** 2 + 40.0 ** 2 + 3.4 ** 2) / C
        px = -600 + 150 * te + 13.0
        r = np.sqrt(px ** 2 + 40.0 ** 2 + 3.4 ** 2)
        return float(np.mean(440 * 0.95 * C / (C + 150 * px / r)))    # 0,95: il tono del motore a metà giri
    prima, dopo = frequenza(tratto(x, 1.0, 2.0)), frequenza(tratto(x, 7.0, 8.0))
    ap, ad = atteso(1.0, 2.0), atteso(7.0, 8.0)
    err = (prima / dopo) / (ap / ad) - 1
    giudica(abs(err) < 0.02, f'Doppler: tono di 440 Hz a 150 m/s -> {prima:.0f} Hz in arrivo (attesi {ap:.0f}), {dopo:.0f} Hz '
            f'in uscita (attesi {ad:.0f}); errore sul rapporto {err * 100:+.2f}% (max 2%)')


def radio():
    x = carica('radio')

    def liv(da, a):
        v = []
        for t in np.arange(da, a, 0.05):
            y = tratto(x, t, t + 0.05)
            s = np.fft.rfft(y * np.hanning(len(y)))
            f = np.fft.rfftfreq(len(y), 1 / SR)
            v.append(20 * np.log10(np.abs(s[(f > 7900) & (f < 8100)]).max() / len(y) + 1e-12))
        return float(np.median(v))
    base = liv(0.5, 1.8)
    sotto = base - liv(2.4, 5.4)
    dopo = base - liv(6.8, 7.8)
    voce = tratto(x, 2.4, 5.4)
    s = np.abs(np.fft.rfft(voce)) ** 2
    f = np.fft.rfftfreq(len(voce), 1 / SR)
    banda = lambda a, b: s[(f >= a) & (f < b)].sum()
    fuori = 10 * np.log10((banda(30, 250) + banda(4500, 7500)) / banda(400, 2900))
    giudica(sotto >= 8 and abs(dopo) < 0.5, f'radio: il mondo scende di {sotto:.1f} dB mentre parla (almeno 8) e torna a {dopo:+.2f} dB')
    giudica(fuori < -12, f'radio: fuori dalla banda della voce (sotto 250 Hz e fra 4,5 e 7,5 kHz) resta {fuori:.1f} dB (sotto -12)')


def ritardo():
    y = np.abs(carica('ritardo'))
    i = int(np.argmax(y > y.max() * 0.03))
    # un fotogramma per l'evento, uno per il lettore 3D
    giudica(abs(i / SR - 3.0) < 0.05, f'ritardo: scoppio a 686 m all\'istante 1,00 s, si sente a {i / SR:.3f} s (attesi 3,00)')


def cadenza():
    y = tratto(carica('cadenza'), 0.9, 2.95)
    h = 48
    e = np.array([np.abs(y[i:i + h * 4]).max() for i in range(0, len(y) - h * 4, h)])
    salita = np.maximum(e[4:] - e[:-4], 0)
    ist = []
    for i in np.argsort(salita)[::-1]:
        if salita[i] < 0.3 * np.percentile(salita, 99.5):
            break
        if all(abs(i - j) > 80 for j in ist):
            ist.append(i)
    d = np.diff(np.sort(ist)) * h / SR * 1000
    giudica(14 <= len(ist) <= 18 and abs(np.median(d) - 125) < 3 and d.max() < 145 and d.min() > 105,
            f'raffica .50: {len(ist)} colpi in 2 s (16 attesi), intervallo mediano {np.median(d):.1f} ms (125), min {d.min():.0f}, max {d.max():.0f}')


def voce():
    """la voce alla radio contro il mondo (già abbassato): la stessa scena registrata con la voce zittita"""
    x, m = carica('ascolto'), carica('ascolto_muta')
    rapporti = []
    for da, a in esito('ascolto')['voce']:
        tutto, mondo = potenza(tratto(x, da + 0.1, a)), potenza(tratto(m, da + 0.1, a))
        rapporti.append(10 * np.log10(max(tutto - mondo, 1e-12) / (mondo + 1e-12)))
    giudica(len(rapporti) >= 3 and min(rapporti) >= 6,
            'voce sopra il mondo fra 300 e 3400 Hz, battuta per battuta: ' + ', '.join(f'{r:.1f}' for r in rapporti) + ' dB (almeno 6)')


def primo_piano():
    """motore e spari di chi gioca stanno davanti alla musica anche dall'altoparlante del telefono; la musica però si sente:
    non sta mai troppo sotto il resto (Davide, 22/12: «non si sente la colonna sonora»). La stessa partita a ondate
    registrata due volte: solo la musica, e tutto il resto"""
    solo = 'ondate_musica' if os.path.exists(f'{DIR}/ondate_musica.wav') else 'ondate'
    for che, da, a, almeno, al_massimo, forte in (('motore in volo', 1.0, 7.5, 0, 9, -23), ('motore alla ripresa', 39.0, 45.5, 0, 9, -23),
                                                  ('spari, prima battaglia', 23.2, 25.6, 8, 99, -17), ('spari, seconda battaglia', 61.2, 63.6, 8, 99, -17)):
        mondo, musica = ebur('ondate_mondo', da, a, ALTOPARLANTE)[0], ebur(solo, da, a, ALTOPARLANTE)[0]
        giudica(almeno <= mondo - musica <= al_massimo and mondo >= forte,
                f'primo piano, {che}: dal telefono {mondo:.1f} LUFS (almeno {forte}), {mondo - musica:+.1f} dB sulla musica (da {almeno}'
                + (f' a {al_massimo})' if al_massimo < 99 else ' in su)'))
    # quanto può stare sotto il resto, dal telefono: oltre, la colonna sonora non si sente più
    for che, da, a, sotto in (('volo calmo', 1.0, 7.5, 10), ('ripresa', 39.0, 45.5, 10), ('prima battaglia', 20.0, 26.0, 14), ('seconda battaglia', 58.0, 64.0, 14)):
        mondo, musica = ebur('ondate_mondo', da, a, ALTOPARLANTE)[0], ebur(solo, da, a, ALTOPARLANTE)[0]
        giudica(mondo - musica <= sotto, f'la musica si sente, {che}: {mondo - musica:.1f} dB sotto il resto (al massimo {sotto})')
    # il rombo del proprio motore resta sotto spari, scoppi e radio (Davide, 23/12)
    for che, da, a, sotto in (('volo calmo', 1.0, 7.5, 6), ('prima battaglia', 20.0, 26.0, 12), ('seconda battaglia', 58.0, 64.0, 12)):
        mondo, motore = ebur('ondate_mondo', da, a, ALTOPARLANTE)[0], ebur('ondate_motore', da, a, ALTOPARLANTE)[0]
        giudica(mondo - motore <= sotto, f'il proprio motore si sente, {che}: {mondo - motore:.1f} dB sotto il mondo (al massimo {sotto})')


def ebur_file(via, filtri=''):
    r = subprocess.run(['ffmpeg', '-nostats', '-stream_loop', '3', '-i', via, '-af', filtri + 'ebur128', '-f', 'null', '-'], capture_output=True, text=True, check=True)
    return float(re.findall(r'^\s+I:\s+(-?[\d.]+) LUFS', r.stderr, re.M)[-1])


def famiglia():
    """gli spari sono una sola famiglia (Davide, 23/12: «devono assomigliarsi con piccole differenze»): banda d'ottava
    per banda d'ottava, ogni arma sta vicina alla .50 senza esserne la copia"""
    cartella = f'{GIOCO}/audio/suoni'

    def bande(nome):
        y = leggi(os.path.join(cartella, nome + '.ogg'))
        s, f = np.abs(np.fft.rfft(y)) ** 2, np.fft.rfftfreq(len(y), 1 / SR)
        v = np.array([s[(f >= c / 2 ** 0.5) & (f < c * 2 ** 0.5)].sum() for c in (125, 250, 500, 1000, 2000, 4000, 8000)])
        return 10 * np.log10(v / v.sum())
    # quanto si sentono i propri dal telefono (file + guadagno della tabella): tutte le armi alla pari
    righe = json.load(open(f'{GIOCO}/audio/suoni.json', encoding='utf-8'))['suoni']
    forte = {a: ebur_file(os.path.join(cartella, a + '_mia.ogg'), ALTOPARLANTE) + righe['mia_' + a]['db'] for a in ('mg50', 'mg77', 'cannone20')}
    giudica(min(forte.values()) >= -23 and max(forte.values()) - min(forte.values()) <= 2.5,
            'spari, i propri dal telefono: ' + ', '.join(f'{a} {v:.1f}' for a, v in forte.items()) + ' LUFS (almeno -23, entro 2,5 fra loro)')
    for suffisso, chi in (('_mia', 'i propri'), ('', 'gli altri')):
        base = bande('mg50' + suffisso)
        for arma in ('mg77', 'cannone20'):
            d = np.abs(bande(arma + suffisso) - base)
            giudica(d.max() <= 9 and 0.3 <= d.mean() <= 3.5,
                    f'spari, {chi}: {arma} contro .50, scarto medio {d.mean():.1f} dB (0,3-3,5), peggiore {d.max():.1f} (al massimo 9)')


def sirena():
    """l'allarme di una base a 3 km e quello di una nave dei tuoi a 15: si sentono sopra il proprio motore, vengono dal
    loro lato, finiscono, e da lontano sono più piani (R08)"""
    def due(nome):
        r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{DIR}/{nome}.wav', '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'],
                           capture_output=True, check=True)
        return np.frombuffer(r.stdout, np.float32).astype(np.float64).reshape(-1, 2)

    def quanto(scena):
        x, m = due(scena), due(scena + '_muto')

        def in_piu(canale):
            tutto, resto = potenza(tratto(x[:, canale], 2.5, 7.5)), potenza(tratto(m[:, canale], 2.5, 7.5))
            return max(tutto - resto, 1e-12), resto + 1e-12
        (ps, rs), (pd, rd) = in_piu(0), in_piu(1)
        dopo = sum(potenza(tratto(x[:, c], 10.0, 11.8)) for c in (0, 1)) / sum(potenza(tratto(m[:, c], 10.0, 11.8)) for c in (0, 1))
        return 10 * np.log10((ps + pd) / (rs + rd)), 10 * np.log10(pd / ps), 10 * np.log10(dopo)
    vicina, lontana = quanto('allarme'), quanto('allarme_lontano')
    for dove, (sopra, lato, dopo), minimo in (('a 3 km', vicina, 0), ('di una nave dei tuoi a 15 km', lontana, -6)):
        giudica(sopra >= minimo, f'sirena {dove}: {sopra:+.1f} dB sul resto fra 300 e 3400 Hz (almeno {minimo})')
        giudica(abs(lato) >= 2, f'sirena {dove}: {lato:+.1f} dB fra destra e sinistra (almeno 2: si capisce da dove viene)')
        giudica(abs(dopo) < 1, f'sirena {dove}: dopo 8 secondi è finita ({dopo:+.1f} dB sul resto)')


def picchiata():
    """le battute della picchiata di op3-m3 crescono nei file. La stessa scena registrata senza saturazione né
    limitatore dice quanto il canale schiaccia: il guadagno sui pezzi forti contro quello sui pezzi medi"""
    x, libero = carica('picchiata'), carica('picchiata_lineare')
    finestre = esito('picchiata')['voce']
    if len(finestre) != 14:
        giudica(False, f'picchiata: {len(finestre)} battute sentite invece di 14')
        return
    # le due registrazioni possono essere sfasate di qualche campione: si allineano sulla prima battuta
    a, b = tratto(x, *finestre[0]), tratto(libero, finestre[0][0] - 0.1, finestre[0][1] + 0.1)
    n = 1 << 18
    sfaso = int(np.argmax(np.fft.irfft(np.fft.rfft(b, n) * np.conj(np.fft.rfft(a, n)), n)[:int(0.2 * SR)])) - int(0.1 * SR)
    libero = np.roll(libero, -sfaso)
    nomi = ['diecimila', 'ottomila', 'seimila', 'quattromila', 'sgancia_ora', 'tira_su', 'fuori']
    h = SR // 20
    for canale, sue in (('interfono', finestre[:7]), ('radio', finestre[7:])):
        senza, con, righe = [], [], []
        for da, a in sue:
            y, z = tratto(x, da, a), tratto(libero, da, a)
            righe.append((10 * np.log10(potenza(z)), 10 * np.log10(potenza(y))))
            for i in range(0, min(len(y), len(z)) - h, h):
                senza.append(potenza(z[i:i + h]))
                con.append(potenza(y[i:i + h]))
        livello = 10 * np.log10(np.array(senza) + 1e-12)
        guadagno = 10 * np.log10(np.array(con) + 1e-12) - livello
        voce_ = livello > livello.max() - 30
        alti = livello >= np.quantile(livello[voce_], 0.9)
        medi = voce_ & (livello >= np.quantile(livello[voce_], 0.3)) & (livello <= np.quantile(livello[voce_], 0.6))
        schiaccia = np.median(guadagno[medi]) - np.median(guadagno[alti])
        print(f'         {canale}: battuta / senza il canale / col canale (dB, 300-3400 Hz): '
              + ', '.join(f'{n} {i:.1f}/{o:.1f}' for n, (i, o) in zip(nomi, righe)))
        sale, sale_libera = righe[5][1] - righe[0][1], righe[5][0] - righe[0][0]
        giudica(schiaccia <= 2.0 and sale >= sale_libera - 2.0,
                f'picchiata, {canale}: i pezzi forti compressi di {schiaccia:.1f} dB (max 2); da «diecimila» a «tira su» '
                f'il crescendo è di {sale:+.1f} dB ({sale_libera:+.1f} senza canale)')


def telefono():
    """l'altoparlante di un iPhone rende poco sotto i 200 Hz: motori e armi devono avere corpo anche sopra"""
    peggio = []
    for via in sorted(glob.glob(f'{GIOCO}/audio/suoni/motore_*.ogg') + glob.glob(f'{GIOCO}/audio/suoni/mg*.ogg')
                      + glob.glob(f'{GIOCO}/audio/suoni/cannone*.ogg')):
        tutto, alto = leggi(via), leggi(via, 'highpass=f=200,highpass=f=200')
        peggio.append((10 * np.log10(np.mean(alto ** 2) / np.mean(tutto ** 2)), os.path.basename(via)[:-4]))
    peggio.sort()
    giudica(len(peggio) > 30 and peggio[0][0] > -9, f'telefono: tolto tutto sotto i 200 Hz, il più penalizzato dei {len(peggio)} suoni '
            f'di motori e armi perde {-peggio[0][0]:.1f} dB ({peggio[0][1]}; max 9); poi ' +
            ', '.join(f'{n} {-v:.1f}' for v, n in peggio[1:4]))


def atollo():
    """la Battaglia aperta vera, col pilota delle prove (direttiva R09-R11 e richieste di Davide): il motore resta udibile
    dal telefono, niente distorsione, la musica c'è dall'inizio e segue lo stato, un abbattimento si stacca dal resto"""
    lufs, picco = ebur('atollo')
    giudica(picco <= -1.0 and -18 <= lufs <= -10, f'battaglia aperta: picco vero {picco:.1f} dBTP (max -1), {lufs:.1f} LUFS (fra -18 e -10)')
    motore, resto = leggi(f'{DIR}/atollo_motore.wav', ALTOPARLANTE.rstrip(',')), leggi(f'{DIR}/atollo_senza_motore.wav', ALTOPARLANTE.rstrip(','))
    scarti = np.array([10 * np.log10((potenza(tratto(motore, s, s + 1), 20, 20000) + 1e-12) / (potenza(tratto(resto, s, s + 1), 20, 20000) + 1e-12))
                       for s in range(2, min(len(motore), len(resto)) // SR)])
    sotto = float(np.mean(scarti < -12))
    giudica(np.median(scarti) >= 0 and sotto <= 0.1, f'motore contro spari, scoppi, musica e radio dal telefono: in mediana {np.median(scarti):+.1f} dB '
            f'(almeno 0), più di 12 dB sotto nel {100 * sotto:.0f}% dei secondi (max 10)')
    righe = open(f'{DIR}/atollo.log', encoding='utf-8').read()
    musica = [(float(t), stato, clip) for t, stato, clip in re.findall(r'^MUSICA ([\d.]+) (\S+) (\S+)$', righe, re.M)]
    tardi = [f'{stato} a {t:.0f} s' for i, (t, stato, clip) in enumerate(musica)
             if stato != clip and not any(c == stato and u - t <= 3 for u, _s, c in musica[i + 1:])]
    stati = [s for _t, s, _c in musica]
    giudica(bool(musica) and musica[0][0] < 1 and 'ingaggio' in ' '.join(stati) and not tardi,
            f'musica: dall\'inizio e al passo della battaglia ({len(set(stati))} momenti diversi; in ritardo: {tardi or "nessuno"})')
    telefono_ = leggi(f'{DIR}/atollo.wav', ALTOPARLANTE.rstrip(','))

    def db(x):
        return 10 * np.log10(np.mean(x ** 2) + 1e-12)
    salti, picchi = [], []
    for t in (float(x) for x in re.findall(r'^SUONO ([\d.]+) abbattuto ', righe, re.M)):
        prima = np.median([db(tratto(telefono_, t - 1 + i * 0.2, t - 0.8 + i * 0.2)) for i in range(5)])
        dopo = max(db(tratto(telefono_, t + i * 0.05, t + 0.2 + i * 0.05)) for i in range(6))
        salti.append(dopo - prima)
        picchi.append(dopo)
    giudica(len(salti) >= 3 and np.median(salti) >= 3 and min(picchi) >= -18,
            f'abbattimenti ({len(salti)}): salgono in mediana di {np.median(salti) if salti else 0:+.1f} dB sul secondo prima (almeno 3), '
            f'il più debole a {min(picchi) if picchi else -99:.1f} dB (almeno -18)')


if len(sys.argv) > 3 and sys.argv[2] == '--solo':
    volume(True) if sys.argv[3] == 'volume' else globals()[sys.argv[3]]()
    sys.exit(1 if rossi else 0)

for prova in (volume, doppler, radio, ritardo, cadenza, voce, primo_piano, picchiata, telefono, famiglia, sirena, atollo):
    prova()

if len(sys.argv) > 2:
    mp3 = sys.argv[2]
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{DIR}/demo.wav', '-c:a', 'libmp3lame', '-b:a', '160k', mp3], check=True)
    with open(re.sub(r'\.mp3$', '', mp3) + '.txt', 'w', encoding='utf-8') as f:
        f.write('Aurora Pacific 3D: ascolto del modulo audio (registrato dal motore di gioco, partita a copione).\n'
                'Nessuno lo ha ascoltato: è controllato solo con le misure.\n\n')
        for quando, che in esito('demo')['minutaggi']:
            f.write(f'{int(quando // 60)}:{int(quando % 60):02d}  {che}\n')
        f.write('\nLe voci sono le battute in inglese del filmato d\'apertura del gioco web (Kokoro-82M, Apache 2.0).\n'
                'Musica: Kevin MacLeod (incompetech.com), CC BY 4.0, tagliata e regolata in volume. '
                'Suoni: archivio USC su Internet Archive e Freesound (CC0).\n')
    print('ascolto:', mp3)

print('MISURE VERDI' if not rossi else f'MISURE ROSSE: {len(rossi)}')
sys.exit(1 if rossi else 0)
