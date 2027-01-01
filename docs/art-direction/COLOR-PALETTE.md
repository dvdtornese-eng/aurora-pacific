# Tavolozza

I valori sono **tinte di riferimento per superfici ben illuminate a mezzogiorno**, misurate sullo schermo dopo tonemap: non colori da scrivere tali e quali in un materiale. Nel codice ogni colore passa da `da_foto()`/`al_motore()` (`godot/comune/colore.gdshaderinc`), altrimenti nel browser esce scuro o con i bordi chiari. Le vernici esatte di ogni mezzo restano `[DA VERIFICARE]` sulle fonti storiche.

## Ambiente
| Elemento | Primario | Secondario | Uso e limiti |
|---|---|---|---|
| Mare profondo | `#0B2E4A` | cielo riflesso all'orizzonte | quasi nero guardando in basso |
| Mare sul reef | `#2FA7A0` | `#5CC3B5` sulle secche | solo dove il fondo è sotto i 15 m |
| Schiuma | bianco caldo `#EDEBE4` | — | una delle poche cose bianche |
| Cielo allo zenit | `#2B5F9E` | — | mai azzurro pastello |
| Orizzonte | `#B9CCD6` | più caldo verso il sole | non deve diventare bianco latte |
| Nuvole | base grigio-azzurra `#8E9DAD`, cima `#F2F0EA` | bordo al sole | il bianco pieno solo sul bordo illuminato |
| Giungla | `#3C4A24` | `#2C3A1E`, `#55602F` | varia a chiazze; mai verde prato |
| Sabbia corallina | `#D8CBB0` | bagnata `#B5A78A` | non bianca |
| Roccia vulcanica | `#4A4540` | `#6B625A` | — |

## Mezzi (punti di partenza)
| Elemento | Tinta |
|---|---|
| US Navy 1942, sopra / sotto | `#5B6B78` / grigio chiaro `#B8BCBC` |
| US Navy 1944 | blu notte `#1E2A3A` |
| Giappone 1941-42 | grigio-verde chiaro `#A9A98F`, cofano nero |
| Giappone dal 1943 | verde scuro `#33402F` sopra |
| Metallo nudo | solo dove la vernice manca; mai lucido a specchio |

## Combattimento
| Elemento | Tinte | Regola |
|---|---|---|
| Lampo | bianco caldo, 1 fotogramma | piccolo |
| Palla di fuoco | `#FFD9A0` → `#FF8A2A` → `#B23A12` | sotto il secondo |
| Fumo di fuoco | `#1A1714` → `#3A3632` | il nero prevale dopo 1 s |
| Fumo d'olio / benzina | grigio `#6E6A66` / bianco sporco `#CFCBC4` | racconta il danno |
| Flak | nuvoletta `#1F1D1B`, cuore arancio | — |
| Colpi del giocatore | scia chiarissima e breve | **mai gialla** |

## Schermo (HUD e menu)
Valori **reali del codice**: `godot/interfaccia/tema/tema_ui.gd` (unica fonte; chi disegna l'interfaccia chiede `TemaUI.nemico()` e `TemaUI.amico()`, che cambiano col modo per daltonici).

| Ruolo | Costante | Valore | Dove sì | Dove no |
|---|---|---|---|---|
| Nemico | `ROSSO` | `#FF5A3D` (daltonici `#FF9F1C`) | rombo, barra, freccia, allarmi | mai per decorare |
| Amico | `BLU_AMICO` | `#5AA0FF` (daltonici `#56B4E9`) | quadrato, barra | — |
| Accento | `AMBRA` | `#FFB53D` | azione principale (VOLA, FUOCO), lancette, tempo | non nei segni dei mezzi |
| Fondo dei pannelli | `INCHIOSTRO` | `#14222B` velato | pannelli, tasti | — |
| Carta | `CARTA` | `#E9E6D3` | briefing, menu, carte | sopra la scena in volo (vedi `UI-VISUAL-IDENTITY.md`) |

**Vietati a schermo**: verde e giallo nei segni, linee gialle, marrone o rosso dominanti nei menu.

## Rapporti fra colori
- Caldo vicino al sole, freddo nell'ombra e lontano.
- La saturazione cala con la distanza (l'aria «mangia» il colore, non lo sbianca).
- I segni a schermo sono gli unici colori pieni sopra la scena: per questo restano sottili.
