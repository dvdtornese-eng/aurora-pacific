extends "res://prove/nucleo/base_battaglia.gd"
## Davide, 18/12: i bombardieri si pilotano, e i mitraglieri sparano da soli ai nemici vicini anche quando l'aereo è il suo.

const CON_TORRETTE: Array[String] = ["b17", "b25", "b26", "b29", "pb4y", "pby", "tbf", "sbd", "tbd", "g3m", "g4m", "b5n", "b6n", "d3a", "d4y"]


func prova_i_mitraglieri_di_chi_gioca_sparano_da_soli() -> void:
	var muti: PackedStringArray = []
	for tipo: String in CON_TORRETTE:
		var parte: String = ScritturaModi.parte_di(tipo)
		var altri: String = "a6m" if parte == "usa" else "f6f"
		var spari: int = 0
		# un caccia in coda, un poco sopra e un poco sotto: ogni aereo ha il suo angolo morto
		for dove: Array in [[0.0, 40.0], [0.0, -40.0], [60.0, 30.0]]:
			var b: Battaglia = _apri(_missione([_gruppo("loro", altri, ScritturaModi.contro(parte), 1,
				[dove[0], 3000 + dove[1], 180], 0, {"tipo": "naviga"})], {"giocatore": {"tipo": tipo, "parte": parte, "ruolo": "bombardiere", "pos": [0, 3000, 0], "rotta": 0, "velocita": 80}}))
			for e: Evento in _vola(b, 4.0):
				if e.tipo == Evento.Tipo.SPARO and e.chi == b.giocatore.id:
					spari += 1
		if spari == 0:
			muti.append(tipo)
		nota("%s: %d raffiche dai mitraglieri" % [tipo, spari])
	verifica(muti.is_empty(), "mitraglieri muti: %s" % ", ".join(muti))
