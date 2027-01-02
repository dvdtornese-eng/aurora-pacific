extends "res://prove/nucleo/base_battaglia.gd"
## I sommergibili: navigano emersi, si immergono per gradi sotto un aereo, lanciano i siluri, a fondo non li tocca niente, le cariche di
## profondità li affondano.


func _sub(parte: String, pos: Array, rotta: float) -> Dictionary:
	return {"id": "sub", "tipo": "gato" if parte == "usa" else "i15", "classe": "sommergibile", "parte": parte, "pos": pos, "rotta": rotta, "nodi": 10, "resiste": 2,
		"compito": {"tipo": "naviga", "schiva_m": 0}}


func _voce(parte: String, immerso: bool) -> Dictionary:
	return {"id": "s", "cosa": "sommergibile", "parte": parte, "navi": ["sub"], "punto": [0, 0], "immerso": immerso, "rinasce_s": 0}


func _nemica(id: String, tipo: String, classe: String, pos: Array) -> Dictionary:
	return {"id": id, "tipo": tipo, "classe": classe, "parte": "giappone", "pos": pos, "rotta": 90, "nodi": 12, "resiste": 9, "compito": {"tipo": "naviga", "schiva_m": 0}}


func prova_emerso_se_nessuno_lo_disturba() -> void:
	var b: Battaglia = _apri(_missione([], {"navi": [_sub("usa", [0, 0, 0], 90)], "agenti": [_voce("usa", false)]}))
	var n: Nave = b.per_nave[&"sub"]
	_vola(b, 30.0)
	verifica(n.quota_m < 0.5 and not n.immersa(), "naviga emerso (quota %.1f)" % n.quota_m)
	verifica(Vector2(n.pos.x, n.pos.z).length() > 100.0, "e si muove")
	uguale(b.schiera.sommergibili.stato(&"sub"), &"crociera", "in crociera")


func prova_si_immerge_per_gradi_sotto_un_aereo() -> void:
	var aerei: Dictionary = _gruppo("z", "a6m", "giappone", 3, [900, 300, 0], 270, {"tipo": "pattuglia", "centro": "qui", "raggio_m": 800, "ingaggia_m": 0})
	var b: Battaglia = _senza_duello(_apri(_missione([aerei], {"navi": [_sub("usa", [0, 0, 0], 90)], "agenti": [_voce("usa", false)], "punti": {"qui": [0, 300, 0]}})))
	var n: Nave = b.per_nave[&"sub"]
	_vola(b, 6.0)
	verifica(n.quota_m > 1.0 and n.quota_m < 8.0, "dopo 6 secondi sta scendendo (quota %.1f)" % n.quota_m)
	_vola(b, 24.0)
	vicino(n.quota_m, Sommergibili.periscopio(n), 1.5, "e arriva a quota periscopio")
	vicino(n.pos.y, -n.quota_m, 0.01, "lo scafo è davvero sotto")
	var prima: float = n.integrita
	var e: Array[Evento] = []
	b.eventi.clear()
	b.colpisci(&"sub", -1)
	e.append_array(b.eventi)
	uguale(_quanti(e, Evento.Tipo.SCOPPIO_BOMBA), 0, "una cannonata non arriva sott'acqua")
	vicino(n.integrita, prima, 0.001, "e non fa danni")


func prova_lancia_tre_siluri_e_va_a_fondo() -> void:
	var b: Battaglia = _apri(_missione([], {"navi": [_sub("usa", [0, 0, 0], 0), _nemica("x", "mogami", "incrociatore", [0, 0, -1500])], "agenti": [_voce("usa", true)]}))
	var n: Nave = b.per_nave[&"sub"]
	var e: Array[Evento] = []
	for i: int in 30:                       # fino al lancio
		e.append_array(_vola(b, 5.0))
		if _quanti(e, Evento.Tipo.SILURO_IN_ACQUA) > 0:
			break
	var lanciati: Array = e.filter(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.SILURO_IN_ACQUA and x.da == n.id)
	uguale(lanciati.size(), 3, "un ventaglio di tre siluri, con il suo nome sopra")
	e.append_array(_vola(b, 40.0))
	verifica(n.quota_m > 30.0, "dopo il lancio scende a fondo (quota %.1f)" % n.quota_m)
	uguale(n.visto_come, &"niente", "e non lo segna nessuno")
	e.append_array(_vola(b, 80.0))
	verifica(_quanti(e, Evento.Tipo.SILURO_A_SEGNO) >= 1, "almeno uno arriva")


func prova_le_cariche_di_profondita_lo_affondano() -> void:
	var caccia: Dictionary = _nemica("dd", "fubuki", "cacciatorpediniere", [0, 0, -700])
	var flotta: Dictionary = {"id": "f", "cosa": "nave", "parte": "giappone", "navi": ["dd"], "posti": [[0, 0]], "compito": "pattuglia", "punto": [0, -700], "raggio_m": 400, "nodi": 20}
	var voce: Dictionary = _voce("usa", true)
	var b: Battaglia = _apri(_missione([], {"navi": [_sub("usa", [0, 0, 0], 0), caccia], "agenti": [flotta, voce]}))
	var n: Nave = b.per_nave[&"sub"]
	var e: Array[Evento] = _vola(b, 420.0)
	var cariche: Array = e.filter(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.SCOPPIO_BOMBA and x.nome == &"profondita")
	verifica(cariche.size() >= 5, "il cacciatorpediniere lascia le cariche (%d)" % cariche.size())
	verifica(cariche.all(func(x: Evento) -> bool: return x.da == b.per_nave[&"dd"].id and x.chi == n.id), "ogni scoppio dice chi l'ha causato")
	var colpi: Array = e.filter(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.NAVE_COLPITA and x.chi == n.id)
	verifica(colpi.size() >= 1, "e qualcuna lo prende")
	nota("cariche %d, a segno %d, affondato %s" % [cariche.size(), colpi.size(), n.affonda])


func prova_stesso_seme_stessa_partita() -> void:
	var dati: Dictionary = _missione([], {"navi": [_sub("usa", [0, 0, 0], 0), _nemica("x", "mogami", "incrociatore", [0, 0, -1500])], "agenti": [_voce("usa", true)]})
	var a: Battaglia = _apri(dati.duplicate(true), 7)
	var c: Battaglia = _apri(dati.duplicate(true), 7)
	_vola(a, 90.0)
	_vola(c, 90.0)
	verifica(a.per_nave[&"sub"].pos.is_equal_approx(c.per_nave[&"sub"].pos) and a.per_nave[&"sub"].quota_m == c.per_nave[&"sub"].quota_m, "due partite uguali")


## la quota periscopio lascia fuori la punta del periscopio e nient'altro: la misura è quella del modello
func prova_quota_periscopio_come_il_modello() -> void:
	for tipo: StringName in Nave.PERISCOPIO_M:
		var s: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://mezzi/navi/%s/scheda.json" % tipo))
		var cima: float = float(s["scatola"][1][1])
		verifica(cima - float(Nave.PERISCOPIO_M[tipo]) > 0.2 and cima - float(Nave.PERISCOPIO_M[tipo]) < 4.0, "%s: cima %.1f, quota periscopio %.1f" % [tipo, cima, Nave.PERISCOPIO_M[tipo]])


## la scia esce da dove il modello buca l'acqua, non dal centro dello scafo
func prova_la_scia_esce_dal_periscopio_del_modello() -> void:
	for tipo: StringName in Nave.PERISCOPIO_M:
		var modello: Node3D = (load("res://mezzi/navi/%s/%s.glb" % [tipo, tipo]) as PackedScene).instantiate() as Node3D
		var somma: float = 0.0
		var quanti: int = 0
		for m: MeshInstance3D in modello.find_children("*", "MeshInstance3D", true, false):
			var t: Transform3D = m.transform
			var su: Node = m.get_parent()
			while su != modello:
				t = (su as Node3D).transform * t
				su = su.get_parent()
			for s: int in m.mesh.get_surface_count():
				var punti: PackedVector3Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for v: Vector3 in punti:
					var q: Vector3 = t * v
					if q.y > float(Nave.PERISCOPIO_M[tipo]):
						somma -= q.z          # nel modello la prua è verso -z
						quanti += 1
		modello.free()
		verifica(quanti > 0, "%s: a quota periscopio qualcosa resta fuori" % tipo)
		var cima: float = somma / maxi(quanti, 1)
		verifica(absf(cima - float(EffettiSommergibili.CIMA_AVANTI_M[tipo])) < 2.0, "%s: la punta è a %.1f m dal centro, la scia esce a %.1f" % [tipo, cima, EffettiSommergibili.CIMA_AVANTI_M[tipo]])


## col seme del giro di controllo nel browser (che dura pochi secondi di gioco): si parte larghi e in acqua fonda, e nel primo minuto nessuna
## nave a galla sta a meno di 700 m da un'altra
func prova_nella_battaglia_aperta_stanno_larghi() -> void:
	var b: Battaglia = _apri(Modi.missione(&"atollo", {"seme": 7}), 7)
	for x: Nave in b.navi:
		if Nave.PERISCOPIO_M.has(x.tipo):
			verifica(b.schiera.flotta.acque.acqua(x.pos), "%s parte in acqua fonda" % x.nome)
			for y: Nave in b.navi:
				var d: float = Compiti.piano(x.pos, y.pos)
				verifica(y == x or d >= Sommergibili.LARGO_M, "%s parte a %.0f m da %s" % [x.nome, d, y.nome])
	var c: ComandiVolo = ComandiVolo.new()
	var meno: float = INF
	var quando: float = 0.0
	while b.secondi() < 60.0:
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		if b.passo_n % 30 == 0 and ControlloVista.navi_vicine(b) < meno:
			meno = ControlloVista.navi_vicine(b)
			quando = b.secondi()
	verifica(meno >= 700.0, "due navi a galla a %.0f m dopo %.0f s" % [meno, quando])
