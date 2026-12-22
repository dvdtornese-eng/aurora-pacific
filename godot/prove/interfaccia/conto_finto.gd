extends ServizioConto
## Un servizio d'account di comodo per provare la schermata: risponde quello che gli si dice, senza rete né disco.

var chi: String = ""
var dentro: bool = false
var codice: int = 200
var cosa_avvisa: String = ""
var lento: bool = false
var accessi: Array[Array] = []
var uscite: int = 0
var tentativi: int = 0
var in_classifica: Dictionary = {"codice": 401}

signal rispondi


func nome() -> String:
	return chi


func leggi_carriera() -> Dictionary:
	return DocumentoCarriera.vuoto()


func scrivi_carriera(_c: Dictionary) -> bool:
	return true


func accedi(utente: String, password: String) -> Dictionary:
	accessi.append([utente, password])
	if lento:
		await rispondi
	if codice != 200:
		return {"ok": false, "codice": codice}
	chi = utente
	dentro = true
	_metti(Stato.CONNESSO)
	return {"ok": true, "codice": 200}


func esci() -> void:
	uscite += 1
	dentro = false
	_metti(Stato.OSPITE)


func avviso() -> String:
	return cosa_avvisa


func collegato() -> bool:
	return dentro


func sincronizza() -> void:
	tentativi += 1


func passa(nuovo: Stato) -> void:
	_metti(nuovo)


func classifica() -> Dictionary:
	if lento:
		await rispondi
	return in_classifica
