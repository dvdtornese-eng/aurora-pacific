extends "res://prove/nucleo/base_battaglia.gd"
## La bomba con la spoletta ritardata: bassa e veloce rimbalza sul mare fino alla fiancata, e scoppia dopo. Il mirino dice la verità.

const Caduta := preload("res://interfaccia/hud/caduta.gd")


func _pronta(rotta: float, nodi: float, carico: StringName, classe: String = "trasporto") -> Battaglia:
	var b: Battaglia = _apri(_missione([], {"navi": [{"id": "x", "tipo": "kongomaru", "classe": classe, "parte": "giappone", "pos": [0, 0, 6000], "rotta": rotta,
		"nodi": nodi, "resiste": 2, "compito": {"tipo": "naviga", "schiva_m": 0}}]}))
	_vola(b, 0.1)
	b.carica(b.giocatore, carico)
	return b


## il giocatore a `quota` metri, a `prima` metri dalla nave, spostato di lato: molla e va via
func _lascia(b: Battaglia, prima: float, quota: float, lato: float = 0.0, veloce: float = 108.0) -> Caduta.Previsione:
	var n: Nave = b.per_nave[&"x"]
	b.giocatore.pos = n.pos + Vector3(lato, quota + 1.6, -prima)
	b.giocatore.vel = Vector3(0.0, 0.0, veloce)
	b.giocatore.assetto = Basis.looking_at(Vector3.BACK, Vector3.UP).get_rotation_quaternion()
	var r: Caduta.Previsione = Caduta.prevedi(b)
	b._molla(b.giocatore, &"giocatore", null, b.velocita_di_sgancio())
	b.giocatore.pos = Vector3(0.0, 4000.0, -9000.0)
	b.giocatore.vel = Vector3(0.0, 0.0, -100.0)
	return r


func prova_rimbalza_e_scoppia_dopo() -> void:
	var b: Battaglia = _pronta(90.0, 9.0, &"bombe_500_rit_x4")
	var n: Nave = b.per_nave[&"x"]
	_lascia(b, 430.0, 35.0)
	var e: Array[Evento] = []
	var presa: float = -1.0
	var scoppio: float = -1.0
	for i: int in 12 * 60:
		var x: Array[Evento] = _vola(b, 1.0 / 60.0)
		for y: Evento in x:
			if y.tipo == Evento.Tipo.RIMBALZO and y.nome == &"nave":
				presa = b.secondi()
				uguale(y.chi, n.id, "dice quale nave")
			if y.tipo == Evento.Tipo.SCOPPIO_BOMBA:
				scoppio = b.secondi()
		e.append_array(x)
	verifica(_quanti(e, Evento.Tipo.RIMBALZO, &"mare") >= 1, "da 35 metri e a 430 dalla nave tocca l'acqua e salta")
	uguale(_quanti(e, Evento.Tipo.RIMBALZO, &"nave"), 1, "poi batte sulla fiancata")
	vicino(scoppio - presa, Ordigno.RITARDO, 0.1, "e scoppia dopo, quando chi l'ha lasciata è già di là")
	uguale(_quanti(e, Evento.Tipo.NAVE_AFFONDA), 1, "alla linea d'acqua vale per due: il trasporto va giù")
	verifica(b.ordigni.is_empty(), "e non resta niente in aria")


func prova_troppo_alta_o_senza_ritardo() -> void:
	for caso_: Array in [[&"bombe_500_rit_x4", 150.0, "da 150 metri entra ed è finita lì"], [&"bombe_500_x4", 35.0, "una bomba normale scoppia al primo tocco"]]:
		var b: Battaglia = _pronta(90.0, 0.0, caso_[0])
		_lascia(b, 1200.0, caso_[1])
		var e: Array[Evento] = _vola(b, 14.0)
		uguale(_quanti(e, Evento.Tipo.RIMBALZO), 0, caso_[2])
		uguale(_quanti(e, Evento.Tipo.SCOPPIO_BOMBA, &"mare"), 1, "e la colonna è in mare")


## da vicino e da lontano, basso e meno basso, nave ferma e in corsa: acceso = presa, spento = mancata
func prova_il_mirino_dice_la_verita() -> void:
	var prese: int = 0
	var mancate: int = 0
	for quota: float in [18.0, 35.0, 60.0]:
		for prima: float in [260.0, 420.0, 560.0, 900.0]:
			for lato: float in [0.0, 30.0, 110.0]:
				var b: Battaglia = _pronta(70.0, 14.0, &"bombe_500_rit_x4")
				var come: String = "quota %.0f, %.0f m prima, %.0f di lato" % [quota, prima, lato]
				var r: Caduta.Previsione = _lascia(b, prima, quota, lato)
				verifica(r != null and not r.siluro, "il mirino c'è: " + come)
				if r == null:
					continue
				var e: Array[Evento] = _vola(b, 13.0)
				var dritta: bool = _quanti(e, Evento.Tipo.RIMBALZO, &"diretta") == 1       # arrivata senza toccare l'acqua: presa anche lei
				var presa: bool = _quanti(e, Evento.Tipo.RIMBALZO, &"nave") == 1 or dritta
				if dritta:
					uguale(_quanti(e, Evento.Tipo.RIMBALZO, &"mare"), 0, "chi arriva dritta non ha toccato l'acqua: " + come)
				uguale(r.preso != null, presa, "e dice la verità: " + come)
				uguale(_quanti(e, Evento.Tipo.SCOPPIO_BOMBA), 1, "uno scoppio solo: " + come)
				prese += int(presa)
				mancate += int(not presa)
	verifica(prese >= 9, "dai posti giusti si prende (%d)" % prese)
	verifica(mancate >= 6, "da troppo lontano o di lato no (%d)" % mancate)


## i compagni: bassi, due bombe a testa no, una; nessuno finisce contro gli alberi
func prova_i_compagni_a_rimbalzo() -> void:
	var g: Dictionary = _gruppo("s", "b25", "usa", 3, [0, 300, 14000], 0, {"tipo": "silura", "bersagli": ["x"], "aerei_per_bersaglio": 3, "separa_a_m": 2500, "uscita": "via"},
			{"carico": "bombe_500_rit_x4", "ruolo": "silurante", "velocita": 105})
	var b: Battaglia = _apri(_missione([g], {"punti": {"via": [-9000, 60, -9000]}, "navi": [{"id": "x", "tipo": "kongomaru", "classe": "trasporto", "parte": "giappone",
		"pos": [0, 0, 5000], "rotta": 90, "nodi": 9, "compito": {"tipo": "naviga", "schiva_m": 0}}]}))
	var alti: float = 0.0
	var e: Array[Evento] = []
	for i: int in 130 * 60:
		var x: Array[Evento] = _vola(b, 1.0 / 60.0)
		for y: Evento in x:
			if y.tipo == Evento.Tipo.SGANCIO:
				alti = maxf(alti, y.pos.y)
		e.append_array(x)
	uguale(_quanti(e, Evento.Tipo.SGANCIO), 3, "sganciano tutti e tre")
	verifica(alti > 5.0 and alti < 60.0, "bassi (il più alto a %.0f m)" % alti)
	verifica(_quanti(e, Evento.Tipo.RIMBALZO, &"nave") >= 2, "almeno due su tre a segno (%d)" % _quanti(e, Evento.Tipo.RIMBALZO, &"nave"))
	uguale(b.vivi(&"s"), 3, "nessuno contro gli alberi o in mare")
