# Bilancio del render sui telefoni e tablet

Oggi telefoni e tablet giocano **nel browser** (profilo `web`, Compatibility). Le app native (profilo `mobile`, renderer Mobile) sono pronte nei preset ma ferme: questo documento vale per entrambe, con la colonna giusta. Nessun numero qui è stato misurato su un apparecchio vero `[DA VERIFICARE]`: sono tetti di partenza dai collaudi nel cloud e dai pesi dei file.

## Profili per apparecchio
| Apparecchio | Profilo | Obiettivo | Note |
|---|---|---|---|
| iPhone (Safari, Home) | `web` | 30 fps fissi in battaglia | gioca soprattutto lui: è il riferimento |
| iPad | `web` | 60 fps, 30 nei momenti pieni | si presenta come «Macintosh»: `PaginaWeb.e_ipad()` |
| Android telefono | `web` | 30 fps | mai provato |
| Android tablet | `web` | 30-60 fps | mai provato |
| App native future | `mobile` / `low` | 60 fps | renderer Mobile: niente SSAO, bagliore tagliato a 2,0 |

## Voci di costo e tetti
| Voce | Tetto `web` | Da dove | Perché |
|---|---|---|---|
| Pixel 3D | scala 0,75 → 0,5 a gradini, DPR ≤ 2 | `risoluzione.gd`, `pagina.js` | il riempimento è il primo limite sulle GPU dei telefoni |
| Comandi di disegno | ~100-130 in battaglia oggi; tetto di lavoro 150 `[DA VERIFICARE]` | collaudi del 29/12 | nel browser ogni chiamata costa CPU |
| Triangoli in vista | ~160 mila oggi; tetto di lavoro 250 mila | idem | — |
| Shader | i più cari: terreno (primo a terra) e vernice dei mezzi (primo in quota) | memoria «costo GPU» | meno letture di texture per pixel (via `leggero`) |
| Texture in memoria | tetto 1024 px per mezzo, tetti per pacchetto in `CONTRATTI.md` §11 | `rilievi.mjs`, `impacchetta.mjs` | su iPhone conta la memoria aperta, non il download |
| Ombre | 2 cascate, 600 m, atlante 2048 nel Mobile | profili | — |
| Particelle | 1500, densità 0,75 | profili | — |
| Luci dei lampi | 2 | profili | ogni luce in più costa su tutti gli oggetti che tocca |
| Post | niente bagliore nel web, nessuna passata a schermo intero nuova senza misura | `cielo.gd` | banda di memoria |

## Calore e batteria
- Il ritmo fisso a 30 fps su iPhone esiste anche per non scaldare: non toglierlo per «più fluidità».
- A gioco fermo (menu, pausa, app in secondo piano) niente deve disegnare più del necessario; la pagina ferma il gioco quando non è visibile.
- La scala 3D che scende da sola non risale mentre si combatte (la nitidezza che va e viene si nota).
- Prova lunga di memoria e calore: `godot-prova-lunga.yml` / skill `ccgs-soak-test`.

## Ordine dei tagli quando si sfora
1. mezzi a terra lontani, 2. verde (piante, densità), 3. particelle e luci dei lampi, 4. scala 3D (già automatica). **Mai** togliere mezzi vicini o cambiare l'esito della partita.

## Come si controlla
`VISUAL-PROFILING-PROCEDURE.md`; foto «Misure» (`?misura=1`) da un iPhone vero: è l'unica che conferma questi tetti.
