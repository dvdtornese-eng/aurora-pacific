// Aurora Squadron: Pacific 1942 — i numeri che ogni aereo del giocatore porta nella SIMULAZIONE (12/12, piano del grande
// aggiornamento, W1). Solo dati: niente three.js, niente Math, niente tempo del browser (regole di src/sim/). Tutto il
// resto dell'aereo (modello, tettuccio, eliche, canne, cabina, catalogo, crediti) sta nella sua scheda in src/aerei/;
// strumenti/controlla-aerei.mjs controlla che ogni scheda abbia qui la sua riga e viceversa.
//
// (6/12, Davide: «la possibilità di cambiare aerei in base al punteggio accumulato») Ogni aereo cambia i numeri di
// REGOLE (sim/volo.js) con un fattore: vel (velocità di crociera, turbo, freno e massima), beccheggio e virata (quanto
// in fretta gira), danno (dei suoi colpi: più mitragliatrici o un cannone), corazza (il danno che prende: sotto 1 incassa
// di più). Il P-51D è il riferimento (tutti 1): con lui le partite restano identiche a prima.
// Numeri di gioco, scelti per la prova [DA VERIFICARE con Davide]: ogni aereo guadagna qualcosa e perde qualcosa,
// quelli che si aprono più tardi un po' più forti. Quali aerei si possono scegliere e con quanti punti lo dice la scheda
// (src/aerei/, catalogo). Cambiare un numero qui cambia la simulazione: VERSIONE_REGOLE sale (src/registro.js).
// Da W7 (armi d'attacco) qui arrivano anche piloni e carichi.
export const AEREI = {
  p51: { vel: 1, beccheggio: 1, virata: 1, danno: 1, corazza: 1, ruote: 2.44 },
  f4u: { vel: 1, beccheggio: 1.04, virata: 1.06, danno: 1.1, corazza: 0.9, ruote: 2.22 },      // F4U Corsair: agile, sei .50
  p38: { vel: 1.05, beccheggio: 0.95, virata: 0.92, danno: 1.4, corazza: 0.85, ruote: 2.21 },  // P-38 Lightning: veloce, armi nel muso
  p47: { vel: 1.03, beccheggio: 0.92, virata: 0.9, danno: 1.5, corazza: 0.6, ruote: 2.43 },    // P-47 Thunderbolt: otto .50, incassa
};
AEREI.jfight = { vel: 0.95, beccheggio: 1.08, virata: 1.12, danno: 1.4, corazza: 1.3, ruote: 2.1 };   // Japanese Fighter (16/12): caccia leggero giapponese, agile, poca corazza, armi leggere [DA VERIFICARE] numeri e ruote (stimate, carrello a codice)
AEREI.a6m = { vel: 0.9, beccheggio: 1.15, virata: 1.2, danno: 1.2, corazza: 1.6, ruote: 2.06 };   // A6M Zero (16/12): leggerissimo, molto agile e veloce in virata, poca corazza, due cannoni da 20 mm e due mitragliatrici: danno medio-basso [DA VERIFICARE] numeri e ruote (stimate dal fondo delle ruote del modello)
AEREI.sbd = { vel: 0.84, beccheggio: 0.92, virata: 0.85, danno: 0.7, corazza: 0.7, ruote: 2.28 };   // SBD Dauntless (16/12): bombardiere in picchiata, robusto e lento [DA VERIFICARE con Davide; ruote stimato]
AEREI.tbf = { vel: 0.86, beccheggio: 0.8, virata: 0.78, danno: 0.7, corazza: 0.55, ruote: 2.26 };   // TBF Avenger (16/12): siluratore pesante e robusto, lento, danno medio. ruote: fondo delle ruote misurato sul modello (2,23 m) [DA VERIFICARE con prova-atterraggio-browser.mjs]; gli altri numeri sono stime [DA VERIFICARE]
// (16/12) i quattro aerei nuovi (tbf, sbd, a6m, jfight): `vel` e `danno` tarati sui dati storici, compressi verso 1 come per gli altri (velocità massima vera rispetto al P-51D, 437 mph: TBF-1C 275, SBD-3 255, A6M2 331, caccia pesante giapponese ~380; armi: TBF 2×.50+1×.30, SBD 2×.50, A6M 2 cannoni da 20 mm, caccia giapponese 4 cannoni da 20 mm). `ruote` misurato con prova-atterraggio-browser.mjs misura. Il resto resta [DA VERIFICARE] con Davide
AEREI.f6f = { vel: 1, beccheggio: 1, virata: 1.0, danno: 1.0, corazza: 1.0, ruote: 2.53 };   // F6F Hellcat (17/12, modello di Meshy dal 18/12): numeri di gioco [DA VERIFICARE]; ruote = fondo delle ruote del carrello di Meshy (2,47-2,52 m)
AEREI.b25 = { vel: 0.85, beccheggio: 0.72, virata: 0.7, danno: 1.4, corazza: 0.5, ruote: 2.13 };   // B-25 Mitchell (18/12, modello di Meshy): bombardiere medio bimotore, lento e robusto, otto .50 nel muso. Velocità vera 272 mph contro i 437 del P-51D, compressa come TBF e SBD. ruote = fondo delle ruote del modello (2,13 m). [DA VERIFICARE con Davide e con la prova di atterraggio]
AEREI.c47 = { vel: 0.80, beccheggio: 0.62, virata: 0.62, danno: 0.3, corazza: 0.6, ruote: 1.88 };   // C-47 Skytrain (18/12, modello di Meshy): trasporto bimotore, lento e robusto, senza armi vere (una mitragliatrice simbolica). Velocità vera 224 mph contro i 437 del P-51D, compressa come B-25 e G4M. ruote = fondo delle ruote del modello (1,88 m). [DA VERIFICARE con Davide e con la prova di atterraggio]
AEREI.g3m = { vel: 0.84, beccheggio: 0.74, virata: 0.7, danno: 0.5, corazza: 1.4, ruote: 2.73 };   // G4M Betty (18/12, modello di Meshy): bombardiere bimotore a lungo raggio, lento e fragile (senza serbatoi autosigillanti), una mitragliatrice da 7,7 mm nel muso. Velocità vera 266 mph contro i 437 del P-51D, compressa come TBF e SBD. ruote = fondo delle ruote del modello (2,73 m). [DA VERIFICARE con Davide e con la prova di atterraggio]
// (18/12) varianti e aereo nuovo dai tre modelli Meshy di Davide (thread «caccia Meshy che mancano»). p47d e a6m46 sono lo STESSO aereo di p47 e a6m con un altro
// modello: stessi numeri di volo (`...AEREI.p47`), solo `ruote` è del loro modello. rustwing è un aereo nuovo: numeri da caccia radiale d'anteguerra [DA VERIFICARE con Davide]
AEREI.p47d = { ...AEREI.p47, ruote: 2.144 };   // ruote: fondo delle ruote misurato sul carrello di p47d (carrello-controllo.mjs --misura); il resto = p47
AEREI.a6m46 = { ...AEREI.a6m, ruote: 2.35 };   // ruote: misurato sul carrello di a6m46 (gambe più lunghe di a6m: 2,06); il resto = a6m
AEREI.rustwing = { vel: 0.88, beccheggio: 1.05, virata: 1.08, danno: 0.9, corazza: 1.1, ruote: 2.56 };   // [DA VERIFICARE] numeri di volo (ruote misurato sul carrello)
// i campi che ogni riga deve avere (strumenti/controlla-aerei.mjs)
export const CAMPI_SIM = ['vel', 'beccheggio', 'virata', 'danno', 'corazza', 'ruote']
// ruote: metri dall'origine del modello al fondo delle ruote del carrello giù (si misura con strumenti/prova-atterraggio-browser.mjs misura):
// a terra l'aereo sta a questa quota sul suolo (regole 28);
