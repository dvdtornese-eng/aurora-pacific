# Modelli che mancano: da dove si prendono, misure, foto, costo

Scritto il 22/12/2026. Chi li aspetta: `docs/godot/g1/campagna/MODELLI-CHE-SERVONO.md` (missioni) e `dati/armi` (ordigni). Misure degli
altri mezzi: `docs/godot/modelli/misure-vere.json`. Licenze: `docs/godot/modelli/licenze.md`.

## Regole di Davide (18/12 e 22/12)

1. Prima i modelli gratuiti che altri utenti hanno messo nella community di Meshy, con una licenza che permette di ripubblicarli (CC0 o CC BY 4.0
   scritta sulla scheda): si salvano autore, indirizzo e licenza.
2. Poi image-to-3D da una foto del mezzo vero. Mai da un testo, mai con agenti, mai costruiti in codice.
3. Solo i crediti già pagati, niente acquisti. Ci si ferma quando il saldo resta a 30.

## Crediti

| | |
|---|---|
| Saldo | 89 il 22/12 alle 08:51 UTC (erano 214 alle 07:00). Spesi 125: New Orleans 35, Nagara 50 (due prove da 25), bomba Tipo 99 20, siluro Mark 13 20 |
| Da lasciare | 30 |
| Spesa prevista ancora | 0 per questo elenco. Il sì di Davide alla spesa (scheda del 22/12) arrivava a circa 160 in tutto |

Prezzi letti il 22/12 ([listino Meshy](https://docs.meshy.ai/en/api/pricing), [guida](https://help.meshy.ai/en/articles/16815622-how-many-credits-does-each-meshy-api-task-cost)):
Meshy 7.5 da una o più foto con texture 2K o 4K = 30, con geometria Ultra = 35; Smart Topology o Meshy 6 Lite con texture = 15.
Ultra per le navi, che si guardano da vicino; la versione da 15 basta per bombe e siluri.

## Aerei: niente crediti per ora

Il 22/12 alle 06:45 UTC Davide si è offerto di scaricarli: F4F, D3A, TBD e G3M da Sketchfab (CC BY 4.0), P-40, Ki-43, Ki-21, SB2C e PBY da cercare
fra i gratuiti di Meshy. Si genera un aereo solo se non arriva da lì; le misure e le foto di F4F e P-40 sono comunque qui sotto.

| id | Mezzo | Misure vere (m) | Costo se si genera |
|---|---|---|---|
| `f4f` | Grumman F4F-3/-4 Wildcat | apertura 11,58; lungo 8,76-8,80; alto 3,58 | 35 |
| `p40` | Curtiss P-40E Warhawk | apertura 11,38; lungo 9,68; alto 3,76 [DA VERIFICARE, altra fonte 3,25] | 35 |

## Navi e ordigni: ordine di generazione

| # | id | Mezzo | Misure vere (m) | Costo | Perché |
|---|---|---|---|---|---|
| 1 | `minneapolis` | Incrociatore pesante classe New Orleans, uno per tutti | lungo 179,27; largo 18,82; pesca 5,92 | **fatto, 35** | `op1-m4`, `op1-s2`. Preparato in Blender e nel gioco (`mezzi/navi/minneapolis`) |
| 2 | `nagara` | Incrociatore leggero classe Nagara, tre fumaioli, uno per tutti | lungo 162,1; largo 14,2; pesca 4,8 | **fatto, 50** | `op1-m2`, `op3-m2`. Dalla foto dell'Abukuma del 1941; la prova dall'Isuzu del 1944 aveva un elicottero inventato. Nel gioco (`mezzi/navi/nagara`) |
| 3 | `bomba_500` | Bomba AN-M64 da 500 libbre | lunga 1,503; diametro 0,360; alette 0,481 | **fatta, 0** | [«Depth Charge» di theanh75](https://www.meshy.ai/posts/Depth-Charge-019fbd5f-1487-758f-a4ad-7e08ac926376), CC0. La stessa forma fa `bomba_1000` (AN-M65) e `bomba_100` (AN-M30) |
| 4 | `siluro_mk13` | Siluro d'aereo Mark 13 | lungo 4,09; diametro 0,569 | **fatto, 20** | lo portano TBF e TBD. Nel gioco (`mezzi/ordigni/siluro_mk13`) |
| 5 | `bomba_250` | Bomba giapponese Tipo 99 n. 25 | lunga 1,727; diametro 0,292; alette 0,413 | **fatta, 20** | nel gioco (`mezzi/ordigni/bomba_250`); la stessa forma fa la n. 6 da 60 kg: lunga 1,073; diametro 0,225 |
| 6 | `bomba_800` | Bomba perforante giapponese Tipo 99 n. 80 Mk 5 | lunga 2,426; diametro 0,410; corpo 1,324 | **fatta, 0**: la forma della n. 25 | lunghezza e diametro stanno nello stesso rapporto (5,9): si distingue per misura e colori |
| 7 | `trasporto` | Nave da carico tipo Kinryu Maru (era davvero a Wake) | lunga 146; larga 19,0; pesca 8,2 [DA VERIFICARE] | **fatta, 0** | `op1-m2`. [«Second World War cargo ship» di dom111](https://www.meshy.ai/posts/second-world-war-cargo-ship-01a2289d-8d64-775a-a62f-5a5022f7f2b9), CC0, generica. Nel gioco (`mezzi/navi/trasporto`) |

Se la community ha già uno di questi con la licenza giusta, il suo costo passa al primo della lista qui sotto.

## Dopo, se avanzano crediti o arrivano gratis

| id | Mezzo | Misure vere (m) | Intanto |
|---|---|---|---|
| `d3a` | Aichi D3A1 «Val» | apertura 14,37; lungo 10,2; alto 3,85 | c'è un candidato CC BY 4.0 [su Sketchfab](https://sketchfab.com/3d-models/aichi-d3a-val-6f47d38de28b4a879481850b68bca501): va scaricato con un accesso |
| `a5m` | Mitsubishi A5M4 «Claude» | apertura 11,0; lungo 7,56; alto 3,27 | lo Zero, ma la radio dice «carrello fisso» |
| `tbd` | Douglas TBD-1 Devastator | apertura 15,24; lungo 10,67; alto 4,6 | il TBF; candidato CC BY 4.0 [su Sketchfab](https://sketchfab.com/3d-models/douglas-tbd-devastator-5e8ae7e285d74f59b77fcbbd6a351f96) |

## Fatti il 22/12 senza crediti, ricavati da originali che avevamo già

| id | Da che cosa | Dove serve | Che cosa resta approssimato |
|---|---|---|---|
| `shokaku` | la portaerei giapponese della Hiryu, allungata a 257,5 m, isola specchiata a dritta, due fumaioli | bersaglio di `op4-m3` | prua, piazzole e antenne generiche |
| `lexington` | la portaerei americana della Yorktown, allungata a 270,7 m, isola rimontata col fumaiolo lungo e piatto | `op1-m4`, `op2-g2`, `op2-m4`, `op2-s2` | cannoni generici, posizione degli ascensori |
| `shoho` | la Hiryu accorciata a 205,5 m, senza isola, due ascensori, ponte che finisce prima della prua | bersaglio di `op2-m3` e `op2-g1`; fa anche la gemella Zuiho in `op4-m3` | altezza del ponte e segni [DA VERIFICARE] |
| `essex` | la Yorktown allungata a 265,8 m e allargata, isola raccolta a dritta, tutta blu | `op7-m1` | manca l'ascensore sul bordo a sinistra |
| `mogami` | la Haruna rimpicciolita a 200,6 m, plancia e alberi abbassati, cinque torri doppie da 203 al posto delle quattro da 356 | bersaglio di `op3-s2`; fa anche Mikuma e, da lontano, gli altri incrociatori pesanti giapponesi (`op2`, `op3-s1`, `op4-s2`, `op6-g2`) | fumaiolo diritto e non inclinato, mancano catapulte e idrovolanti; posto delle torri [DA VERIFICARE] |
| `independence` | la Yorktown accorciata a 189,7 m, ponte di 169 x 22,3 m che lascia scoperta la prua, plancia piccola fuori bordo, quattro fumaioli | nave da difendere in `op7-m1` | fumaioli diritti e non a gomito, manca la gru; posizioni [DA VERIFICARE] |
| `casablanca` | la Independence accorciata a 156,1 m: ponte di 144,5 x 24,4 m, plancia piccola fuori bordo, nessun fumaiolo, piazzole più strette | portaerei di scorta: `op9-m4` (Samar), `op8-s1`, `op10-s1` | fianchi aperti (la vera li aveva chiusi), mancano i quattro sfoghi del fumo e il cannone di poppa; altezza del ponte e posizioni [DA VERIFICARE] |
| `yamato` | lo stesso originale della Haruna allungato a 263 m: tre torri triple, due torri da 155, fumaiolo inclinato, torre di comando più snella | Yamato e Musashi: `op9-m2`, `op9-m4`, `op10-m3` | torre di comando a pagoda e non a blocco, niente onda nel ponte, niente mitragliere del 1944; posizione delle torri [DA VERIFICARE] |
| `ncarolina` | la «Dreadnought Dawn» (la stessa dell'Arizona) portata a 222,1 m: tre torri triple, due fumaioli, sovrastrutture abbassate | corazzata accanto alla Enterprise: `op4-m1`; fa la South Dakota in `op4-m3` | torre di comando a traliccio e non a blocco, cannoni da 127 in torri singole, niente catapulte; tinte dell'agosto 1942 [DA VERIFICARE] |
| `mezzo_da_sbarco` | il Higgins generato il 18/12 con Meshy, 11 m, con la squadra a bordo | sbarchi: `op10-m1` | a Iwo Jima le prime ondate erano sui cingolati LVT; rampa stretta |
| `pby_ammarato` | l'aereo `mezzi/aerei/pby` posato sull'acqua, galleggianti giù: stessa forma e stesse immagini, nessun file in più | soccorso: `op10-s1` | eliche ferme; pescaggio [DA VERIFICARE] |
| `petroliera` | la nave da carico, con ponti e pompe da petroliera | `op1-s1` (Pat Doheny) | generica, non la classe Cimarron |
| `serbatoi_carburante` | un serbatoio della fabbrica di mattoni (CC0), tre in fila, con la rovina bruciata | `op1-g2`, `op3-g1`, `op3-m1`, `op3-m2` | misure vere [DA VERIFICARE] |
| `deposito_carburante` | i fusti del «Frontier Supply Depot» (CC0) e i sacchi di sabbia, con la rovina | `op1-g2`, `op3-g1`, `op3-m1` | disposizione inventata |
| città `tokyo_centro` | l'ala della fabbrica di mattoni: quattro palazzi da 3 a 8 piani | `op2-m1` | architettura generica d'anteguerra |
| città `pacifico` | casa, capanna, magazzino, ciminiera per i villaggi delle isole | tutte le mappe abitate | generici |

Le misure e le fonti stanno nelle ricette (`godot/strumenti/modelli/ricette/<id>.json`).

Bombe americane: AN-M30 da 100 libbre lunga 0,977, diametro 0,208; AN-M65 da 1000 libbre lunga 1,765, diametro 0,478, alette 0,645
([TM 9-1980, 1944](https://generalstaff.org/MAN/USA/TM009-1980_1944-11.pdf), [TM 9-1325-200](https://www.bulletpicker.com/pdf/TM-9-1325-200.pdf)).
Nel 1942 si usavano ancora le serie M31, M43 e M44, uguali nella forma. Bombe giapponesi:
[OP 1667](https://www.bulletpicker.com/pdf/OP-1667-V1.pdf), [TM 9-1985-4](http://michaelhiske.de/Allierte/USA/TManual/9_1985_4/Chap01/Section02/FIG_055.HTM).
Mark 13: [NHHC NH 84499](https://www.history.navy.mil/our-collections/photography/numerical-list-of-images/nhhc-series/nh-series/NH-84000/NH-84499.html).
Kinryu Maru: [navypedia](http://www.navypedia.org/ships/japan/jap_aux_aux_cr.htm). Nagara: [navypedia](http://www.navypedia.org/ships/japan/jap_cr_nagara.htm).

## Foto di riferimento

Qui sono scelte dalle pagine, **non guardate**: chi genera le apre e tiene solo quella col mezzo intero, di tre quarti, senza uomini, cavalletti,
altri mezzi o didascalie. Meglio una foto sola buona che tre diverse; più foto solo se sono dello stesso esemplare.

| id | Foto | Licenza |
|---|---|---|
| `f4f` | [in volo, febbraio 1942, 2494 × 1860](https://commons.wikimedia.org/wiki/File:Grumman_F4F_Wildcat_in_flight,_February_1942.jpg); [80-G-7026, F4F-4 in volo](https://commons.wikimedia.org/wiki/File:Grumman_F4F-4_Wildcat_of_VF-41_in_flight,_in_early_1942_(80-G-7026).jpg); [NH 97483, di fronte](https://commons.wikimedia.org/wiki/File:Grumman_F4F-3_Wildcat_front_view,_in_1942-1943_(NH_97483).jpg) | dominio pubblico (US Navy) |
| `p40` | [P-40E in volo, US Air Force](https://www.af.mil/News/Photos/igphoto/2000595313); foto Smithsonian dello stesso P-40E da più lati, su Commons «Curtiss P-40E Warhawk (Kittyhawk IA) - DPLA» | dominio pubblico; CC0 |
| `minneapolis` | [80-G-10115, New Orleans in mare, 8/7/1942](https://www.history.navy.mil/our-collections/photography/numerical-list-of-images/nara-series/nara--80-g-01-29-999/80-g-7001-12000/80-g-10115-uss-new-orleans--ca-32-.html); [NH 97682, Astoria, 8/7/1942](https://www.ibiblio.org/hyperwar/OnlineLibrary/photos/sh-usn/usnsh-a/ca34.htm) | dominio pubblico (US Navy) |
| `nagara` | **usata**: Abukuma nel 1941, [Abukuma cl1941](https://commons.wikimedia.org/wiki/File:Abukuma_cl1941.jpg), dominio pubblico [DA VERIFICARE che sia lo stesso scatto]; [NH 77698, Yura, 1937](https://commons.wikimedia.org/wiki/File:Yura_NH_77698.jpg); [Kinu, 1931](https://commons.wikimedia.org/wiki/File:Japanese_cruiser_Kinu_in_1931.jpg) | [DA VERIFICARE sulla pagina: NHHC, dono privato]; dominio pubblico in Giappone |
| `bomba_500` | da cercare fra le foto US Navy del 1942 col carico degli SBD; la foto IWM (FRE 10195) e quelle Smithsonian della AN-M57 **non** si possono usare: non sono libere | [DA VERIFICARE] |
| `bomba_250`, `bomba_800` | **usata**: [Type 99 No. 25 Ordinary Bomb Model 1](https://commons.wikimedia.org/wiki/File:Type_99_No._25_Ordinary_Bomb_Model_1.jpg), dal manuale «Japanese Explosive Ordnance» della tipografia del governo USA, metà di sinistra scontornata. La foto a colori delle repliche al Pacific Aviation Museum è CC BY-SA: non si usa | dominio pubblico |
| `siluro_mk13` | **usata**: [NH 84499, metà di sotto, scontornata](https://commons.wikimedia.org/wiki/File:US_Navy_Mk_13_and_Mk_14_torpedoes_in_the_1940s.jpg); [Mark 13 al museo dell'Aeronautica USA](https://www.nationalmuseum.af.mil/Visit/Museum-Exhibits/Fact-Sheets/Display/Article/195866/mk-xiii-aerial-torpedo) | dominio pubblico |
| `d3a` | [D3A2 in volo](https://commons.wikimedia.org/wiki/File:Aichi_D3A2_bombers_in_flight.jpeg); [decollo dall'Akagi](https://commons.wikimedia.org/wiki/File:Akagi_Aichi_D3A_Indian_Ocean_raid.jpg) | dominio pubblico |
| `trasporto` | [China Maru, Australian War Memorial 303099](https://www.awm.gov.au/collection/C303099) [DA VERIFICARE il collegamento]; 80-G-K-1467 (Kinugawa Maru) solo se la nave è intera e a galla | dominio pubblico |
| `lexington` | [80-G-416362, dall'alto, 14/10/1941](https://en.wikipedia.org/wiki/File:USS_Lexington_(CV-2)_leaving_San_Diego_on_14_October_1941_(80-G-416362).jpg) | dominio pubblico (US Navy) |

## Dove finiscono

- Originali: sul Mac in `MODELLI 3D - AURORA PACIFIC/Meshy_2212/`, e per chi li lavora in `aurora-pacifico/godot-modelli/originali-mac/<id>/` fra i file del
  progetto, con `origine.txt` (foto, indirizzo, autore, licenza, impostazioni, crediti). Mai in git: superano il limite.
- Aerei: li prepara il thread degli aerei con `prepara_aereo.py`. Navi e ordigni: `prepara_nave.py` e `prepara_edificio.py`, poi `mezzi/navi/<id>/` e
  `mezzi/ordigni/<id>/`.
