class_name FaseProva
extends RefCounted
## Gli interruttori della fase di prova chiesta da Davide il 22/12, dopo la sua prima partita. Un posto solo: si spengono qui, tutti
## insieme, e solo quando lo dice lui. Il nucleo non legge questo file: riceve ogni cosa coi dati della missione.
## I danni al suo aereo li decide chi gioca, in Impostazioni («Danni dei nemici», spenta di partenza): spenta, i nemici lo colpiscono e si sente, ma
## l'aereo non si rompe e non va perduto nemmeno contro il mare, così si arriva in fondo a ogni missione.

## tutta la campagna si può scegliere, in qualunque ordine e anche dopo una sconfitta. Spento, le missioni si aprono una dopo l'altra (GDD, capitolo 8)
const CAMPAGNA_APERTA: bool = true
## nell'officina c'è il tasto «sblocca tutto (prova)»: spento di partenza, così punti e sblocchi si provano veri
const TASTO_SBLOCCA: bool = true


## ciò che la fase di prova aggiunge ai dati di una missione, prima di Partita.prepara
static func metti(missione: Dictionary) -> void:
	if bool(Impostazioni.leggi("gioco/danni_nemici")):
		missione.erase("senza_danni")
	else:
		missione["senza_danni"] = true


## la stessa scelta su una partita già cominciata (cambiata dalla pausa, o ripresa da un punto di prima)
static func applica(p: Partita) -> void:
	if p != null:
		p.metti_danni(bool(Impostazioni.leggi("gioco/danni_nemici")))
