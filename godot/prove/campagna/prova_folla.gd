extends Prova
## Richiesta di Davide (22-23/12): in ogni partita tanti aerei, navi e mezzi, tutti veri. Le sei missioni più spoglie del censimento
## hanno gruppi in più: qui restano, stanno in mare aperto e non superano le missioni più ricche, perché
## si gioca su iPhone.

## missione → aerei e navi almeno (contando chi entra dopo). Prima del 23/12: 5·6, 7·4, 3·10, 3·8, 7·0, 6·0
const RINFORZATE: Dictionary[String, Array] = {
	"op1-m2": [5, 11], "op2-s2": [14, 8], "op3-s1": [9, 10], "op7-s2": [7, 12], "op8-s2": [13, 3], "op10-s2": [15, 3]}
const TETTO_AEREI: int = 40      ## op10-m2 ne ha 42 in tutto
const TETTO_NAVI: int = 23       ## op10-m1


func prova_le_missioni_spoglie_hanno_gente_vera() -> void:
	for id: String in RINFORZATE:
		var m: Dictionary = Campagna.missione(StringName(id))
		var aerei: int = 1
		for g: Dictionary in m["gruppi"]:
			aerei += int(g.get("quanti", 1))
		var navi: int = (m.get("navi", []) as Array).size()
		verifica(aerei >= int(RINFORZATE[id][0]) and aerei <= TETTO_AEREI, "%s: %d aerei" % [id, aerei])
		verifica(navi >= int(RINFORZATE[id][1]) and navi <= TETTO_NAVI, "%s: %d navi" % [id, navi])
		var b: Battaglia = Battaglia.new()
		b.prepara(m, 1)
		uguale(b.navi.size(), navi, "%s: le navi in scena" % id)
		for n: Nave in b.navi:
			verifica(b.mondo.quota_suolo(n.pos.x, n.pos.z) <= 0.3, "%s: «%s» è in secca" % [id, n.nome])
		for x: Installazione in b.installazioni.values():
			if not x is Veicolo:
				verifica(b.mondo.quota_suolo(x.pos.x, x.pos.z) > 0.0 or x.tipo == &"fumogeno", "%s: «%s» è in mare" % [id, x.nome])
