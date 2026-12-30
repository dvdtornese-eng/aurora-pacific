# Compatibilità dei browser

Solo risultati di prove eseguite, con data e motore. «Non provato» vuol dire non provato.

| Browser / apparecchio | Stato | Prova | Data |
|---|---|---|---|
| Safari su Mac (vero, runner macOS di GitHub) | **funziona**: parte, cielo visibile, sei tappe senza rossi | lavori «Browser safari mac» e «… giro», run 52665589782 di «Prove Godot» | 30/12/2026 |
| WebKit iPhone di lato 844×390 (Playwright, emulato) | **funziona** nelle sei tappe | lavoro «Browser webkit iphone-lato giro», stesso run | 30/12/2026 |
| WebKit iPad di lato (emulato) | **funziona** nelle sei tappe | lavoro «Browser webkit ipad-lato giro», stesso run | 30/12/2026 |
| WebKit iPhone in piedi 390×844, iPad in piedi | provati in giri precedenti (`prova-browser.mjs --formati iphone,ipad`) | non nel run di riferimento `[DA VERIFICARE]` | — |
| Chromium (Playwright) | usato per le prove locali della pagina (`prova-pagina.mjs`) e del gioco | non rappresenta Safari | — |
| **iPhone vero (iOS Safari)** | **non provato** da noi; è il dispositivo con cui si gioca | serve la foto «Misure» (`?misura=1`) da chi gioca | — |
| iPad vero | non provato | — | — |
| Chrome su computer | non provato come prova dedicata (Chromium sì) | — | — |
| Edge | non provato | — | — |
| Firefox | non provato | tetto di peso di partenza più stretto, come Safari | — |
| Android (Chrome) | non provato | — | — |

## Come si aggiorna
Dopo ogni giro o prova: riga con esito, nome del lavoro o comando, data. Un browser nuovo entra solo con una prova eseguita. Foto dei giri: `bash .claude/skills/art-direction-review/scripts/foto-giro.sh`.
