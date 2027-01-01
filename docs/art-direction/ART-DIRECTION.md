# Direzione artistica — documento guida

Vale sopra tutti gli altri documenti visivi. Se un documento di area (`docs/godot/g1/*`) dice altro, vale questo; se una scelta già giudicata in partita dice altro, vale la scelta giudicata (le regole fisse stanno nel registro delle richieste, sezioni «Regole fisse», «Effetti», «Schermo e menu»).

## 1. Visione
**«Kodachrome in movimento», con la cura di un prodotto commerciale.** Il Pacifico del 1942-45 come in una foto a colori d'epoca: luce tropicale dura, mare profondo, aria che si vede, metallo vissuto. Lo stile è **realismo stilizzato di qualità** (premium stylized realism): proporzioni e materiali veri, ma ogni elemento scelto e semplificato perché la scena si legga in mezzo secondo su un telefono.

Stilizzare vuol dire **togliere rumore**, non aggiungere cartone: meno dettagli piccoli, forme più chiare, colore governato. Mai «low poly per caso».

## 2. Esperienza da ottenere
Chi apre il gioco dal telefono deve pensare «è un gioco vero» prima di toccare: pagina, menu, primo decollo e primo abbattimento devono sembrare dello stesso studio. In volo l'immagine serve prima il gioco (dov'è il nemico, dov'è l'orizzonte), poi lo spettacolo.

## 3. I cinque pilastri
| | Pilastro | Che cosa vuol dire qui | Documento |
|---|---|---|---|
| A | Pacifico da cinema | Mare con onda lunga, barriere turchesi, isole alte e atolli, nuvole tropicali, foschia che dà la distanza, sole che si vede | `ENVIRONMENT-ART-GUIDE.md`, `LIGHTING-AND-ATMOSPHERE.md` |
| B | Aerei di qualità | Sagome riconoscibili a 1 km, proporzioni vere, vernice opaca vissuta, nessun bagliore metallico sulle ali | `VEHICLE-ART-GUIDE.md`, `MATERIAL-AND-TEXTURE-STANDARD.md` |
| C | Combattimento da cinema | Colpi minuscoli e dritti, esplosioni in quattro tempi, fumo che racconta il danno, scala coerente | `VFX-STYLE-GUIDE.md` |
| D | Mondo con l'aria | Strati: primo piano nitido, medio con foschia, lontano azzurrato; nuvole al largo; ombre delle nuvole sul mare | `LIGHTING-AND-ATMOSPHERE.md` |
| E | Presentazione da prodotto | Pagina, attesa, menu, HUD, transizioni con un solo linguaggio | `UI-VISUAL-IDENTITY.md`, `docs/web-experience/` |

## 4. Gerarchia visiva (cosa si vede per primo)
1. Il nemico e il segno rosso che lo indica. 2. L'orizzonte e l'assetto. 3. Il proprio aereo. 4. Il bersaglio della missione. 5. Terreno e mare. 6. Nuvole e cielo. 7. Interfaccia di contorno.
Contrasto e saturazione si spendono in quest'ordine: niente sullo sfondo può essere più acceso di un nemico.

## 5. Identità per famiglia
- **Ambiente**: blu profondi e turchesi, verdi scuri e vari, sabbia calda non bianca, cielo blu deciso allo zenit e chiaro all'orizzonte senza diventare latte.
- **Aerei**: vernice d'epoca opaca e stinta sopra, pulita sotto; insegne nitide; vetri con riflesso.
- **Combattimento**: lampi brevissimi, fuoco arancio che diventa fumo nero, flak a nuvoletta nera; niente scie gialle, niente coni o «stecchini».
- **Interfaccia**: strumenti d'epoca ridotti all'osso, un solo accento oro-ambra, rosso nemico, blu amico.

## 6. Accettabile / non accettabile
| Sì | No |
|---|---|
| Foto che regge accanto a una foto d'epoca dello stesso soggetto | «Per essere fatta da un'IA va bene» |
| Sole visibile, raggio verso la camera quando lo si guarda | Bloom che lava la scena, cielo bianco |
| Un aereo a 1.500 m è una sagoma scura su fondo chiaro | Mezzi che galleggiano, fuori scala o fuori epoca |
| Colpi sottili che spariscono subito | Traccianti gialli, linee spesse, colpi a cono |
| Segni a schermo sottili, trasparenti, rossi o blu | Verde o giallo nei segni, cartelli sopra la scena |
| Dettaglio che scende con la distanza senza salti | Righe, quadretti, dettaglio che salta, sfondo che trapassa |

Esclusi per scelta già fatta: shock diamonds, vapor cone, interior mapping, generazione WFC, bagliore metallico sulle ali, menu dall'aspetto anni '90.

## 7. Vincoli tecnici che la direzione accetta
- La versione che conta è quella **del browser su iPhone** (Compatibility/WebGL 2, 8 bit per canale, niente TAA/FXAA, niente nebbia a volume, SSR o compositor). Il computer può avere di più, mai un'altra identità.
- Ogni miglioria visiva ha la sua misura di costo (`docs/rendering/VISUAL-PROFILING-PROCEDURE.md`) e rispetta i tetti di `godot/CONTRATTI.md` §11.
- Giocabilità, motore e numeri di gioco non si toccano per ragioni estetiche.

## 8. Come si decide
Il giudizio finale è di chi dirige il progetto, guardando foto e partita, non codice. Si lavora per **scena campione** (`VERTICAL-SLICE.md`): prima una scena portata al livello, poi il resto.

Documenti collegati: `VISUAL-STYLE-GUIDE.md`, `COLOR-PALETTE.md`, `CAMERA-AND-CINEMATOGRAPHY.md`, `VISUAL-QUALITY-CHECKLIST.md`, `VISUAL-REFERENCE-BOARD.md`, `AUDIT-BASE.md`.
