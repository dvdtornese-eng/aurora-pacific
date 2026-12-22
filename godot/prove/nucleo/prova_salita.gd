extends Prova
## Nel volo arcade lo slancio porta su in fretta, ma la salita che dura è quella vera: si paga in velocità e il muso cede.

const DT: float = 1.0 / 60.0

var _mondo: MondoSim = MondoSim.new()


func _parte(tipo: StringName, quota: float) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = tipo
	a.metti(Vector3(0.0, quota, 0.0), Vector3.FORWARD, 80.0)
	var m: VoloArcade = VoloArcade.new()
	m.muri = false
	m.tetto = 12000.0
	a.modello = m
	return a


## `muso` = seno dell'angolo a cui chi gioca prova a tenere il muso
func _vola(a: Aereo, secondi: float, muso: float, emergenza: bool = false) -> void:
	for i: int in roundi(secondi * 60.0):
		a.comandi.beccheggio = clampf((muso - a.avanti().y) * 4.0, -1.0, 1.0)
		a.comandi.emergenza = emergenza
		a.modello.passo(a, DT, _mondo)


func prova_lo_slancio_resta() -> void:
	for tipo: StringName in [&"f4f", &"sbd", &"p40"]:
		var a: Aereo = _parte(tipo, 1200.0)
		var oggi: VoloArcade = VoloArcade.new()
		oggi.muri = false
		oggi.tetto = 12000.0
		oggi.imposta_aereo(tipo)
		oggi.inizia_in_rotta(0.0, 1200.0, 0.0, 0.0)
		oggi.vel = 80.0
		# mezzo secondo di leva, poi il muso resta su
		for i: int in 420:
			a.comandi.beccheggio = 1.0 if i < 30 else 0.0
			a.modello.passo(a, DT, _mondo)
			oggi.passo_grezzo(0, 100 if i < 30 else 0, 0)
		vicino(a.pos.y, oggi.py, 3.0, "%s: nei primi 7 secondi si sale come oggi" % tipo)


func prova_la_salita_che_dura_e_quella_vera() -> void:
	for tipo: StringName in [&"sbd", &"tbf", &"f4f", &"p40", &"tbd", &"p38"]:
		var vera: float = float(DatiAerei.parte(tipo, "volo")["salita_iniziale_ms"])
		for tira: float in [0.25, 0.5, 0.8]:
			var a: Aereo = _parte(tipo, 1200.0)
			_vola(a, 70.0, tira)
			var da: float = a.pos.y
			var lenta: float = 1000.0
			var ripida: float = -1.0
			for i: int in 60:
				_vola(a, 1.0, tira)
				lenta = minf(lenta, a.tas)
				ripida = maxf(ripida, a.vel.y)
			var su: float = (a.pos.y - da) / 60.0
			nota("%s, muso a %.2f: %.1f m/s di salita (vera %.1f), velocità minima %.0f, salita più ripida %.1f" % [tipo, tira, su, vera, lenta, ripida])
			verifica(su < vera * 1.15, "%s col muso a %.2f sale a %.1f m/s, il vero ne fa %.1f" % [tipo, tira, su, vera])
			verifica(lenta > 0.8 * float(DatiAerei.parte(tipo, "volo")["stallo_pulito_ms"]), "%s non resta appeso all'elica: %.0f m/s" % [tipo, lenta])
			verifica(su > vera * 0.5, "%s sale davvero: %.1f m/s" % [tipo, su])


func prova_in_piano_lo_slancio_torna() -> void:
	var a: Aereo = _parte(&"f4f", 1000.0)
	_vola(a, 30.0, 0.5)
	var m: VoloArcade = a.modello as VoloArcade
	verifica(m.speso > 0.8, "salendo mezzo minuto lo slancio finisce: %.2f" % m.speso)
	var v0: float = a.tas
	_vola(a, 30.0, 0.0)
	verifica(m.speso < VoloArcade.SLANCIO_LIBERO, "in piano torna: %.2f" % m.speso)
	verifica(a.tas > v0 + 10.0, "e la velocità pure: %.0f m/s dopo %.0f" % [a.tas, v0])


## chi tira e basta fa looping: può farne quanti vuole, ma non è un modo per salire
func prova_i_looping_non_portano_su() -> void:
	for tipo: StringName in [&"f4f", &"p38", &"a6m"]:
		var a: Aereo = _parte(tipo, 1500.0)
		var alto: float = 0.0
		for i: int in 60 * 60:
			a.comandi.beccheggio = 1.0
			a.modello.passo(a, DT, _mondo)
			alto = maxf(alto, a.pos.y)
		verifica(alto > 1580.0, "%s fa ancora i looping: cima a %.0f m" % [tipo, alto])
		verifica(a.pos.y < 2300.0, "%s dopo un minuto a leva tirata è a %.0f m" % [tipo, a.pos.y])
