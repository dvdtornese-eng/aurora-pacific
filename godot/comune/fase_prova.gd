class_name FaseProva
extends RefCounted
## Gli interruttori della fase di prova chiesta da Davide il 22/12, dopo la sua prima partita. Un posto solo: si spengono qui, tutti
## insieme, e solo quando lo dice lui. Il nucleo non legge questo file: riceve ogni cosa coi dati della missione.

## i nemici lo colpiscono e si sente, ma il suo aereo non si rompe e non va perduto nemmeno contro il mare: così si arriva in fondo a ogni missione
const SENZA_DANNI: bool = true
## tutta la campagna si può scegliere, in qualunque ordine e anche dopo una sconfitta. Spento, le missioni si aprono una dopo l'altra (GDD, capitolo 8)
const CAMPAGNA_APERTA: bool = true
## nell'officina c'è il tasto «sblocca tutto (prova)»: spento di partenza, così punti e sblocchi si provano veri
const TASTO_SBLOCCA: bool = true


## ciò che la fase di prova aggiunge ai dati di una missione, prima di Partita.prepara
static func metti(missione: Dictionary) -> void:
	if SENZA_DANNI:
		missione["senza_danni"] = true
	else:
		missione.erase("senza_danni")
