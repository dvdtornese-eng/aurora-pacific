extends "res://prove/nucleo/base_battaglia.gd"
## Battaglia aperta: le navi non stanno mai addosso una all'altra, né sulla carta né mentre si muovono. Una rotta che passa sui fondali bassi
## fa scartare una nave, e quella finisce sulle altre: per questo si guarda anche che ogni posto del giro sia in mare aperto.

const SULLA_CARTA: float = 800.0       ## m fra i centri di due navi, in ogni punto del giro
const IN_MARE: float = 350.0           ## m: la meno distante che si accetta mentre schivano siluri e lanciano aerei
const DI_SOLITO: float = 800.0         ## m: la mediana della nave più vicina
const FINO_S: float = 300.0


func _battaglia(seme: int) -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f4u", "seme": seme})
	m["senza_danni"] = true
	return _apri(m, seme)


func prova_i_posti_sono_larghi_e_in_mare_aperto() -> void:
	var f: Flotta = _battaglia(1).schiera.flotta
	var giro: float = 2.0 * (Flotta.GIRO_DRITTO + PI * Flotta.GIRO_CURVA)
	var strada: float = 0.0
	while strada < giro:
		var qui: Dictionary[StringName, Vector3] = {}
		for id: StringName in f.voci:
			var v: Dictionary = f.voci[id]
			if v["compito"] == "schiera":
				for k: int in (v["posti"] as Array).size():
					qui[StringName(v["navi"][k])] = Flotta.posto_schierata(v, k, strada)
		for a: StringName in qui:
			if not f.acque.acqua(qui[a]):
				verifica(false, "%s passa in poca acqua a %s" % [a, qui[a]])
			for c: StringName in qui:
				if a < c and Compiti.piano(qui[a], qui[c]) < SULLA_CARTA:
					verifica(false, "%s e %s a %.0f m" % [a, c, Compiti.piano(qui[a], qui[c])])
		verifica(qui.size() >= 24, "%d navi schierate" % qui.size())
		strada += 100.0


func prova_in_movimento_restano_larghe() -> void:
	var b: Battaglia = _battaglia(2)
	var c: ComandiVolo = ComandiVolo.new()
	var vicine: Array[float] = []
	while b.secondi() < FINO_S:
		b.eventi.clear()
		if b.passo_n % 60 == 0:                # chi gioca sta in alto e lontano: qui si guardano solo le navi
			b.giocatore.metti(Vector3(-5000.0, 3500.0, -1500.0), Vector3.FORWARD, 100.0)
			(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
		b.passo(c)
		b.passo_n += 1
		if b.passo_n % 120 != 0:
			continue
		for a: Nave in b.navi:
			if not a.vivo or a.affonda or a.immersa():      # sotto il mare non si urta nessuno
				continue
			var meno: float = INF
			for o: Nave in b.navi:
				if o != a and o.vivo and not o.affonda and not o.immersa():
					var d: float = Compiti.piano(a.pos, o.pos)
					if d < IN_MARE and a.id < o.id:
						verifica(false, "%s e %s a %.0f m dopo %.0f s" % [a.nome, o.nome, d, b.secondi()])
					meno = minf(meno, d)
			vicine.append(meno)
	vicine.sort()
	var meta: float = vicine[vicine.size() / 2]
	nota("la nave più vicina: almeno %.0f m, di solito %.0f" % [vicine[0], meta])
	verifica(meta >= DI_SOLITO, "di solito la nave più vicina è a %.0f m" % meta)
