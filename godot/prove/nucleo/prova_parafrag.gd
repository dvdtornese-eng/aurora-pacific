extends "res://prove/nucleo/base_battaglia.gd"
## Le bombe col paracadutino (parafrag): un tocco ne lascia una fila, si fermano in aria, scoppiano quando chi le ha lasciate è via.

const Caduta := preload("res://interfaccia/hud/caduta.gd")

var _lontano: float = 0.0       ## m fra chi l'ha lasciata e l'ultimo scoppio


## `quanti` aerei parcheggiati in fila verso nord, ogni 40 m, a quota zero
func _pronta(quanti: int, altro: Dictionary = {}, gruppi: Array = []) -> Battaglia:
	var fila: Array = []
	for i: int in quanti:
		fila.append({"id": "p%d" % i, "tipo": "bimotore_parcheggiato", "parte": "giappone", "pos": [0, 0, -40 * i], "rotta": 0, "raggio_m": 18, "bombe_per_cadere": 1, "brucia": "medio"})
	var m: Dictionary = _missione(gruppi, {"bersagli": fila, "ambiente": TERRA})
	m.merge(altro, true)
	var b: Battaglia = _apri(m)
	_vola(b, 0.1)
	b.carica(b.giocatore, &"parafrag_x35")
	return b


## il giocatore verso nord, `prima` metri a sud del primo aereo, dritto e in piano
func _metti(b: Battaglia, prima: float, quota: float, lato: float = 0.0, v: Vector3 = Vector3(0, 0, -94)) -> void:
	b.giocatore.pos = Vector3(lato, quota, prima)
	b.giocatore.vel = v
	b.giocatore.assetto = Basis.looking_at(v.normalized(), Vector3.UP).get_rotation_quaternion()
	(b.giocatore.modello as VoloArcade).inizia(b.giocatore)       # chi vola tiene il conto per sé: va avvisato


## un tocco (o niente), poi dritto finché le bombe non sono scoppiate
func _tocca(b: Battaglia, secondi: float, tocco: bool = true) -> Array[Evento]:
	var tutti: Array[Evento] = []
	var c: ComandiVolo = ComandiVolo.new()
	for i: int in int(secondi * 60.0):
		c.sgancio = tocco and i == 0
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		for x: Evento in b.eventi:
			if x.tipo == Evento.Tipo.SCOPPIO_BOMBA:
				_lontano = (b.giocatore.pos - x.pos).length()
		tutti.append_array(b.eventi)
	return tutti


func _caduti(b: Battaglia) -> int:
	return b.installazioni.values().filter(func(x: Installazione) -> bool: return not x.vivo).size()


func prova_un_tocco_una_fila() -> void:
	var b: Battaglia = _pronta(8)
	uguale([b.giocatore.carico_rimasto, b.giocatore.frenate], [35, true], "trentacinque a bordo")
	_metti(b, 95.0, 35.0)
	var tocco: float = b.secondi()
	var e: Array[Evento] = _tocca(b, 7.0)
	uguale([_quanti(e, Evento.Tipo.SGANCIO), _quanti(e, Evento.Tipo.SCOPPIO_BOMBA), b.giocatore.carico_rimasto], [9, 9, 26], "nove giù, nove scoppi, il resto a bordo")
	verifica(_caduti(b) >= 4, "lungo la fila ne prende quattro o più (%d)" % _caduti(b))
	uguale(_quanti(e, Evento.Tipo.COLPO_AEREO), 0, "le schegge non raggiungono chi le ha lasciate")
	uguale(b.giocatore.salute, 1.0, "che non si è fatto niente")
	verifica(b.secondi() - tocco > 6.0 and b.ordigni.is_empty(), "e in aria non resta niente")
	for i: int in 5:
		_tocca(b, 3.0)
	uguale(b.giocatore.carico_rimasto, 0, "quattro tocchi e la stiva è vuota")


func prova_scoppiano_dietro() -> void:
	for quota: float in [15.0, 30.0, 60.0]:
		var b: Battaglia = _pronta(1)
		_metti(b, 500.0, quota)
		b.semina(b.giocatore, &"giocatore", 1)
		var e: Array[Evento] = _tocca(b, quota / 14.0 + 3.0, false)
		var giu: Evento = e.filter(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.SCOPPIO_BOMBA)[0]
		verifica(_lontano > 60.0, "da %.0f m: allo scoppio l'aereo è già a %.0f m" % [quota, _lontano])
		verifica(500.0 - giu.pos.z < 110.0, "la calotta la ferma: cade a %.0f m da dove è partita" % (500.0 - giu.pos.z))


## il gesto è la direzione: di traverso alla fila se ne prende uno, a cinquanta metri di lato nessuno
func prova_conta_tirare_dritto_lungo_la_fila() -> void:
	var b: Battaglia = _pronta(8)
	_metti(b, -120.0, 35.0, -200.0, Vector3(94, 0, 0))
	_tocca(b, 7.0)
	verifica(_caduti(b) <= 1, "di traverso al massimo uno (%d)" % _caduti(b))
	b = _pronta(8)
	_metti(b, 95.0, 35.0, 50.0)
	_tocca(b, 7.0)
	uguale(_caduti(b), 0, "cinquanta metri di lato: niente")


## il vento le porta via: più si vola alti, più si allontanano
func prova_il_vento() -> void:
	var fuori: Array[float] = []
	for quota: float in [25.0, 120.0]:
		var b: Battaglia = _pronta(0, {"ambiente": {"mappa": "mare", "ora": 9.0, "livello": 0.2, "foschia": 0.1, "vento": [4, 0, 0]}})
		_metti(b, 0.0, quota)
		var e: Array[Evento] = _tocca(b, quota / 14.0 + 4.0)
		fuori.append((e.filter(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.SCOPPIO_BOMBA)[0] as Evento).pos.x)
	verifica(fuori[0] > 2.0 and fuori[1] > fuori[0] * 3.0, "di lato %.0f m da basso, %.0f da alto" % fuori)


## il cerchietto e i puntini del mirino sono dove le bombe cadono davvero, e si accendono solo quando una va a segno
func prova_il_mirino_dice_la_verita() -> void:
	var accesi: int = 0
	var spenti: int = 0
	for quota: float in [20.0, 45.0, 90.0]:
		for lato: float in [0.0, 14.0, 45.0]:
			for prima: float in [95.0, 420.0]:
				for giu: float in [0.0, -4.0]:
					var b: Battaglia = _pronta(3, {"ambiente": {"mappa": "mare", "ora": 9.0, "livello": 0.2, "foschia": 0.1, "vento": [2, 0, 1]}})
					_metti(b, prima + 47.0, quota - giu * 0.5, lato, Vector3(0, giu, -94))
					_vola(b, 0.5)                                # l'aereo prende la sua andatura
					var r: Caduta.Previsione = Caduta.prevedi(b)
					var come: String = "quota %.0f, %.0f m prima, %.0f di lato, %.0f in giù" % [quota, prima, lato, giu]
					verifica(r != null and r.tocchi.size() == Ordigno.A_FILA - 1, "il mirino c'è: " + come)
					if r == null:
						continue
					var scoppi: Array[Evento] = _tocca(b, quota / 14.0 + 5.0).filter(func(x: Evento) -> bool: return x.tipo == Evento.Tipo.SCOPPIO_BOMBA)
					uguale(scoppi.size(), Ordigno.A_FILA, "tutte a terra: " + come)
					if scoppi.size() != Ordigno.A_FILA:
						continue
					scoppi.sort_custom(func(x: Evento, y: Evento) -> bool: return x.pos.z > y.pos.z)
					verifica(Compiti.piano(scoppi[0].pos, r.punto) < 4.0, "la prima dove dice il cerchietto (%.1f m): %s" % [Compiti.piano(scoppi[0].pos, r.punto), come])
					verifica(Compiti.piano(scoppi[-1].pos, r.tocchi[-1]) < 9.0, "l'ultima dove dice il puntino (%.1f m): %s" % [Compiti.piano(scoppi[-1].pos, r.tocchi[-1]), come])
					if (r.preso != null) == (_caduti(b) > 0):
						accesi += int(r.preso != null)
						spenti += int(r.preso == null)
					else:
						verifica(false, "il mirino dice %s, ne cadono %d: %s" % [r.preso != null, _caduti(b), come])
	verifica(accesi >= 8 and spenti >= 8, "%d volte acceso, %d spento, sempre giusto" % [accesi, spenti])


## i compagni: bassi, ognuno la sua fila lungo la strada che fa
func prova_i_compagni_seminano() -> void:
	var g: Dictionary = _gruppo("s", "b25", "usa", 1, [0, 60, 3000], 0, {"tipo": "bombarda", "bersagli": ["p0"], "aerei_per_bersaglio": 1, "separa_a_m": 2500, "errore_m": 4,
		"quota_m": 30, "uscita": "via"}, {"carico": "parafrag_x35", "ruolo": "bombardiere", "velocita": 105})
	var b: Battaglia = _pronta(8, {"punti": {"via": [0, 60, -9000]}}, [g])
	var e: Array[Evento] = _vola(b, 45.0)
	uguale(_quanti(e, Evento.Tipo.SGANCIO), 35, "tutto il carico in una fila sola")
	verifica(_caduti(b) == 2, "lungo la fila, ma chi non è chi gioca ne distrugge al massimo uno su tre (%d su 8)" % _caduti(b))
	uguale(b.vivi(&"s"), 1, "e passa oltre intero")


## la fotografia del punto di ripresa in mezzo a una fila: da lì in poi succede la stessa cosa
func prova_si_riprende_a_meta_fila() -> void:
	var b: Battaglia = _pronta(4)
	_metti(b, 95.0, 35.0)
	b.semina(b.giocatore, &"giocatore", Ordigno.A_FILA)
	_vola(b, 0.7)
	var c: Battaglia = b.istantanea() as Battaglia
	verifica(c != null, "si fotografa")
	if c == null:
		return
	_vola(b, 6.0)
	_vola(c, 6.0)
	uguale([c.giocatore.carico_rimasto, _caduti(c), _impronta(c)], [b.giocatore.carico_rimasto, _caduti(b), _impronta(b)], "identiche")
