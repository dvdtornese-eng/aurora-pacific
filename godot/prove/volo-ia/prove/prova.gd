class_name Prova
extends RefCounted
## Base di ogni prova automatica: estendi, scrivi metodi che iniziano con «prova_», usa verifica() e vicino().

var errori: Array[String] = []
var note: Array[String] = []
var controlli: int = 0


func verifica(condizione: bool, messaggio: String) -> void:
	controlli += 1
	if not condizione:
		errori.append(messaggio)


func vicino(valore: float, atteso: float, scarto: float, messaggio: String) -> void:
	controlli += 1
	if absf(valore - atteso) > scarto:
		errori.append("%s: %s invece di %s (±%s)" % [messaggio, valore, atteso, scarto])


## una misura da stampare nel resoconto (non è un controllo)
func nota(testo: String) -> void:
	note.append(testo)
