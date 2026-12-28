# Piano

| Pezzo | Che cosa | File |
|---|---|---|
| 1 Tipi a rotazione | `rose` nello scenario (elenchi di tipi); `"tipo": "@nome"` ne prende uno per battaglia, senza ripetersi | `modi/atollo.gd`, `dati/modi/midway.json` |
| 2 Missioni nuove | compito `ricognizione` e partenza `dal_largo` nelle ondate; trasporto col compito `atterra` che c'è già; frasi | `nucleo/missione/ondate.gd`, `dati/modi/midway.json`, `testi.json` |
| 3 Basi | edifici, cannoni, carri, sbarco americano, ondate dalla pista «ovest», episodi | `dati/modi/midway.json` (isole: `ambiente.contorno`, altro thread) |

Un volo prende tutti i suoi tipi quando comincia, non a ogni ondata: così il telefono scarica e tiene in memoria solo quelli.
Principi: II (si estende ciò che c'è), III (telefono), V (niente finto) rispettati. Regole della partita: +1 a ogni pezzo.

# Compiti

- [ ] T1 misura di partenza: passo della partita, vuoti, peso, browser
- [ ] T2 `rose` + prova (tutti i tipi in poche battaglie, almeno 14 in una, stesso seme = stessi tipi)
- [ ] T3 ondate, ronde, cacciatori e assi coi tipi nuovi; partita lunga; consegna del pezzo 1
- [ ] T4 `ricognizione`, `dal_largo`, trasporto; frasi in sette lingue; prove; consegna del pezzo 2
- [ ] T5 basi, sbarco americano, episodi; prove; consegna del pezzo 3
- [ ] T6 `BATTAGLIA-APERTA.md` e registro aggiornati a ogni pezzo
