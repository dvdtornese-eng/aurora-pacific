extends Prova
## I rottami con Jolt (effetti/rottami/fisica.gd): dopo l'aria toccano davvero. Rimbalzano sull'acqua e poi affondano, si fermano a terra e
## sul ponte, restano pochi e spariscono tutti; il passaggio dalla formula alla fisica non si vede. La partita non ne sa niente.

const POSTO: Vector3 = Vector3(9000.0, 60.0, -7000.0)
const PASSO: float = 1.0 / 60.0

var _e: Effetti
var _suolo: float = -50.0
var _in_scena: Array[Nave] = []


func _prepara(profilo: String = "mobile") -> Rottami.Tipo:
	Mondo.metti_origine(POSTO)
	Mondo.scorre = false
	Mondo.tempo = 100.0
	_e = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(_e)
	_e.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	_e.rottami.fisica.quota = func(_x: float, _z: float) -> float: return _suolo
	_e.rottami.fisica.navi = func() -> Array[Nave]: return _in_scena
	var a: Aereo = Aereo.new()
	a.id = 1
	a.tipo = &"a6m"
	a.metti(POSTO, Vector3(0.0, 0.0, -110.0), 110.0)
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	return _e.rottami.tipo_di(v)


func _scoppia(t: Rottami.Tipo, seme: int = 5, dove: Vector3 = POSTO, vel: Vector3 = Vector3(0.0, 0.0, -90.0)) -> int:
	var id: int = _e.rottami.esplodi(t, Transform3D(Basis.IDENTITY, dove), vel, seme)
	_e.rottami.aspetta(id, maxf(_suolo, 0.0))
	return id


# otto volte più in fretta del vero, a passi sempre di un sessantesimo
func _passi(secondi: float, a_ogni: Callable = Callable()) -> void:
	var prima: Array = [Engine.physics_ticks_per_second, Engine.max_physics_steps_per_frame, Engine.time_scale]
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = 8.0
	for i: int in ceili(secondi / PASSO):
		await radice.get_tree().physics_frame
		Mondo.tempo += PASSO
		_e.rottami.fotogramma()
		if a_ogni.is_valid():
			a_ogni.call()
	Engine.physics_ticks_per_second = prima[0]
	Engine.max_physics_steps_per_frame = prima[1]
	Engine.time_scale = prima[2]


func prova_l_ingombro_e_quello_dei_pezzi_di_oggi() -> void:
	var scritte: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Rottami.SCATOLE))
	var strumento: GDScript = load("res://strumenti/effetti/scatole.gd")
	for f: String in DirAccess.get_files_at("res://effetti/rottami/maglie"):
		if not f.ends_with("_telefono.res"):
			continue
		var id: String = f.trim_suffix("_telefono.res")
		verifica(scritte.has(id), "%s: manca in scatole.json (strumenti/effetti/scatole.gd)" % id)
		uguale(JSON.stringify(JSON.parse_string(JSON.stringify(strumento.call(&"misura", load("res://effetti/rottami/maglie/" + f))))),
				JSON.stringify(scritte.get(id)), "%s: scatole.json è di un taglio vecchio (rifare strumenti/effetti/scatole.gd)" % id)


## il momento in cui Jolt prende il pezzo: stessa posizione, stessa velocità
func prova_il_passaggio_non_si_vede() -> void:
	var t: Rottami.Tipo = _prepara()
	var id: int = _scoppia(t)
	verifica(_e.rottami._voli[id].attese.size() == Rottami.FISICI_TELEFONO, "sul telefono %d pezzi a scoppio" % Rottami.FISICI_TELEFONO)
	var peggio: Array[float] = [0.0]
	var visti: Array[int] = []
	await _passi(6.0, func() -> void:
		for c: FisicaRottami.Corpo in _e.rottami.fisica.corpi:
			if c.toccato == INF and Mondo.tempo - c.nato < 0.25 and c.adesso.origin.y > c.raggio + 1.0:
				peggio[0] = maxf(peggio[0], c.adesso.origin.distance_to(_e.rottami.dove(id, c.pezzo, Mondo.tempo)))
				if not visti.has(c.pezzo):
					visti.append(c.pezzo))
	nota("scarto massimo fra formula e Jolt %.2f m" % peggio[0])
	verifica(visti.size() >= 3, "pezzi passati a Jolt: %d" % visti.size())
	verifica(peggio[0] < 2.5, "il pezzo salta di %.2f m quando lo prende Jolt" % peggio[0])


func prova_sull_acqua_rimbalzano_poi_affondano() -> void:
	var t: Rottami.Tipo = _prepara()
	_scoppia(t)
	var salito: Array[int] = [0]
	var sotto: Array[float] = [0.0]
	var spruzzi: Array[int] = [0]
	await _passi(24.0, func() -> void:
		for c: FisicaRottami.Corpo in _e.rottami.fisica.corpi:
			if c.toccato < INF and c.vel.y > 1.0 and c.in_acqua == INF:
				salito[0] += 1
			sotto[0] = minf(sotto[0], c.adesso.origin.y)
		for a: Array in _e.rottami.fisica.colpi:
			spruzzi[0] += 1
			verifica(not a[2], "sul mare è uno spruzzo, non polvere")
		_e.rottami.fisica.colpi.clear())
	verifica(spruzzi[0] >= 3, "gli spruzzi nascono dove toccano: %d" % spruzzi[0])
	verifica(salito[0] > 0, "qualcuno rimbalza sull'acqua")
	verifica(sotto[0] < -1.0, "qualcuno affonda (il più giù %.1f m)" % sotto[0])
	uguale(_e.rottami.fisica.corpi.size(), 0, "dopo 24 s non resta nessun corpo")
	uguale(_e.rottami.vivi(), 0, "e non si disegna più niente")
	verifica(_e.rottami.fisica._celle.is_empty(), "né il mare di prova")
	verifica(not _e.rottami.is_physics_processing(), "a cielo pulito la fisica non costa niente")


func prova_a_terra_si_fermano_sopra() -> void:
	var t: Rottami.Tipo = _prepara()
	_suolo = 12.0
	_scoppia(t)
	await _passi(11.0)
	verifica(_e.rottami.fisica.corpi.size() >= 2, "i pezzi restano a terra un po': %d" % _e.rottami.fisica.corpi.size())
	for c: FisicaRottami.Corpo in _e.rottami.fisica.corpi:
		verifica(c.adesso.origin.y > 11.5 and c.adesso.origin.y < 12.0 + c.raggio + 1.0, "pezzo %d appoggiato a quota %.1f (terra 12)" % [c.pezzo, c.adesso.origin.y])
	await _passi(14.0)
	uguale(_e.rottami.fisica.corpi.size(), 0, "poi spariscono")


func prova_sul_ponte_rimbalzano_e_viaggiano_con_la_nave() -> void:
	var t: Rottami.Tipo = _prepara()
	var n: Nave = Nave.new()
	n.id = 7
	n.tipo = &"akagi"
	n.classe = &"portaerei"
	n.pos = Vector3(POSTO.x, 0.0, POSTO.z)
	_in_scena = [n]
	_scoppia(t, 5, POSTO, Vector3.ZERO)
	var sul_ponte: Array[int] = [0]
	var dentro: Array[int] = [0]
	await _passi(9.0, func() -> void:
		n.pos.z -= 12.0 * PASSO
		for c: FisicaRottami.Corpo in _e.rottami.fisica.corpi:
			var p: Vector3 = n.dentro(c.adesso.origin)
			if absf(p.x) < n.baglio() * 0.45 and absf(p.z) < n.lunga() * 0.45:
				sul_ponte[0] += 1 if c.toccato < INF and p.y > n.ponte() - 0.5 else 0
				dentro[0] += 1 if p.y < n.ponte() - 1.5 else 0)
	verifica(sul_ponte[0] > 30, "i pezzi cadono sul ponte e ci restano (%d)" % sul_ponte[0])
	uguale(dentro[0], 0, "nessuno attraversa il ponte")


## tanti abbattimenti insieme: pochi corpi, mai di più
func prova_sono_pochi() -> void:
	for profilo: String in ["mobile", "high"]:
		var t: Rottami.Tipo = _prepara(profilo)
		var piu: Array[int] = [0]
		var tempi: Array[float] = []
		var prima: Array[int] = [0]
		var guarda: Callable = func() -> void:
			piu[0] = maxi(piu[0], _e.rottami.fisica.corpi.size())
			var ora: int = Time.get_ticks_usec()              # da un passo all'altro dello stesso fotogramma: fisica, terreno e disegno
			if _e.rottami.fisica.corpi.size() >= 6:
				tempi.append((ora - prima[0]) / 1000.0)
			prima[0] = ora
		for i: int in 6:
			_scoppia(t, i * 11, POSTO + Vector3(60.0 * i, 0.0, 0.0))
			await _passi(0.4, guarda)
		await _passi(5.0, guarda)
		tempi.sort()
		nota("%s: un passo della fisica con almeno 6 pezzi %.3f ms di solito, %.3f il 5%% peggiore" % [profilo, tempi[tempi.size() >> 1], tempi[tempi.size() * 19 / 20]])
		var tetto: int = FisicaRottami.POSTI_TELEFONO if profilo == "mobile" else FisicaRottami.POSTI_MAX
		verifica(piu[0] >= 6 and piu[0] <= tetto, "%s: %d corpi insieme, tetto %d" % [profilo, piu[0], tetto])
		_e.rottami.svuota()
		uguale(_e.rottami.fisica.corpi.size(), 0, "a partita nuova si riparte da zero")


## la fisica è per ciò che si vede: uno scoppio a tre chilometri non ruba i posti a quelli vicini
func prova_lontano_basta_la_formula() -> void:
	var t: Rottami.Tipo = _prepara()
	var c: Camera3D = Camera3D.new()
	radice.add_child(c)
	c.current = true
	c.global_position = Mondo.in_scena(POSTO + Vector3(0.0, 40.0, 200.0))
	uguale(_e.rottami._voli[_scoppia(t)].attese.size(), Rottami.FISICI_TELEFONO, "a 200 m li prende Jolt")
	uguale(_e.rottami._voli[_scoppia(t, 9, POSTO + Vector3(3000.0, 0.0, 0.0))].attese.size(), 0, "a 3 km no")
