extends Prova
## Le navi colpite e ciò che corre sull'acqua: il fuoco resta attaccato al ponte, chi va giù smette di bruciare quando è sotto, i siluri
## lasciano la scia e i periscopi il loro taglio. La nave la muove la simulazione vera (nucleo/missione/navigazione.gd).

const POSTO: Vector3 = Vector3(9000.0, 0.0, -7000.0)

var _palco: Node3D
var _viste: Dictionary[int, VistaMezzo] = {}
var _mare: Battaglia


func _effetti(profilo: String = "mobile") -> Effetti:
	Mondo.metti_origine(POSTO)
	Mondo.scorre = false
	Mondo.tempo = 100.0
	_viste.clear()
	_mare = Battaglia.new()
	_palco = Node3D.new()
	_palco.position = -Mondo.origine
	radice.add_child(_palco)
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(e)
	e.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	e.metti_viste(_viste)
	return e


func _nave(id: int, nodi: float = 12.0, classe: StringName = &"portaerei", tipo: StringName = &"yorktown") -> Nave:
	var n := Nave.new()
	n.id = id
	n.tipo = tipo
	n.classe = classe
	n.nodi = nodi
	n.nodi_ordinati = nodi
	n.pos = POSTO + Vector3(id * 600.0, 0.0, 0.0)
	Navigazione.posa(n, 0.0, 1.0)
	var v := VistaNave.new()
	_palco.add_child(v)
	v.prepara(n, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.disegna(1.0, 0.016)
	_viste[id] = v
	return n


func _evento(tipo: Evento.Tipo, pos: Vector3, chi: int = -1, nome: StringName = &"", forza: float = 1.0, vel: Vector3 = Vector3.ZERO) -> Evento:
	var e := Evento.new(tipo, pos)
	e.chi = chi
	e.nome = nome
	e.forza = forza
	e.vel = vel
	return e


func _affonda(e: Effetti, n: Nave, come: StringName) -> void:
	n.affonda = true
	n.affonda_da = _mare.passo_n
	n.affonda_come = come
	e.evento(_evento(Evento.Tipo.NAVE_AFFONDA, n.pos, n.id, come))


## a dieci fotogrammi al secondo: qui contano i secondi di nave, non la morbidezza
func _passa(e: Effetti, secondi: float) -> void:
	for i: int in roundi(secondi * 60.0):
		_mare.passo_n += 1
		for v: VistaMezzo in _viste.values():
			if v.mezzo is Nave:
				Navigazione.passo(_mare, v.mezzo as Nave, Partita.DT)
		if i % 6 == 5:
			Mondo.tempo += 0.1
			for v: VistaMezzo in _viste.values():
				v.passo_fatto()
				v.disegna(1.0, 0.1)
			e.fotogramma(0.1)


func prova_il_fuoco_segue_il_ponte() -> void:
	var e: Effetti = _effetti()
	var n: Nave = _nave(1, 20.0)
	e.evento(_evento(Evento.Tipo.INCENDIO, n.pos + n.assetto * Vector3(6.0, 17.0, 40.0), 1, &"ponte", 0.8))
	uguale(e.navi.fuochi(1), 1, "un focolaio")
	uguale(e.scoppi.vivi(), 0, "il fuoco della nave non occupa i posti degli scoppi")
	_passa(e, 20.0)
	var s: EffettiNavi.Stato = e.navi._stati[1]
	var fiamma: Transform3D = s.nodo.multimesh.get_instance_transform(Scoppi.SBUFFI_AEREO - EffettiNavi.FIAMME * e.navi.focolai)
	if DisplayServer.get_name() != "headless":                  # senza scheda grafica i disegni non si rileggono
		verifica(fiamma.basis.x.distance_to(n.pos + n.assetto * Vector3(6.0, 17.0, 40.0)) < 8.0, "dopo duecento metri le fiamme sono ancora sul ponte")
	verifica(e.navi._sulla_nave(s, s.fuochi[0].locale).distance_to(n.pos + n.assetto * Vector3(6.0, 17.0, 40.0)) < 3.0, "il focolaio sta sul ponte che si vede")
	verifica(s.n > 20 and s.n < 90, "il fumo esce di continuo ma non riempie i posti (%d sbuffi in 20 s)" % s.n)


func prova_un_siluro_non_accende_il_fuoco_sott_acqua() -> void:
	var e: Effetti = _effetti()
	var n: Nave = _nave(1)
	e.evento(_evento(Evento.Tipo.INCENDIO, n.pos + n.assetto * Vector3(14.0, -3.0, 20.0), 1, &"ponte", 0.6))
	verifica(e.navi._stati[1].fuochi[0].locale.y >= n.ponte(), "scoppia sotto, brucia sopra")
	_passa(e, 1.0)
	uguale(e.navi.fuochi(1), 1, "e resta acceso")


func prova_i_colpi_vicini_ingrossano_lo_stesso_fuoco() -> void:
	var e: Effetti = _effetti()
	var n: Nave = _nave(1)
	for z: float in [0.0, 8.0, 15.0]:
		e.evento(_evento(Evento.Tipo.INCENDIO, n.pos + n.assetto * Vector3(0.0, 17.0, z), 1, &"ponte", 0.5))
	uguale(e.navi.fuochi(1), 1, "tre bombe nello stesso posto: un fuoco solo")
	verifica(e.navi._stati[1].fuochi[0].forza > 0.6, "ma più grosso")
	for z: float in [-90.0, 90.0, 60.0, -60.0]:
		e.evento(_evento(Evento.Tipo.INCENDIO, n.pos + n.assetto * Vector3(0.0, 17.0, z), 1, &"ponte", 0.5))
	uguale(e.navi.fuochi(1), e.navi.focolai, "e mai più di %d per nave" % e.navi.focolai)


## come va giù in ognuno dei modi: brucia, si spegne quando l'acqua arriva, e dopo un po' non costa più niente
func prova_chi_affonda_brucia_e_poi_si_spegne() -> void:
	var e: Effetti = _effetti()
	for come: StringName in [&"di_lato", &"di_prua", &"esplosa"]:
		var n: Nave = _nave(2)
		e.evento(_evento(Evento.Tipo.INCENDIO, n.pos + Vector3(0.0, 17.0, 30.0), 2, &"ponte", 0.9))
		_affonda(e, n, come)
		_passa(e, 6.0)
		verifica(e.navi.fuochi(2) >= 1, "%s: brucia mentre va giù" % come)
		verifica(e.scoppi.vivi() >= 1, "%s: scoppi a bordo" % come)
		var dura: float = Navigazione.DURA[come]
		_passa(e, dura - 5.0)
		uguale(e.navi.fuochi(2), 0, "%s: sott'acqua non brucia niente" % come)
		verifica(e.chiazze.quante() >= 3, "%s: sul mare restano schiuma e nafta" % come)
		_passa(e, EffettiNavi.DURA_FUMO + 50.0)
		uguale(e.navi.quante(), 0, "%s: finito il fumo il disegno è libero" % come)
		uguale(e.scoppi.vivi(), 0, "%s: anche il fuoco sul mare si spegne" % come)
		e.svuota()


func prova_un_sommergibile_ribolle_e_non_brucia() -> void:
	var e: Effetti = _effetti()
	var n: Nave = _nave(3, 4.0, &"sommergibile", &"periscopio")
	_passa(e, 1.0)
	uguale(e.scie.quante(), 1, "il periscopio taglia l'acqua")
	_affonda(e, n, &"sotto")
	_passa(e, 1.0)
	uguale(e.navi.fuochi(3), 0, "niente fuoco")
	uguale(e.scie.quante(), 0, "e niente più taglio")
	for p: Scoppi.Posto in e.scoppi._posti:
		verifica(p.id < 0 or p.nome == &"ribolle", "solo acqua che ribolle, non «%s»" % p.nome)
	verifica(e.scoppi.vivi() >= 1, "l'acqua ribolle")


func prova_la_scia_del_siluro() -> void:
	var e: Effetti = _effetti()
	e.evento(_evento(Evento.Tipo.SILURO_IN_ACQUA, POSTO, 70, &"", 1.0, Vector3(0.0, 0.0, -20.0)))
	verifica(e.scie.in_corsa(70), "corre")
	_passa(e, 10.0)
	# è arrivato a fine corsa: affonda in silenzio, senza spruzzi
	var prima: int = e.scoppi._numero
	e.evento(_evento(Evento.Tipo.SCOPPIO_BOMBA, POSTO + Vector3(0.0, 0.0, -200.0), -1, &"mare", 0.0))
	uguale(e.scoppi._numero, prima, "a fine corsa nessuno scoppio")
	verifica(not e.scie.in_corsa(70), "la scia non si allunga più")
	uguale(e.scie.quante(), 1, "ma resta sull'acqua")
	_passa(e, ScieMare.RESTA + ScieMare.RITARDO + 1.0)
	uguale(e.scie.quante(), 0, "e poi svanisce")
	# uno che si rompe entrando fa solo lo spruzzo
	e.evento(_evento(Evento.Tipo.SCOPPIO_BOMBA, POSTO, -1, &"mare", 0.0))
	uguale(e.scoppi._numero, prima + 1, "rotto entrando: uno spruzzo")
	for p: Scoppi.Posto in e.scoppi._posti:
		if p.id >= 0 and p.nato == Mondo.tempo:
			uguale(p.nome, &"tuffo", "e nessuno scoppio")


func prova_siluro_a_segno_e_siluro_guasto() -> void:
	var e: Effetti = _effetti()
	e.evento(_evento(Evento.Tipo.SILURO_IN_ACQUA, POSTO, 70, &"", 1.0, Vector3(0.0, 0.0, -20.0)))
	_passa(e, 3.0)
	var prima: int = e.scoppi._numero
	e.evento(_evento(Evento.Tipo.SILURO_A_SEGNO, POSTO + Vector3(0.0, 0.0, -60.0), 1, &"", 0.0))
	uguale(e.scoppi._numero, prima, "guasto: solo un tonfo")
	verifica(not e.scie.in_corsa(70), "ma la corsa è finita")
	e.evento(_evento(Evento.Tipo.SILURO_A_SEGNO, POSTO + Vector3(0.0, 0.0, -60.0), 1, &"", 1.0))
	uguale(e.scoppi._numero, prima + 1, "buono: la colonna d'acqua")


## il siluro sparisce dalla simulazione anche senza eventi (partita interrotta, missione che lo toglie): la scia non corre all'infinito
func prova_la_scia_finisce_col_siluro() -> void:
	var e: Effetti = _effetti()
	var o := Ordigno.new()
	o.id = 71
	o.tipo = &"siluro_mk13"
	o.pos = POSTO
	var v := VistaTerra.new()
	_palco.add_child(v)
	v.prepara(o, load("res://profili/mobile.tres") as ProfiloGrafico)
	_viste[71] = v
	e.evento(_evento(Evento.Tipo.SILURO_IN_ACQUA, POSTO, 71, &"", 1.0, Vector3(17.0, 0.0, 0.0)))
	_passa(e, 1.0)
	verifica(e.scie.in_corsa(71), "corre finché c'è")
	_viste.erase(71)
	v.queue_free()
	_passa(e, 0.2)
	verifica(not e.scie.in_corsa(71), "tolto il siluro, la scia si ferma")


func prova_tante_navi_insieme() -> void:
	var e: Effetti = _effetti()
	for id: int in range(1, 13):
		var n: Nave = _nave(id)
		e.evento(_evento(Evento.Tipo.INCENDIO, n.pos + Vector3(0.0, 17.0, 0.0), id, &"ponte", 0.7))
	verifica(e.navi.quante() <= 5, "sul telefono fumano insieme al massimo cinque navi")
	for i: int in 40:
		e.evento(_evento(Evento.Tipo.SILURO_IN_ACQUA, POSTO + Vector3(i * 30.0, 0.0, 0.0), 200 + i, &"", 1.0, Vector3(0.0, 0.0, -20.0)))
	verifica(e.scie.quante() <= ScieMare.POSTI_TELEFONO, "e le scie hanno un tetto")
	e.svuota()
	uguale(e.navi.quante() + e.scie.quante(), 0, "partita nuova: mare pulito")
