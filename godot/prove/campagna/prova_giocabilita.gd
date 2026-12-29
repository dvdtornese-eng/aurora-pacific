extends Prova
## Davide, 29/12: la giocabilità della Battaglia aperta vale in tutta la campagna. Le eccezioni sono scritte nelle «regole» della missione
## (dove la mano da telefono non finiva più): qui sta l'elenco, perché nessuna si spenga o si accenda senza accorgersene.

const SPENTE: Dictionary = {
	"op4-m4": ["resistenza_nuova"], "op7-s2": ["resistenza_nuova"], "op8-s1": ["resistenza_nuova"], "op8-s2": ["resistenza_nuova"],
	"op9-m2": ["resistenza_nuova"], "op9-m3": ["resistenza_nuova"],     # navi che in scena non devono affondare o passano da «colpita»
}


func prova_la_campagna_ha_la_giocabilita_nuova_salvo_le_eccezioni_scritte() -> void:
	var viste: int = 0
	for nome: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if not nome.ends_with(".json"):
			continue
		var m: String = nome.get_basename()
		var b: Battaglia = Battaglia.new()
		b.missione = StringName(m)
		b.prepara(Campagna.missione(StringName(m)).duplicate(true), 1)
		viste += 1
		var spente: Array = SPENTE.get(m, [])
		uguale(b.resistenza_nuova, not spente.has("resistenza_nuova"), m + ": resistenza")
		verifica(not b.duello_ravvicinato, m + ": il duello ravvicinato in campagna si accende missione per missione, non ancora")
		uguale(b.limite_bot, not spente.has("limite_bot"), m + ": limite ai compagni e ai nemici")
	uguale(viste, 80, "tutte le missioni")
