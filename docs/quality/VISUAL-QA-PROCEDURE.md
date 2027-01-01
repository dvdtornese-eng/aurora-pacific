# Procedura di controllo visivo

Vale per ogni cambiamento visivo grande (scena, mezzo, effetto, luce, schermata, pagina). Gli attrezzi e i dettagli stanno nella skill `art-direction-review`; il giudizio riga per riga in `docs/art-direction/VISUAL-QUALITY-CHECKLIST.md`.

## Gli undici passi
1. **Cattura lo stato attuale**: foto dei giri su `main` (`bash .claude/skills/art-direction-review/scripts/foto-giro.sh ultimo /tmp/prima main`) o foto locali alle stesse inquadrature.
2. **Nomina il problema** in una frase, guardando la foto.
3. **Trova la causa**: geometria · materiale · luce · camera · shader · effetto · pagina web.
4. **Confronta** con la direzione artistica (pilastro, gerarchia visiva, documento del tipo).
5. **Priorità**: P1 leggibilità o difetto tecnico visibile · P2 identità (colore, luce, stile) · P3 rifinitura.
6. **Cambia** (l'agente fisso dell'area).
7. **Cattura il dopo** dalle stesse inquadrature e dispositivi.
8. **Affianca** prima e dopo nella stessa immagine, stessa misura.
9. **Piattaforme**: `CROSS-PLATFORM-VISUAL-QA.md`.
10. **Misura il costo**: `docs/rendering/VISUAL-PROFILING-PROCEDURE.md`.
11. **Registra**: esito della lista, numeri, foto (nei file del progetto, non nel repository pubblico) e cosa resta da far giudicare.

## Che cosa si guarda
Composizione · sagome · luce · colore · materiali · geometria · texture · profondità dell'aria · effetti · animazione · coerenza dell'interfaccia · leggibilità · costo. Una scena che funziona non è per questo accettabile.

## Dove stanno le foto
Nel repository solo i fogli generati dalle prove (niente foto pesanti nuove). Prima/dopo di un lavoro: file del progetto, cartella del lavoro.

## Chi decide
L'agente `direttore-arte` dà l'esito tecnico; il giudizio finale lo dà chi dirige, giocando.
