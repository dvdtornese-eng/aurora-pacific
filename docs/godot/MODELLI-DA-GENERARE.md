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
| Saldo | 179 dopo il New Orleans (erano 214 il 22/12 alle 07:00 UTC) |
| Da lasciare | 30 |
| Spesa prevista ancora | 80: Nagara 35, Mark 13, n. 25 e n. 80 a 15 l'uno. Il sì di Davide alla spesa (scheda del 22/12) arriva a circa 160 in tutto |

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
| 1 | `minneapolis` | Incrociatore pesante classe New Orleans, uno per tutti | lungo 179,27; largo 18,82; pesca 5,92 | **fatto, 35** | `op1-m4`, `op1-s2`. Lo scafo dell'originale è circa un quarto troppo largo: si stringe nella ricetta |
| 2 | `nagara` | Incrociatore leggero classe Nagara, tre fumaioli, uno per tutti | lungo 162,1; largo 14,2; pesca 4,8 | 35 | `op1-m2`, `op3-m2` |
| 3 | `bomba_500` | Bomba AN-M64 da 500 libbre | lunga 1,503; diametro 0,360; alette 0,481 | 0: gratis nella Community, [«Depth Charge» di theanh75](https://www.meshy.ai/posts/Depth-Charge-019fbd5f-1487-758f-a4ad-7e08ac926376), da scaricare con un accesso | da lei si ricavano anche 100, 250 e 1000 libbre: stessa forma |
| 4 | `siluro_mk13` | Siluro d'aereo Mark 13 | lungo 4,09; diametro 0,569 | 15 | lo portano TBF e TBD |
| 5 | `bomba_250` | Bomba giapponese Tipo 99 n. 25 | lunga 1,727; diametro 0,292; alette 0,413 | 15 | la stessa forma fa la n. 6 da 60 kg: lunga 1,073; diametro 0,225 |
| 6 | `bomba_800` | Bomba perforante giapponese Tipo 99 n. 80 Mk 5 | lunga 2,426; diametro 0,410; corpo 1,324 | 15 | si deve distinguere dalla 250 |
| 7 | `trasporto` | Nave da carico tipo Kinryu Maru (era davvero a Wake) | lunga 145-147; larga 19,0; pesca [DA VERIFICARE] | 0: gratis nella Community, [«Second World War cargo ship» di dom111](https://www.meshy.ai/posts/second-world-war-cargo-ship-01a2289d-8d64-775a-a62f-5a5022f7f2b9), generico; da scaricare con un accesso | `op1-m2` |

Se la community ha già uno di questi con la licenza giusta, il suo costo passa al primo della lista qui sotto.

## Dopo, se avanzano crediti o arrivano gratis

| id | Mezzo | Misure vere (m) | Intanto |
|---|---|---|---|
| `d3a` | Aichi D3A1 «Val» | apertura 14,37; lungo 10,2; alto 3,85 | c'è un candidato CC BY 4.0 [su Sketchfab](https://sketchfab.com/3d-models/aichi-d3a-val-6f47d38de28b4a879481850b68bca501): va scaricato con un accesso |
| `petroliera` | Classe Cimarron (la Neosho era a Pearl Harbor) | lunga 168,55; larga 22,86; pesca 9,86 | passa e basta |
| `lexington` | USS Lexington (CV-2) | lunga 270,7; larga 32,8; ponte 264 × 32,3; pesca 9,9 | la Yorktown, ma il fumaiolo enorme si riconosce |
| `a5m` | Mitsubishi A5M4 «Claude» | apertura 11,0; lungo 7,56; alto 3,27 | lo Zero, ma la radio dice «carrello fisso» |
| `tbd` | Douglas TBD-1 Devastator | apertura 15,24; lungo 10,67; alto 4,6 | il TBF; candidato CC BY 4.0 [su Sketchfab](https://sketchfab.com/3d-models/douglas-tbd-devastator-5e8ae7e285d74f59b77fcbbd6a351f96) |
| `serbatoi_carburante`, `deposito_carburante` | Serbatoi di Sand Island, fusti e autobotte | non trovate [DA VERIFICARE] | fuoco e fumo; prima si guarda fra i modelli già pagati |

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
| `nagara` | [NH 77698, Yura, 1937](https://commons.wikimedia.org/wiki/File:Yura_NH_77698.jpg); [Kinu, 1931](https://commons.wikimedia.org/wiki/File:Japanese_cruiser_Kinu_in_1931.jpg) | [DA VERIFICARE sulla pagina: NHHC, dono privato]; dominio pubblico in Giappone |
| `bomba_500` | da cercare fra le foto US Navy del 1942 col carico degli SBD; la foto IWM (FRE 10195) e quelle Smithsonian della AN-M57 **non** si possono usare: non sono libere | [DA VERIFICARE] |
| `siluro_mk13` | [NH 84499, metà di sotto](https://commons.wikimedia.org/wiki/File:US_Navy_Mk_13_and_Mk_14_torpedoes_in_the_1940s.jpg); [Mark 13 al museo dell'Aeronautica USA](https://www.nationalmuseum.af.mil/Visit/Museum-Exhibits/Fact-Sheets/Display/Article/195866/mk-xiii-aerial-torpedo) | dominio pubblico |
| `d3a` | [D3A2 in volo](https://commons.wikimedia.org/wiki/File:Aichi_D3A2_bombers_in_flight.jpeg); [decollo dall'Akagi](https://commons.wikimedia.org/wiki/File:Akagi_Aichi_D3A_Indian_Ocean_raid.jpg) | dominio pubblico |
| `trasporto` | [China Maru, Australian War Memorial 303099](https://www.awm.gov.au/collection/C303099) [DA VERIFICARE il collegamento]; 80-G-K-1467 (Kinugawa Maru) solo se la nave è intera e a galla | dominio pubblico |
| `lexington` | [80-G-416362, dall'alto, 14/10/1941](https://en.wikipedia.org/wiki/File:USS_Lexington_(CV-2)_leaving_San_Diego_on_14_October_1941_(80-G-416362).jpg) | dominio pubblico (US Navy) |

## Dove finiscono

- Originali: sul Mac in `MODELLI 3D - AURORA PACIFIC/Meshy_2212/`, e per chi li lavora in `aurora-pacifico/godot-modelli/originali-mac/<id>/` fra i file del
  progetto, con `origine.txt` (foto, indirizzo, autore, licenza, impostazioni, crediti). Mai in git: superano il limite.
- Aerei: li prepara il thread degli aerei con `prepara_aereo.py`. Navi e ordigni: `prepara_nave.py` e `prepara_edificio.py`, poi `mezzi/navi/<id>/` e
  `mezzi/ordigni/<id>/`.
