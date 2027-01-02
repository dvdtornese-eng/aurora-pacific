# Piano

| Dove | Che cosa |
|---|---|
| `nucleo/nave.gd`, `missione/navigazione.gd` | profondità (`quota_m`, `quota_voluta`), `immersa()`, posa sotto il mare, affondamento di poppa |
| `nucleo/agenti/sommergibili.gd` (nuovo) | stati crociera, immerge, avvicina, fuga, emerge; siluri; cariche; rientro |
| `nucleo/agenti/flotta.gd`, `schiera.gd` | cacciatorpedinieri a caccia; chi è immerso non è un bersaglio |
| `nucleo/battaglia.gd`, `combattimento/balistica.gd`, `interfaccia/hud/obiettivi.gd` | colpi, siluri, aiuto al tiro e obiettivi ignorano chi è immerso |
| `effetti/sommergibili.gd` (nuovo), `effetti.gd`, `oceano/oceano.gd` | periscopio, aria mentre scende e sale, colonna delle cariche, scia dello scafo che si spegne sotto |
| `dati/modi/midway.json`, `modi/atollo.gd`, `dati/volo/tiro.json` | le quattro unità, dove e come |
| `mezzi/navi/gato`, `mezzi/navi/i15`, `strumenti/modelli/ricette` | modelli dagli originali Meshy |

Controlli: `prova_sommergibili`, le prove delle navi e dell'atollo, struttura, regole. L'esito delle partite cambia: alza `VERSIONE_REGOLE`.
Numeri (distanze, tempi, danni) in cima a `sommergibili.gd`: sono scelte di gioco, si tarano dopo che è stato giocato.
