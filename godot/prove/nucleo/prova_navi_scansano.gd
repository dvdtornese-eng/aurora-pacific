extends Prova
## Davide, 17/12: le navi non devono attraversarsi.

const PROVA: Array = [
	# [dove, rotta, dove, rotta]: di prua, in croce, ad angolo stretto, una più lenta davanti
	[[0, -600], 180.0, [0, 600], 0.0],
	[[-600, 0], 90.0, [0, 600], 0.0],
	[[-120, 500], 10.0, [120, 500], 350.0],
	[[0, 450], 0.0, [0, 0], 0.0],
]


func _due(caso_n: int) -> Battaglia:
	var c: Array = PROVA[caso_n]
	var m: Dictionary = Modi.missione(&"libera", {"aereo": "f6f", "seme": 3, "difficolta": "medio"})
	m["difficolta"] = "medio"
	m["agenti"] = []
	var navi: Array = []
	for k: int in 2:
		var p: Array = c[k * 2]
		navi.append({"id": ["nostra", "loro"][k], "tipo": ["yorktown", "fletcher"][k], "classe": ["portaerei", "cacciatorpediniere"][k], "parte": "usa",
			"pos": [20000 + int(p[0]), 0, 20000 + int(p[1])], "rotta": c[k * 2 + 1], "nodi": 6 if caso_n == 3 and k == 1 else 22, "compito": {"tipo": "naviga"}})
	m["navi"] = navi
	m["contraerea"] = []
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	return b


func prova_due_navi_non_si_attraversano() -> void:
	for k: int in PROVA.size():
		var b: Battaglia = _due(k)
		var c: ComandiVolo = ComandiVolo.new()
		var meno: float = INF
		for i: int in 60 * 300:
			for n: Nave in b.navi:
				Navigazione.passo(b, n, Partita.DT)
			b.passo_n += 1
			var x: Nave = b.navi[0]
			var y: Nave = b.navi[1]
			meno = minf(meno, Navigazione.distacco(x.pos, Navigazione._prua(x.rotta), x.lunga(), x.larga(), y.pos, Navigazione._prua(y.rotta), y.lunga(), y.larga()))
		verifica(meno > 0.0, "caso %d: fra i due scafi resta acqua (%d m)" % [k, int(meno)])
		verifica(not b.navi[0].scansa and not b.navi[1].scansa, "caso %d: passato il pericolo si riprende la rotta" % k)


func prova_chi_e_all_ancora_non_si_muove() -> void:
	var b: Battaglia = _due(0)
	var n: Nave = b.navi[0]
	n.nodi_ordinati = 0.0
	n.nodi = 0.0
	var prima: Vector3 = n.pos
	for i: int in 60 * 90:
		for x: Nave in b.navi:
			Navigazione.passo(b, x, Partita.DT)
		b.passo_n += 1
	verifica(Compiti.piano(n.pos, prima) < 1.0, "la nave ferma resta dov'è")


## se accostare non basta resta la rete: a tutta forza contro il fianco di una ferma, le si scorre accanto senza entrarci
func prova_la_rete_non_si_buca() -> void:
	var b: Battaglia = _due(0)
	var ferma: Nave = b.navi[0]
	var n: Nave = b.navi[1]
	ferma.rotta = 0.0
	n.rotta = 80.0 * Numeri.GRADI
	n.pos = ferma.pos - Navigazione._prua(n.rotta) * 300.0
	var meno: float = INF
	for i: int in 60 * 60:
		n.pos += Navigazione._prua(n.rotta) * 16.0 * Partita.DT
		Navigazione._stacca(b, n, Partita.DT)
		meno = minf(meno, Navigazione.distacco(ferma.pos, Navigazione._prua(ferma.rotta), ferma.lunga(), ferma.larga(), n.pos, Navigazione._prua(n.rotta), n.lunga(), n.larga()))
	verifica(meno > 0.0, "fra i due scafi resta acqua (%.1f m)" % meno)
