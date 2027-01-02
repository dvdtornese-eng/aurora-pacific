extends Prova
## La giocabilità della Battaglia aperta vale in tutta la campagna, in tutte le 80 missioni. In alcune è regolata (le «regole»
## della missione): duello con un solo caccia che ti sta addosso, navi di scena che prendono i colpi di una volta.
## Qui sta l'elenco, perché nessuna cambi senza accorgersene.

const REGOLATE: Dictionary = {
	"op1-g2": {"duello_suoi": 1, "duello_chiama_m": 900},
	"op1-m3": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op10-m2": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op2-g2": {"duello_suoi": 1, "duello_chiama_m": 900, "navi_come_prima": true},
	"op2-m3": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op3-m1": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op4-g1": {"duello_suoi": 1, "duello_chiama_m": 900},
	"op4-m4": {"duello_suoi": 0, "duello_chiama_m": 1800, "navi_come_prima": true},
	"op5-g2": {"duello_suoi": 0},
	"op6-g1": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op6-g2": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op6-m3": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op7-g2": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op7-s2": {"navi_come_prima": true},
	"op8-g1": {"duello_suoi": 0},
	"op8-m3": {"duello_suoi": 0},
	"op9-g1": {"duello_suoi": 0},
	"op9-m1": {"duello_suoi": 0, "duello_chiama_m": 1800},
	"op9-m2": {"navi_come_prima": true},
	"op9-s1": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op9-s2": {"duello_suoi": 1, "duello_chiama_m": 1800},
}
const CHIAVI: Array[String] = ["duello_suoi", "duello_chiama_m", "navi_come_prima"]


func prova_tutta_la_campagna_ha_la_giocabilita_nuova_con_le_regolazioni_scritte() -> void:
	var viste: int = 0
	for nome: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if not nome.ends_with(".json"):
			continue
		var m: String = nome.get_basename()
		var dati: Dictionary = Campagna.missione(StringName(m)).duplicate(true)
		var b: Battaglia = Battaglia.new()
		b.missione = StringName(m)
		b.prepara(dati, 1)
		viste += 1
		var regole: Dictionary = dati.get("regole", {})
		var attese: Dictionary = REGOLATE.get(m, {})
		verifica(b.resistenza_nuova and b.limite_bot, m + ": resistenza e limite ai compagni")
		verifica(b.duello_vivo and b.duello_ravvicinato and b.comandi_facili and b.regole["acrobazie"] and b.regole["sensazioni"], m + ": duello, acrobazie, comandi e camera come nella Battaglia aperta")
		for k: String in CHIAVI:
			uguale(float(regole.get(k, -1)), float(attese.get(k, -1)), m + ": " + k)
		uguale(b.inseguimento.quanti, int(attese.get("duello_suoi", Inseguimento.SUOI)), m + ": quanti stanno addosso")
		uguale(b.navi.any(func(n: Nave) -> bool: return n.come_prima), bool(attese.get("navi_come_prima", false)), m + ": navi di scena")
	uguale(viste, 80, "tutte le missioni")
