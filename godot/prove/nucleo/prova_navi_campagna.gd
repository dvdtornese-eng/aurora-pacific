extends Prova
## Davide, 18/12: niente compenetrazioni. In tutte le missioni della campagna e nella battaglia aperta, per sei minuti, due scafi che si
## vedono (lunghi quanto il modello) non si sovrappongono e nessuna nave sale su un'isola. Si muovono solo le navi e la storia a tempo, a
## sei passi per volta; la seconda prova ci mette un attaccante attorno a ognuna che sa schivare, e le fa virare da tutte le parti.

const PASSI: int = 6
const SECONDI: float = 360.0
const LARGHE: Dictionary[StringName, float] = {&"portaerei": 33.0, &"corazzata": 33.0, &"incrociatore": 20.5, &"cacciatorpediniere": 11.6,
	&"trasporto": 19.0, &"petroliera": 22.4}   ## il baglio vero più largo della classe: il ponte di volo passa lo scafo
const BAGLIO_YAMATO: float = 38.9


func prova_nessuno_si_compenetra_in_mare_calmo() -> void:
	_tutte(false)


func prova_nessuno_si_compenetra_schivando() -> void:
	_tutte(true)


func _tutte(attaccate: bool) -> void:
	var nomi: PackedStringArray = []
	for f: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if f.ends_with(".json"):
			nomi.append(f.get_basename())
	nomi.sort()
	var viste: int = 0
	for id: String in nomi:
		var dati: Dictionary = Campagna.missione(StringName(id))
		if not (dati.get("navi", []) as Array).is_empty():
			viste += 1
			_una(id, dati, attaccate)
	_una("atollo", Modi.missione(&"atollo", {"aereo": "f6f", "seme": 1, "scenario": "midway"}), attaccate)
	SchedaMezzo.ripieghi = {}
	nota("%d missioni con navi e la battaglia aperta" % viste)
	verifica(viste > 50, "le missioni con navi ci sono (%d)" % viste)


func _una(id: String, dati: Dictionary, attaccate: bool) -> void:
	dati["difficolta"] = "medio"
	var b: Battaglia = Battaglia.new()
	b.prepara(dati, 1)
	var misure: Dictionary[int, Vector2] = _misure(id, b, dati)
	var finti: Array[Nave] = []
	if attaccate:
		b.aerei.clear()
		for n: Nave in b.navi:
			if float(n.compito.get("schiva_m", 0.0)) > 0.0:
				var a: Aereo = Aereo.new()
				a.id = 900000 + n.id
				a.squadra = 1 - n.squadra
				a.carico_rimasto = 1
				b.aerei.append(a)
				finti.append(n)
	var giri: Caso = Caso.new(8)
	var angoli: PackedFloat32Array = []
	angoli.resize(finti.size())
	var dentro: Dictionary[String, float] = {}      ## chi → di quanto, al peggio
	var secche: Dictionary[StringName, float] = {}  ## chi → quando è finito a terra
	while b.secondi() < SECONDI:
		for i: int in finti.size():
			if b.passo_n % 1200 == (i * 96) % 1200 or b.passo_n == 0:     # ogni venti secondi arriva da un'altra parte
				angoli[i] = giri.tra(-PI, PI)
			b.aerei[i].pos = finti[i].pos + Navigazione._prua(angoli[i]) * 250.0
		b.eventi.clear()
		b.storia.passo(b)
		for i: int in PASSI:                            # nella battaglia aperta le flotte girano, come in partita: con la rotta di partenza andavano sei minuti dritte
			b.passo_n += 1
			b.schiera.flotta.passo(b)
		b.passo_n -= PASSI
		for n: Nave in b.navi:
			Navigazione.passo(b, n, Partita.DT * PASSI, PASSI)
		b.passo_n += PASSI
		if b.passo_n % 30 == 0:
			_guarda(b, misure, dentro, secche)
	for chi: String in dentro:
		verifica(false, "%s: %s uno nell'altro per %.0f m" % [id, chi, -dentro[chi]])
	for chi: StringName in secche:
		verifica(false, "%s: %s sopra un'isola a %.0f s" % [id, chi, secche[chi]])
	verifica(dentro.is_empty() and secche.is_empty(), "%s: scafi staccati e in acqua" % id)


## lunghezza e larghezza di ciò che si vede. La rete di Navigazione conta su Nave.SAGOME: qui si controlla che basti
func _misure(id: String, b: Battaglia, dati: Dictionary) -> Dictionary[int, Vector2]:
	SchedaMezzo.ripieghi = dati.get("ripiego_modelli", {})
	var r: Dictionary[int, Vector2] = {}
	for n: Nave in b.navi:
		var m: Vector2 = Vector2(n.lunga(), n.larga())
		var s: SchedaMezzo = SchedaMezzo.di(n.tipo, &"nave")
		if s != null and n.classe != &"idrovolante" and n.classe != &"sommergibile":
			m.x = maxf(m.x, s.misure.z)
			m.y = maxf(m.y, BAGLIO_YAMATO if n.tipo in [&"yamato", &"musashi"] else LARGHE[n.classe])
			verifica(s.misure.z <= n.sagoma() + 1.0, "%s: il modello di %s è lungo %.0f m, aggiornare Nave.SAGOME (%.0f)" % [id, n.tipo, s.misure.z, n.sagoma()])
		r[n.id] = m
	return r


func _guarda(b: Battaglia, misure: Dictionary[int, Vector2], dentro: Dictionary[String, float], secche: Dictionary[StringName, float]) -> void:
	for i: int in b.navi.size():
		var x: Nave = b.navi[i]
		if not x.vivo:
			continue
		var prua: Vector3 = Navigazione._prua(x.rotta)
		var m: Vector2 = misure.get(x.id, Vector2(x.lunga(), x.larga()))
		if x.classe != &"idrovolante" and x.allagamento < 0.3 and not secche.has(x.nome):     # i mezzi piccoli sulla spiaggia ci vanno
			for f: float in [-0.48, -0.25, 0.0, 0.25, 0.48]:
				if b.mondo.quota_suolo(x.pos.x + prua.x * m.x * f, x.pos.z + prua.z * m.x * f) > 0.3:
					secche[x.nome] = b.secondi()
					break
		for k: int in range(i + 1, b.navi.size()):
			var y: Nave = b.navi[k]
			if not y.vivo or x.nome == y.urta or y.nome == x.urta or absf(x.pos.x - y.pos.x) > 400.0 or absf(x.pos.z - y.pos.z) > 400.0:
				continue
			var o: Vector2 = misure.get(y.id, Vector2(y.lunga(), y.larga()))
			var d: float = Navigazione.distacco(x.pos, prua, m.x, m.y, y.pos, Navigazione._prua(y.rotta), o.x, o.y)
			if d < 0.0:
				var chi: String = "%s e %s" % [x.nome, y.nome]
				dentro[chi] = minf(d, dentro.get(chi, 0.0))
