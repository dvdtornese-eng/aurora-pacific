class_name SchermataFinta
extends Control
## Una schermata finta per la prova del percorso: si comporta come quelle dell'interfaccia.

signal chiede(azione: StringName, dati: Dictionary)

var missione: Dictionary = {}
var esito: StringName = &""


func imposta_missione(d: Dictionary) -> void:
	missione = d


func imposta_esito(p: Partita) -> void:
	esito = p.esito


func premi(azione: StringName, dati: Dictionary = {}) -> void:
	chiede.emit(azione, dati)
