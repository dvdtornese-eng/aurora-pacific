extends Prova
## Davide, 29/12: la giocabilità della Battaglia aperta vale in tutta la campagna, in tutte le 80 missioni. In venti è regolata (le «regole»
## della missione): duello con un solo caccia che ti sta addosso, navi di scena che prendono i colpi di una volta, aerei duri come prima.
## Qui sta l'elenco, perché nessuna cambi senza accorgersene.

const REGOLATE: Dictionary = {
	"op1-g2": {"duello_suoi": 1, "duello_chiama_m": 900},
	"op1-m3": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op1-m4": {},
	"op10-m2": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op2-g2": {"duello_suoi": 1, "duello_chiama_m": 900, "navi_come_prima": true},
	"op3-m1": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op4-g1": {"duello_suoi": 1, "duello_chiama_m": 900},
	"op4-m4": {"duello_suoi": 1, "duello_chiama_m": 1800, "navi_come_prima": true},
	"op6-g2": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op6-m3": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op7-g2": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op7-m2": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op7-s2": {"navi_come_prima": true},
	"op8-s1": {"resistenza_aerei": 1.0},
	"op8-s2": {"resistenza_aerei": 1.0},
	"op9-m1": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op9-m2": {"navi_come_prima": true},
	"op9-m3": {"resistenza_aerei": 1.0},
	"op9-s1": {"duello_suoi": 1, "duello_chiama_m": 1800},
	"op9-s2": {"duello_suoi": 1, "duello_chiama_m": 1800},
}
const CHIAVI: Array[String] = ["duello_suoi", "duello_chiama_m", "navi_come_prima", "resistenza_aerei"]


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
		uguale(b.duello_ravvicinato, m != "op1-m4", m + ": duello (in op1-m4 non ci sono caccia nemici: cambierebbe solo la coda ai bombardieri)")
		for k: String in CHIAVI:
			uguale(float(regole.get(k, -1)), float(attese.get(k, -1)), m + ": " + k)
		uguale(b.inseguimento.quanti, int(attese.get("duello_suoi", Inseguimento.SUOI)), m + ": quanti stanno addosso")
		uguale(b.navi.any(func(n: Nave) -> bool: return n.come_prima), bool(attese.get("navi_come_prima", false)), m + ": navi di scena")
	uguale(viste, 80, "tutte le missioni")
