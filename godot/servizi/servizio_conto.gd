@abstract
class_name ServizioConto
extends RefCounted
## Quello che il gioco sa di conto e carriera. Due realizzazioni: ServizioLocale (solo questo dispositivo, senza rete) e
## ServizioTornil (in più l'account di tornil.it). Leggere e scrivere la carriera non aspetta mai la rete.

enum Stato { OSPITE, CONNESSO, IN_CORSO, ERRORE, SCADUTO }

signal stato_cambiato(stato: Stato)
## la carriera è cambiata da fuori (account, altro dispositivo): chi la mostra la rilegge
signal carriera_cambiata

var stato: Stato = Stato.OSPITE


## il nome dell'account di questo dispositivo, "" per l'ospite
@abstract func nome() -> String

## sempre una copia
@abstract func leggi_carriera() -> Dictionary

## scrive sul dispositivo subito; all'account ci pensa poi. Falso se il disco non accetta
@abstract func scrivi_carriera(c: Dictionary) -> bool

## { "ok": bool, "codice": int }; codice = risposta del sito, 0 = nessuna, -1 = risposta strana
@abstract func accedi(utente: String, password: String) -> Dictionary

@abstract func esci() -> void

## "" oppure "riserva", "persa", "futura", "non_salvata", "non_uscito": cose da dire al giocatore
@abstract func avviso() -> String


## c'è una sessione aperta con l'account
func collegato() -> bool:
	return false


## manda e riceve adesso, senza far aspettare nessuno
func sincronizza() -> void:
	pass


## nel browser: riprende la sessione già aperta sul sito
func riprendi() -> void:
	pass


## i punti di carriera fra chi ha un account → { codice (401 = bisogna entrare), righe: [{ nome, punti }], mio }
func classifica() -> Dictionary:
	return {"codice": 401}


func chiudi() -> void:
	pass


func _metti(nuovo: Stato) -> void:
	if nuovo != stato:
		stato = nuovo
		stato_cambiato.emit(stato)
