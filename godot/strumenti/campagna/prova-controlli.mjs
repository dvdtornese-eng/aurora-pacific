// Il controllo delle missioni si controlla così: si rompe una copia della missione in un modo solo e si guarda se se ne accorge.
// Uso: node godot/strumenti/campagna/prova-controlli.mjs   (esce con 1 se un guasto passa inosservato)
import { controllaApertura, controllaComuni, controllaMissione, leggi } from './missione.mjs';
import { verifica } from './prova-a-secco.mjs';

const operazioni = leggi('campagna.json').operazioni;
const innesco = (m, id) => m.inneschi.find(x => x.id === id), gruppo = (m, id) => m.gruppi.find(x => x.id === id), nave = (m, id) => m.navi.find(x => x.id === id);
const GUASTI = { 'op1-m1': {
  'giocatore sotto terra': m => { m.giocatore.pos[1] = 200; },
  'fumo di un colore che non c\'è': m => { m.ambiente.fumi[0].brucia = 'bianco'; },
  'pioggia senza posto': m => { m.ambiente.rovesci = [[1000]]; },
  'camera sotto terra': (m, t, f) => { f.inquadrature[1].da[1] = -9; },
  'file che non dicono quante raffiche reggono': m => { delete m.bersagli.find(b => b.id === 'fila_3').raffiche_per_cadere; },
  'giro dalla parte che non c\'è': m => { gruppo(m, 'giro').compito.giro = 'avanti'; },
  'armi che non esistono': m => { m.giocatore.armi_cariche = 'coda'; },
  'velocità che un P-40 non raggiunge': m => { innesco(m, 'veloce').se.di[0].almeno = 250; },
  'chi non fa niente vince a tempo': m => { innesco(m, 'rompono').se.di[0] = { tipo: 'dopo', innesco: 'veloce', secondi: 60 }; },
  'nessuno risponde alla torre': m => { innesco(m, 'siamo_tre').se.di[1].stato = 'fallito'; },
  'file troppo fragili': m => { for (const b of m.bersagli) b.raffiche_per_cadere &&= 2; },
  'chi fa strada ascolta gli ordini': m => { delete gruppo(m, 'capo').obbedisce; },
  'un nemico che non obbedisce': m => { m.gruppi.find(g => g.parte === 'giappone').obbedisce = false; },
  'un punto con il nome della partenza': m => { m.punti.partenza = [0, 0]; },
}, 'op1-m2': {
  'cosa del formato 3 in una missione del formato 2': m => { m.contraerea[0].spara_a_tutti = true; },
  'velocità chiesta in una missione del formato 2': m => { innesco(m, 'dove_sei').se.di[1] = { tipo: 'velocita', chi: 'giocatore', almeno: 90 }; },
  'data diversa dalla scheda': m => { m.ambiente.data = '1941-11-31'; },
  'fuso di un altro oceano': m => { m.ambiente.fuso = -5; },
  'fusti che non bruciano mai con le mitragliatrici': m => { innesco(m, 'brucia').se.di[1].almeno = 900; },
  'il trasporto non scappa mai': m => { nave(m, 'trasporto').nodi = 1; },
  'il trasporto brucia da solo': m => { innesco(m, 'brucia').se.di.push({ tipo: 'tempo', secondi: 90 }); },
  'il cacciatorpediniere regge allo scoppio': m => { nave(m, 'kisaragi').resiste = 9; },
  'nessuno risponde a chi ha sganciato': m => { innesco(m, 'nessuno').se.di[1] = innesco(m, 'nessuno').se.di[1].di; },
  'il Due non arriva mai alla spiaggia': m => { innesco(m, 'sui_sassi').se.di[1].sotto_m = 5; },
  'il Due perso non si butta mai': m => { innesco(m, 'due_salta').se.di[2].di = [{ tipo: 'distanza', a: 'giocatore', b: 'due', sopra_m: 40000 }]; },
  'camera dentro il cacciatorpediniere': (m, t, f) => { f.inquadrature[1].da = [20, 12, -10]; },
}, 'op1-m3': {
  'bombe che il motore non conosce': m => { m.giocatore.carico = 'bombe_60'; },
  'chi va dritto senza fare niente trova l\'isola': m => { m.giocatore.pos = [5822, 4270, -1452]; },
  'il Tre non trova mai l\'isola': m => { innesco(m, 'trovata_tre').se.di[0].secondi = 900; },
  'il deposito non porta via i magazzini': m => { innesco(m, 'deposito_salta').allora.shift(); },
  'il deposito regge a tutto': m => { m.bersagli.find(b => b.id === 'munizioni').bombe_per_cadere = 5; },
  'il capo non cade mai': m => { innesco(m, 'capo_giu').se.di[0].secondi = 900; },
  'nessuno dice che le bombe sono finite': m => { innesco(m, 'scarico').se.di[1].almeno = 4; },
  'caccia che non raggiungono nessuno': m => { gruppo(m, 'caccia').velocita = 70; },
  'il mitragliere spara anche se si scarta': m => { innesco(m, 'colpo_1').se.di[0] = { tipo: 'dopo', innesco: 'non_ascoltarlo', secondi: 0 }; innesco(m, 'colpo_1').se.di.splice(1, 1); },
  'nessuno dice chi ha trovato l\'isola': m => { innesco(m, 'guardavo_indietro').se.di[1].innesco = 'trovata_tre'; },
  'bomba su un bersaglio che non c\'è': m => { gruppo(m, 'due').compito = { ...innesco(m, 'attacco').allora[3].compito, bersagli: ['torre'] }; },
  'camera dentro il mitragliere': (m, t, f) => { f.inquadrature[1].da = [1, 1, -2]; },
  'riserva che non è un modello': m => { m.ripiego_modelli.a5m = 'jfight'; },
  'una nave al posto di un aereo': m => { m.ripiego_modelli.a5m = 'yorktown'; },
}, 'op1-m4': {
  'chi non torna salva la nave lo stesso': m => { m.obiettivi[0].fallisce.almeno = 9; },
  'la seconda formazione è già sopra la nave': m => { gruppo(m, 'bettyb').pos = [1500, 3450, -1900]; },
  'la seconda formazione non arriva mai': m => { gruppo(m, 'bettyb').velocita = 45; },
  'stare in coda non costa niente': m => { for (const c of innesco(m, 'coda').se.di) c.secondi = 900; },
  'la radio chiede di tornare a chi è già tornato': m => { innesco(m, 'chi_torna').se = innesco(m, 'chi_torna').se.di[0]; },
  'il capo sgrida chi gli sta accanto': m => { innesco(m, 'torna_lui').se.di = innesco(m, 'torna_lui').se.di.slice(0, 1); },
  'il Tre non viene mai colpito': m => { innesco(m, 'tre_dietro').se.di[0].secondi = 900; },
  'il bombardiere in fiamme non arriva mai': m => { innesco(m, 'schianto').se.di[2].sotto_m = 0; },
  'lo schianto non fa danni': m => { innesco(m, 'schianto').allora.shift(); },
  'schianto su una nave che non c\'è': m => { innesco(m, 'schianto').allora[0].bersaglio = 'yorktown'; },
  'il capofila è in volo da subito': m => { delete gruppo(m, 'capofila').in_attesa; },
  'la predica arriva a missione finita': m => { m.esito.vittoria.attesa_s = 8; },
  'camera dentro il fumaiolo': (m, t, f) => { f.inquadrature[0].a = [-20, 27, -30]; },
}, 'op1-s1': {
  'carrello chiesto in una missione del formato 3': m => { m.formato = 3; },
  'carrello che non dice se è fuori': m => { delete innesco(m, 'viste').se.di[1].giu; },
  'la petroliera non è una nave': m => { nave(m, 'cisterna').classe = 'cisterna'; },
  'il nome si legge anche da lontano': m => { innesco(m, 'letto').se.di[0].entro_m = 9000; },
  'il cuoco saluta chi gli ha sparato': m => { innesco(m, 'letto').se.di.pop(); innesco(m, 'letto').se.di[0].secondi = 6; },
  'si può sparare alla petroliera quanto si vuole': m => { innesco(m, 'insiste').se.almeno = 900; },
  'ci si salva anche restando alti': m => { innesco(m, 'mollano').se.di.splice(1, 2); },
  'l\'avviso arriva anche restando bassi': m => { for (const id of ['trasmette', 'ricevuto']) innesco(m, id).se.di.find(c => c.tipo === 'quota').sopra_m = 5; },
  'nessuno risponde a chi non sale': m => { innesco(m, 'tardi').se.di[0].di = [{ tipo: 'dopo', innesco: 'sali', secondi: 900 }]; },
  'il forte riconosce anche chi tiene su le ruote': m => { innesco(m, 'viste').se.di.splice(1, 1); innesco(m, 'riconosciuti').se.di.splice(1, 1); },
  'il forte non riconosce nessuno': m => { innesco(m, 'riconosciuti').se.di[0].secondi = 300; },
  'le ruote chieste a chi le ha già fuori': m => { innesco(m, 'le_ruote').se.di.splice(1, 1); innesco(m, 'le_ruote').se.di.pop(); },
  'il capo parla dopo essere caduto': m => { innesco(m, 'capo_giu').se.innesco = 'fumo'; innesco(m, 'capo_giu').se.secondi = 1; },
  'chi non si muove arriva lo stesso': m => { innesco(m, 'arrivo').se.di = innesco(m, 'arrivo').se.di.slice(3); },
  'si può arrivare quando si vuole': m => { innesco(m, 'seconda_ondata').se.di[0].secondi = 900; },
  'un silenzio lungo per chi vola piano': m => { m.inneschi = m.inneschi.filter(i => i.id !== 'trattore'); },
  'camera dentro la petroliera': (m, t, f) => { f.inquadrature[2].a = [-20, 12, -15]; },
}, 'op1-g1': {
  'le ali in una missione del formato 4': m => { m.formato = 4; },
  'un gesto che nessuno sa fare': m => { innesco(m, 'risponde').allora[0].gesto = 'inchino'; },
  'il capo si ferma anche se nessuno batte le ali': m => { innesco(m, 'fermato').se.di = innesco(m, 'fermato').se.di.filter(c => c.tipo !== 'ali'); },
  'le ali si vedono anche da dieci chilometri': m => { innesco(m, 'fermato').se.di.find(c => c.tipo === 'distanza').sotto_m = 10; },
  'per farsi vedere servono venti colpi d\'ala': m => { innesco(m, 'fermato').se.di.find(c => c.tipo === 'ali').volte = 20; },
  'il Tre resta anche se nessuno glielo dice': m => { innesco(m, 'tre_resta').se.di = innesco(m, 'tre_resta').se.di.filter(c => c.tipo !== 'ali'); },
  'il Tre si salva da solo': m => { innesco(m, 'tre_salvo').se.di = innesco(m, 'tre_salvo').se.di.filter(c => c.gruppo !== 'quarto'); },
  'nessuno insegue il Tre': m => { innesco(m, 'arriva_il_quarto').allora = []; },
  'il Tre non cade mai': m => { m.inneschi = m.inneschi.filter(i => i.id !== 'tre_cade'); },
  'chi lascia soli i bombardieri vince lo stesso': m => { m.obiettivi[0].fallisce.al_massimo = 0; },
  'basta perderne uno e la missione è persa': m => { m.obiettivi[0].fallisce.al_massimo = 8; },
  'il capo attacca chi non c\'è': m => { innesco(m, 'muso_lungo').allora.find(a => a.tipo === 'compito').compito.gruppi = ['p39']; },
  'la seconda ondata non arriva': m => { innesco(m, 'iba').allora = []; },
  'una bomba sotto lo Zero di scorta': m => { m.giocatore.carico = 'bomba_250'; },
  'in fondo nessuno risponde al saluto': m => { m.inneschi = m.inneschi.filter(i => i.id !== 'altra_meta'); },
  'camera dentro il motore del bombardiere': (m, t, f) => { f.inquadrature[0].da = [2, 0, -2]; },
}, 'op1-s2': {
  'due passate sulla scia, ma da qualsiasi quota': m => { for (const id of ['passa_1', 'passa_2']) innesco(m, id).se.di.find(c => c.tipo === 'quota').sotto_m = 3000; },
  'la scia si segna anche da lontano': m => { for (const id of ['passa_1', 'passa_2']) innesco(m, id).se.di.find(c => c.tipo === 'distanza').sotto_m = 9000; },
  'la seconda passata conta come la prima': m => { innesco(m, 'passa_2').se.di[0].innesco = 'passa_1'; },
  'i siluri partono anche se la scia è segnata': m => { innesco(m, 'siluri').se.di.pop(); },
  'il secondo periscopio aspetta per sempre': m => { innesco(m, 'siluri_b').se.di[0].secondi = 900; },
  'il secondo periscopio non lascia il tempo di arrivare': m => { innesco(m, 'siluri_b').se.di[0].secondi = 12; },
  'i siluri fanno solo un graffio': m => { innesco(m, 'impatto').allora[0].colpi = 1; },
  'si vince con il periscopio ancora lì': m => { m.obiettivi[0].riesce.di.shift(); },
  'cariche su una nave che non c\'è': m => { innesco(m, 'cariche').allora[0].bersaglio = 'sommergibile'; },
  'il falso allarme non finisce mai': m => { innesco(m, 'onda').se.di.shift(); innesco(m, 'onda').se.di[0].di[1].sotto_m = 10; },
  'il capofila cade prima di tornare': m => { m.inneschi = m.inneschi.filter(i => i.id !== 'tieni_vivo'); innesco(m, 'preso').se.di.pop(); innesco(m, 'preso').se.di[0].al_massimo = 1; },
  'il capofila non arriva mai al ponte': m => { innesco(m, 'punta_il_ponte').allora[0].compito.scarto = [-9000, 0, 600]; },
  'un silenzio lungo per chi guarda soltanto': m => { m.inneschi = m.inneschi.filter(i => i.id !== 'e_ancora_li' && i.id !== 'passaci_sopra'); },
  'la ripresa arriva a nave già persa': m => { innesco(m, 'impatto').allora.push({ tipo: 'ripresa' }); },
  'bombe in una missione di pattuglia': m => { m.giocatore.carico = 'bomba_250'; },
  'camera dentro il cacciatorpediniere': (m, t, f) => { f.inquadrature[3].da = [0, 4, -20]; },
}, 'op7-m4': {
  'una rotta nuova con il formato vecchio': m => { m.formato = 5; },
  'la nave vira verso una rotta impossibile': m => { innesco(m, 'vira').allora[0].compito.rotta = 400; },
  'la nave mitragliata non vira': m => { delete innesco(m, 'vira').allora[0].compito.rotta; nave(m, 'fumizuki').rotta = 215; m.inneschi = m.inneschi.filter(i => i.id !== 'gli_spara'); },
  'il cacciatorpediniere non fa in tempo ad arrivare': m => { nave(m, 'fumizuki').nodi = 12; },
  'l\'idrovolante non rallenta e passa oltre': m => { innesco(m, 'lo_vedo').se.di[1].sotto_m = 5; },
  'l\'idrovolante regge tutto': m => { innesco(m, 'kf_perso').se.di[0].almeno = 9000; },
  'gli Zero non arrivano mai': m => { innesco(m, 'arrivano').se.di[1].secondi = 900; },
  'camera dentro l\'idrovolante': (m, t, f) => { f.inquadrature[1].da = [2, 1, -3]; },
}, 'op6-g2': {
  'chi viene colpito sgancia dritto lo stesso': m => { for (const x of 'abc') innesco(m, 'storti_' + x).se.di[3].al_massimo = 0.1; },
  'due bombe larghe bastano a perdere': m => { m.navi[0].resiste = 1; },
  'navi che non affondano mai': m => { for (const n of m.navi) n.resiste = 90; },
  'nessuno dice quando lasciare la preda': m => { for (const x of 'abc') innesco(m, 'lascialo_' + x).se.di[1].sotto_m = 5; },
  'il bimotore solitario non torna indietro': m => { innesco(m, 'torna_indietro').se.di[0].sotto_m = 5; },
  'il solitario non cade mai': m => { innesco(m, 'cade').allora = []; },
  'nessuno conta i bombardieri': m => { m.inneschi = m.inneschi.filter(i => i.id !== 'dodici'); },
  'la contraerea nel panico con il formato vecchio': m => { m.formato = 2; },
  'camera dentro il cacciatorpediniere': (m, t, f) => { f.inquadrature[0].da = [2, 6, 3]; },
}, 'op7-g2': {
  'gli Hellcat non mollano mai': m => { for (let i = 1; i < 6; i++) innesco(m, 'rotti_' + i).se.di[0].secondi = 900; },
  'chi è salvo non lo dice e non si unisce': m => { m.inneschi = m.inneschi.filter(i => !i.id.startsWith('su_')); },
  'i compagni salvi non coprono il Cinque': m => { innesco(m, 'ci_pensano').se.di[1].almeno = 4; },
  'chi viene preso non cade': m => { for (let i = 1; i < 6; i++) innesco(m, 'preso_' + i).allora.shift(); },
  'basta un compagno in volo': m => { m.obiettivi[0].fallisce.al_massimo = 0; m.obiettivi[0].riesce.di[1].almeno = 1; },
  'gli Avenger non sganciano mai': m => { innesco(m, 'bombe').se.di[0].secondi = 900; },
  'il capo non parte': m => { innesco(m, 'rulla_5').allora.shift(); },
  'nessuno dice chi sta partendo': m => { for (let i = 1; i < 6; i++) innesco(m, 'rulla_' + i).allora.pop(); },
  'si ordina ai compagni che decollano': m => { delete gruppo(m, 'parte_1').obbedisce; },
  'camera sotto la pista': (m, t, f) => { f.inquadrature[0].da = [5, -14, -15]; },
}, 'op7-m3': {
  'una fila di aerei che regge a tutto': m => { for (const b of m.bersagli) b.raffiche_per_cadere &&= 9; },
  'il capo non vede mai i cerchi rossi': m => { const c = innesco(m, 'cerchi').se.di[1].di; c[0].sotto_m = 5; c[1].secondi = 900; },
  'chi spara per primo non cambia niente': m => { innesco(m, 'impazzito').se.di[1].di.forEach(c => { c.al_massimo = 0.1; }); },
  'gli Zero hanno il segno rosso prima che qualcuno li riconosca': m => { delete gruppo(m, 'falsi').visto_come; },
  'nessuno li riconosce mai': m => { for (const i of m.inneschi) i.allora = i.allora.filter(a => a.tipo !== 'riconosci'); },
  'il capo visto come un amico': m => { gruppo(m, 'capo').visto_come = 'amico'; },
  'gli amici finti con il formato vecchio': m => { m.formato = 6; },
  'il motore del capo non si ferma': m => { innesco(m, 'motore').se.secondi = 900; },
  'il capo riparte anche con gli Zero in coda': m => { innesco(m, 'ripartito').se.di = innesco(m, 'ripartito').se.di.filter(c => c.tipo !== 'vivi'); },
  'gli Zero in testa alla pista decollano anche bruciati': m => { innesco(m, 'in_volo_1').se.di.pop(); },
  'gli Avenger non arrivano mai': m => { innesco(m, 'addosso').se.di[0].secondi = 900; },
  'basta bruciare una fila': m => { m.obiettivi[0].riesce.in_piedi.al_massimo = 6; },
  'nessuno parla mentre si mitraglia': m => { m.inneschi = m.inneschi.filter(i => i.id !== 'a_meta'); },
  'bombe che nella scheda non ci sono': m => { m.giocatore.carico = 'bomba_250'; },
  'camera dentro lo Zero': (m, t, f) => { f.inquadrature[2].da = [2, 1, 3]; },
}, 'op3-m1': {
  'gruppo che non esiste': m => { innesco(m, 'giu').se.di[0].b = 'betty'; },
  'campo scritto male': m => { innesco(m, 'mira').se.secondo = 3; },
  'battuta senza testo': m => { innesco(m, 'mira').allora[0].battuta = 'op3-m1.radio.boh'; },
  'testo che nessuno usa': (m, t) => { t.testi['op3-m1.radio.x'] = { voce: 'capo', en: 'a', it: 'b' }; },
  'italiano mancante': (m, t) => { t.testi['op3-m1.radio.giu'].it = ''; },
  'briefing diverso dalla scheda': (m, t) => { t.testi['op3-m1.briefing'].frasi[1].it = 'Salite.'; },
  'quota sopra il tetto': m => { gruppo(m, 'kate').pos[1] = 9000; },
  'bombe in una missione d\'aria': m => { m.giocatore.carico = 'bomba_250'; },
  'fonte inventata': m => { m.storici[0].fonti = ['F99']; },
  'aerei che non si dividono sui bersagli': m => { gruppo(m, 'kate').quanti = 8; },
  'vittoria con le bombe ancora in aria': m => { const r = m.obiettivi[0].riesce; r.di = r.di.filter(x => x.tipo !== 'ordigni'); },
  'innesco che non scatta mai': m => { innesco(m, 'mira').se.secondi = 2000; },
  'bombardieri partiti troppo lontano': m => { gruppo(m, 'kate').pos = [-14500, 3660, -16500]; },
  'apertura di sedici secondi': (m, t, f) => { f.inquadrature[0].dura += 1; m.apertura_s = 16; },
  'soggetto fuori dal quadro': (m, t, f) => { f.inquadrature[2].guarda = [90, 40, 36]; },
  'manca la versione in piedi': (m, t, f) => { delete f.inquadrature[1].in_piedi; },
  'inquadratura su un aereo che non c\'è': (m, t, f) => { f.inquadrature[3].chi = 'nemico_40'; },
}, 'op3-m2': {
  'nave che non esiste': m => { innesco(m, 'portaerei').se.b = 'soryu'; },
  'nave troppo veloce': m => { nave(m, 'hiryu').nodi = 60; },
  'ordine a una nave che non c\'è': m => { innesco(m, 'portaerei').allora.push({ tipo: 'nodi', nave: 'soryu', nodi: 0 }); },
  'carico che il motore non conosce': m => { innesco(m, 'portaerei').allora.push({ tipo: 'carica', gruppo: 'giocatore', carico: 'siluro_mk99' }); },
  'contraerea su una nave che non c\'è': m => { m.contraerea[0].nave = 'yamato'; },
  'siluranti senza siluro': m => { delete m.giocatore.carico; },
  'gruppo in attesa che nessuno fa entrare': m => { gruppo(m, 'zero_coda').in_attesa = true; },
  'strumento inventato': m => { innesco(m, 'fuori').allora.find(a => a.tipo === 'strumenti').spegni = ['radar']; },
  'evento inventato': m => { innesco(m, 'a_segno').se.evento = 'SILURO'; },
  'innesco che si ripete a raffica': m => { innesco(m, 'tieni_cosi').ripete_ogni_s = 1; },
  'una battuta dell\'elenco senza testo': m => { innesco(m, 'tieni_cosi').allora[0].battuta.push('op3-m2.radio.cosi_9'); },
  'battuta che non si sente mai': m => { innesco(m, 'sei_salvo').se.di[1].almeno = 3; },
  'ripresa che salva una partita persa': m => { innesco(m, 'fuori').se.di = innesco(m, 'fuori').se.di.filter(c => c.tipo !== 'non'); },
  'lancio giudicato dopo il lancio': m => { const i = m.inneschi.findIndex(x => x.id === 'sgancio_buono'); m.inneschi.push(...m.inneschi.splice(i, 1)); },
  'camera dentro la portaerei': (m, t, f) => { f.inquadrature[2].da = [-8, 12, -30]; },
  'l\'apertura non finisce nel gioco': (m, t, f) => { delete f.inquadrature.at(-1).arrivo; f.inquadrature.at(-1).a = [0, 3, 14]; },
  'lo Zero guarda dalla parte sbagliata': m => { gruppo(m, 'zero_a').rotta = 323; },
}, 'op3-m3': {
  'gruppo che entra ma non era in attesa': m => { delete gruppo(m, 'zero_fronte').in_attesa; },
  'colpi della storia su una nave che non c\'è': m => { innesco(m, 'soryu_presa').allora[0].bersaglio = 'hiryu'; },
  'picchiatori che non si dividono': m => { gruppo(m, 'coda').quanti = 4; },
  'bomba buona contata dopo la seconda': m => { const p = innesco(m, 'prima_buona').se.di; p[1].di.almeno = 1; },
  'nessuno dice quando è tardi': m => { innesco(m, 'tardi').se.di[0].di[0].secondi = 900; },
  'gli Zero di fronte non entrano mai': m => { innesco(m, 'altri_due').se.secondi = 900; },
  'silenzio lungo in uscita': m => { innesco(m, 'non_restare').volte = 1; },
  'il compagno risponde dopo la fine': m => { m.obiettivi[0].riesce.di.pop(); m.obiettivi[0].riesce.di[1].sopra_m = 2500; },
} };

function guai(id, rompi) {
  const m = leggi(`missioni/${id}.json`), t = leggi(`testi/${id}.json`), f = leggi(`filmati/${id}.json`), operazione = operazioni.find(o => o.missioni.some(x => x.id === id)), scheda = operazione.missioni.find(x => x.id === id);
  rompi(m, t, f);
  const fermi = [...controllaMissione(m, t, scheda, operazione), ...controllaApertura(m, f)];
  return fermi.length ? fermi : verifica(m, t, scheda).guai;
}
const prove = Object.entries(GUASTI).flatMap(([id, guasti]) => Object.entries(guasti).map(([nome, rompi]) => [id, nome, rompi]));
const COMUNI = {
  'un ordine senza seconda variante': c => { delete c.testi['comune.radio.ordine_4_b']; },
  'una risposta senza portoghese': c => { delete c.testi['comune.radio.ordine_2'].pt; },
  'una risposta lunga come un discorso': c => { c.testi['comune.radio.ordine_6'].it = 'Va bene, allora io adesso rientro alla base e tu resta pure qui finché vuoi.'; },
  'una risposta a un ordine che non c\'è': c => { c.testi['comune.radio.ordine_7'] = c.testi['comune.radio.ordine_1']; },
};
// le operazioni da portaerei (formato 6): finché nessuna missione le usa si provano su op1-m4 fatta partire dalla Lexington
const PONTE = {
  'sul ponte con il formato di ieri': m => { m.formato = 5; },
  'in fila su un incrociatore': m => { m.giocatore.sul_ponte.nave = 'minneapolis'; },
  'un posto oltre la poppa': m => { gruppo(m, 'altri').sul_ponte.posto = 6; },
  'fuori dal ponte, di lato': m => { m.giocatore.sul_ponte.lato = -9; },
  'due aerei nello stesso posto': m => { gruppo(m, 'tre').sul_ponte.posto = 1; },
  'un giapponese sul ponte della Lexington': m => { gruppo(m, 'bettya').sul_ponte = { nave: 'lexington', posto: 5 }; delete gruppo(m, 'bettya').pos; },
  'in volo accanto a chi è sul ponte': m => { delete gruppo(m, 'tre').sul_ponte; gruppo(m, 'tre').accanto = { a: 'giocatore', scarto: [-30, 60, 6] }; },
  'un errore che nessuno dice': m => { innesco(m, 'prova_lso').se.errore = 'storto'; },
  'l\'ufficiale di segnalazione di un incrociatore': m => { innesco(m, 'prova_lso').se.nave = 'minneapolis'; },
  'un ponte socchiuso': m => { innesco(m, 'prova_lso').allora[0].stato = 'socchiuso'; },
};
const ponte = rompi => {
  const m = leggi('missioni/op1-m4.json'), operazione = operazioni.find(o => o.missioni.some(x => x.id === m.id));
  m.formato = 6;
  m.storici = [];
  [m.giocatore, ...['capo', 'tre', 'altri'].map(id => gruppo(m, id))].forEach((g, i) => { for (const k of ['pos', 'rotta', 'accanto']) delete g[k]; g.sul_ponte = { nave: 'lexington', posto: i }; });
  m.inneschi.push({ id: 'prova_lso', se: { tipo: 'sentiero', chi: 'giocatore', nave: 'lexington', errore: 'alto', da_m: 1200, a_m: 200, secondi: 2 }, allora: [{ tipo: 'ponte', nave: 'lexington', stato: 'chiuso' }] });
  rompi(m);
  return controllaMissione(m, leggi('testi/op1-m4.json'), operazione.missioni.find(x => x.id === m.id), operazione);
};
const comuni = rompi => { const c = leggi('testi/comune.json'); rompi(c); return controllaComuni(c); };
const sani = Object.keys(GUASTI).flatMap(id => guai(id, () => {})), sfuggiti = prove.filter(([id, , rompi]) => !guai(id, rompi).length).map(([id, nome]) => `${id}: ${nome}`);
sani.push(...comuni(() => {}), ...ponte(() => {})); sfuggiti.push(...Object.entries(PONTE).filter(([, rompi]) => !ponte(rompi).length).map(([nome]) => `ponte: ${nome}`), ...Object.entries(COMUNI).filter(([, rompi]) => !comuni(rompi).length).map(([nome]) => `testi comuni: ${nome}`));
if (sani.length || sfuggiti.length) { console.error('MISSIONI, controlli: FAIL', sani, sfuggiti); process.exit(1); }
console.log(`MISSIONI, controlli: PASS · ${prove.length + Object.keys(COMUNI).length + Object.keys(PONTE).length} guasti messi apposta, tutti trovati`);
