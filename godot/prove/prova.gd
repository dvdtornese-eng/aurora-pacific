class_name Prova
extends RefCounted
## Base di ogni prova automatica. Un file `prova_*.gd` dentro prove/<area>/ la estende; i metodi che cominciano con `prova_` si
## eseguono da soli, ognuno su un oggetto nuovo. Possono usare `await`. Regola: si prova il codice vero, mai una sua copia.

var errori: Array[String] = []
var note: Array[String] = []
var controlli: int = 0
## un nodo vuoto nella scena viva, buttato via alla fine della prova: qui si montano le scene da provare
var radice: Node


func verifica(condizione: bool, messaggio: String) -> void:
	controlli += 1
	if not condizione:
		errori.append(messaggio)


func vicino(valore: float, atteso: float, scarto: float, messaggio: String) -> void:
	controlli += 1
	if not absf(valore - atteso) <= scarto:
		errori.append("%s: %s invece di %s (±%s)" % [messaggio, valore, atteso, scarto])


func uguale(valore: Variant, atteso: Variant, messaggio: String) -> void:
	controlli += 1
	if typeof(valore) != typeof(atteso) or valore != atteso:
		errori.append("%s: %s invece di %s" % [messaggio, valore, atteso])


## una misura da stampare nel resoconto (non è un controllo)
func nota(testo: String) -> void:
	note.append(testo)


func fotogrammi(quanti: int) -> void:
	for i: int in quanti:
		await radice.get_tree().process_frame
