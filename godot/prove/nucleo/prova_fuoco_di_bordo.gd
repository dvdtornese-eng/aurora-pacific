extends Prova
## Richiesta di Davide (23/12 sera): «quando mi avvicino alle navi avversarie deve esserci tanta contraerea che mi spara».
## Da vicino il cielo è pieno, da lontano meno, fuori portata niente; e il resto della partita va come senza.


func _partita(con_fuoco: bool) -> Battaglia:
	var m: Dictionary = Campagna.missione(&"op3-s1").duplicate(true)
	m["senza_danni"] = true
	m["fuoco_di_bordo"] = con_fuoco
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	return b


## la partita va avanti `secondi`
func _avanti(b: Battaglia, secondi: float) -> void:
	var chi: PilotaMissione = PilotaMissione.per(&"op3-s1", 3) as PilotaMissione
	for i: int in int(secondi / Partita.DT):
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1


## solo il fuoco di bordo, con chi gioca fermo a `metri` dalla nave più a est della flotta nemica (verso est, così nessuna è più vicina):
## colpi leggeri e scoppi dei pezzi grossi in `secondi`
func _ritmo(b: Battaglia, metri: float, secondi: float) -> Vector2i:
	var nave: Nave = null
	for n: Nave in b.navi:
		if n.squadra != b.giocatore.squadra and n.classe != &"trasporto" and (nave == null or n.pos.x > nave.pos.x):
			nave = n
	var prima: Vector2i = Vector2i(b.fuoco_bordo.sparati, b.fuoco_bordo.scoppiati)
	for i: int in int(secondi / Partita.DT):
		b.giocatore.pos = nave.pos + Vector3(metri, 250.0, 0.0)
		b.eventi.clear()
		b.fuoco_bordo.passo(Partita.DT, b)
		b.passo_n += 1
	return Vector2i(b.fuoco_bordo.sparati, b.fuoco_bordo.scoppiati) - prima


func prova_piu_vicino_piu_fuoco() -> void:
	var b: Battaglia = _partita(true)
	var fermi: Vector2i = _ritmo(b, 600.0, 3.0)
	uguale(fermi, Vector2i.ZERO, "le navi che non sono ancora in assetto non sparano")
	for x: Batteria in b.batterie:
		x.accesa = true
	var vicino: Vector2i = _ritmo(b, 600.0, 10.0)
	verifica(vicino.x >= 350, "da vicino almeno 35 colpi al secondo anche da una nave sola (%d in 10 s)" % vicino.x)
	verifica(vicino.x <= 910, "mai più di 90 colpi al secondo (%d in 10 s)" % vicino.x)
	verifica(vicino.y >= 10, "da vicino almeno uno scoppio dei pezzi grossi al secondo (%d in 10 s)" % vicino.y)
	verifica(b.fuoco_bordo.presi > 0, "da vicino qualche colpo lo prende: si sente e trema (%d)" % b.fuoco_bordo.presi)
	var lontano: Vector2i = _ritmo(b, 3200.0, 10.0)
	verifica(lontano.x > 0 and lontano.x < vicino.x * 0.6, "a più di 3 km si spara ancora, ma molto meno (%d contro %d)" % [lontano.x, vicino.x])
	_ritmo(b, 60000.0, 1.0)
	uguale(_ritmo(b, 60000.0, 5.0).x, 0, "fuori portata nessuno spara")


## i colpi in più sono dritti sul bersaglio (con un poco di dispersione) e partono dal ponte delle navi
func prova_colpi_dritti_dal_ponte() -> void:
	var b: Battaglia = _partita(true)
	for x: Batteria in b.batterie:
		x.accesa = true
	var spari: int = 0
	var storti: int = 0
	b.giocatore.vel = Vector3.ZERO
	for giro: int in 3:
		_ritmo(b, 600.0, 1.0)
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.SPARO and e.forza > 0.0:
				spari += 1
				storti += int(e.verso.dot((b.giocatore.pos - e.pos).normalized()) < cos(0.12))
				storti += int(e.pos.y < 5.0 or e.pos.y > 80.0)
	_ritmo(b, 600.0, 0.02)
	verifica(storti == 0, "ogni colpo parte dal ponte ed è puntato su chi gioca (%d storti su %d)" % [storti, spari])


## il resto della partita va come senza, chi gioca compreso: nessun danno, nessun aereo spostato
func prova_il_resto_della_partita_va_come_senza() -> void:
	var con: Battaglia = _partita(true)
	var senza: Battaglia = _partita(false)
	_avanti(con, 150.0)
	_avanti(senza, 150.0)
	verifica(con.fuoco_bordo.sparati > 0, "in missione il fuoco di bordo arriva (%d colpi, %d scoppi)" % [con.fuoco_bordo.sparati, con.fuoco_bordo.scoppiati])
	uguale(senza.fuoco_bordo.sparati, 0, "e si può spegnere dai dati")
	uguale(con.aerei.size(), senza.aerei.size(), "stessi aerei")
	var diversi: Array[String] = []
	for i: int in mini(con.aerei.size(), senza.aerei.size()):
		var a: Aereo = con.aerei[i]
		var z: Aereo = senza.aerei[i]
		if a.vivo != z.vivo or a.pos.distance_to(z.pos) > 0.01 or (a.danni as Danni).colpi_presi != (z.danni as Danni).colpi_presi:
			diversi.append("%d %s" % [a.id, con.gruppo_di(a.id)])
	uguale(diversi, [] as Array[String], "aerei, rotte e colpi presi come senza")
	uguale(con.esito, senza.esito, "stesso esito")
