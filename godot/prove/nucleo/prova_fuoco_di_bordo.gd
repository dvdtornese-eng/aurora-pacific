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
func _ritmo(b: Battaglia, metri: float, secondi: float, sopra: StringName = &"") -> Vector2i:
	var nave: Nave = b.per_nave.get(sopra)
	for n: Nave in b.navi:
		if sopra == &"" and n.vivo and n.squadra != b.giocatore.squadra and n.classe != &"trasporto" and (nave == null or n.pos.x > nave.pos.x):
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
	# 24/12, Davide: chi è a tiro spara (prova_a_tiro). Tacciono prima dell'allarme solo negli attacchi a sorpresa
	b.sorpresa = true
	var fermi: Vector2i = _ritmo(b, 600.0, 3.0)
	uguale(fermi, Vector2i.ZERO, "di sorpresa: le navi che non sono ancora in assetto non sparano")
	b.sorpresa = false
	for x: Batteria in b.batterie:
		x.accesa = true
	var vicino: Vector2i = _ritmo(b, 600.0, 10.0)
	verifica(vicino.x >= 600, "da vicino almeno 60 colpi al secondo (%d in 10 s)" % vicino.x)
	verifica(vicino.x <= 3000, "mai più di 300 colpi al secondo (%d in 10 s)" % vicino.x)
	verifica(vicino.y >= 10, "da vicino almeno uno scoppio dei pezzi grossi al secondo (%d in 10 s)" % vicino.y)
	verifica(b.fuoco_bordo.presi > 0, "da vicino qualche colpo lo prende: si sente e trema (%d)" % b.fuoco_bordo.presi)
	var lontano: Vector2i = _ritmo(b, 3200.0, 10.0)
	verifica(lontano.x > 0 and lontano.x < vicino.x * 0.6, "a più di 3 km si spara ancora, ma molto meno (%d contro %d)" % [lontano.x, vicino.x])
	# Davide, 25/12: «la contraerea mi seguiva anche quando ero molto lontano dalle navi»
	_ritmo(b, 3200.0, 8.0)      # arrivano quelli già in volo
	uguale(_ritmo(b, 3200.0, 10.0).y, 0, "oltre i 2,5 km niente scoppi messi davanti a lui")
	_ritmo(b, 60000.0, 1.0)
	uguale(_ritmo(b, 60000.0, 5.0).x, 0, "fuori portata nessuno spara")


## Davide, 24/12: «se ci sono più navi o più postazioni che ti sparano devono essere di più»
func prova_piu_navi_piu_scoppi() -> void:
	var tante: Battaglia = _partita(true)
	var una: Battaglia = _partita(true)
	for b: Battaglia in [tante, una]:
		for x: Batteria in b.batterie:
			x.accesa = true
	var grosse: Array[Nave] = []
	for n: Nave in una.navi:
		if n.squadra != una.giocatore.squadra and n.classe in FuocoDiBordo.GROSSI:
			grosse.append(n)
	verifica(grosse.size() >= 3, "la missione ha almeno tre navi da guerra (%d)" % grosse.size())
	for n: Nave in grosse.slice(1):
		n.vivo = false
	for x: Batteria in una.batterie:
		if x.a_bordo == null and not Batteria.MITRAGLIERE.has(x.arma):
			x.vivo = false
	var chi: StringName = una.per_nave.find_key(grosse[0])
	var con_tante: int = _ritmo(tante, 900.0, 30.0, chi).y      # accanto alla stessa nave
	var con_una: int = _ritmo(una, 900.0, 30.0, chi).y
	# dal 30/12 la contraerea è a cono: fitta già sopra una nave sola, di più in mezzo alla flotta, mai oltre CONO_SCOPPI
	verifica(con_una >= 60 and con_una <= 200, "una nave sola: fuoco pieno nel suo cono (%d in 30 s)" % con_una)
	verifica(con_tante >= con_una * 1.2 and con_tante <= 30.0 * FuocoDiBordo.CONO_SCOPPI + 2.0, "con più navi di più, ma mai un muro (%d contro %d)" % [con_tante, con_una])


## Davide, 24/12: «gli scoppi li devo vedere davanti a me». Nascono avanti, di lato alla rotta, mai nel mirino, e qualcuno vicino
func prova_scoppi_davanti_a_chi_gioca() -> void:
	var b: Battaglia = _partita(true)
	for x: Batteria in b.batterie:
		x.accesa = true
	var nave: Nave = null
	for n: Nave in b.navi:
		if n.squadra != b.giocatore.squadra and n.classe != &"trasporto" and (nave == null or n.pos.x > nave.pos.x):
			nave = n
	b.giocatore.vel = Vector3(0.0, 0.0, -110.0)
	var quanti: int = 0
	var fuori: int = 0
	var vicini: int = 0
	for i: int in int(30.0 / Partita.DT):
		b.giocatore.pos = nave.pos + Vector3(900.0, 250.0, 0.0)
		b.eventi.clear()
		b.fuoco_bordo.passo(Partita.DT, b)
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo != Evento.Tipo.SCOPPIO_FLAK:
				continue
			var d: Vector3 = e.pos - b.giocatore.pos
			var gradi: float = rad_to_deg(d.angle_to(b.giocatore.vel))
			quanti += 1
			vicini += int(d.length() < 130.0)
			fuori += int(-d.z < 50.0 or d.length() > 700.0 or gradi < 5.5 or gradi > 35.0 or absf(rad_to_deg(atan(d.x / -d.z))) > 30.5)
	verifica(quanti >= 80 and quanti <= 220, "da vicino ci si vola in mezzo, senza muro di fumo (%d scoppi in 30 s)" % quanti)
	verifica(fuori == 0, "tutti davanti, nella visuale e fuori dal mirino (%d fuori posto su %d)" % [fuori, quanti])
	verifica(vicini >= 5 and vicini <= 45, "qualcuno passa vicino e scuote, senza far tremare di continuo (%d)" % vicini)


## Davide, 24/12: «le navi sparano con tante mitragliatrici ciascuna, stessa cosa a terra». In mezzo secondo, da ogni nave che spara
## partono colpi da molti punti diversi, lungo i due lati
func prova_tante_canne_insieme() -> void:
	var b: Battaglia = _partita(true)
	for x: Batteria in b.batterie:
		x.accesa = true
	_ritmo(b, 600.0, 2.0)
	var punti: Dictionary = {}          # chi → punti da cui è partito un colpo
	var dritta: Dictionary = {}
	for i: int in int(0.5 / Partita.DT):
		_ritmo(b, 600.0, Partita.DT)
		for e: Evento in b.eventi:
			if e.tipo != Evento.Tipo.SPARO or e.forza <= 0.0:
				continue
			for n: Nave in b.navi:
				var qui: Vector3 = n.assetto.inverse() * (e.pos - n.pos)
				if absf(qui.x) <= n.larga() * 0.5 and absf(qui.z) <= n.lunga() * 0.5 and qui.y > 0.0 and qui.y < 60.0:
					punti[n.id] = punti.get(n.id, {})
					punti[n.id][qui.snapped(Vector3.ONE * 3.0)] = true
					dritta[n.id] = dritta.get(n.id, 0) | (1 if qui.x > 0.0 else 2)
	var tante: int = 0
	var due_lati: int = 0
	for id: int in punti:
		tante += int((punti[id] as Dictionary).size() >= 6)
		due_lati += int(dritta[id] == 3)
	verifica(tante >= 2, "almeno due navi sparano ognuna con sei canne o più in mezzo secondo (%d)" % tante)
	verifica(due_lati >= 2, "da tutti e due i lati (%d)" % due_lati)


## (29/12) fuoco incrociato da più lati. Le stesse 48 bocche si spartiscono fra tante navi; una sola le ha tutte
func prova_le_bocche_si_spartiscono_fra_le_navi() -> void:
	var b: Battaglia = _partita(true)
	b.sorpresa = false
	b.tacete = false
	b.batterie.clear()
	b.navi.clear()
	for i: int in 10:
		var n: Nave = Nave.new()
		n.id = 9000 + i
		n.classe = &"portaerei"
		n.squadra = Mezzo.GIAPPONE if b.giocatore.squadra == Mezzo.USA else Mezzo.USA
		n.pos = b.giocatore.pos + Vector3(1000.0 + 150.0 * i, 0.0, 0.0)
		b.navi.append(n)
	b.fuoco_bordo._scegli(b, b.giocatore)
	var bocche: int = 0
	for q: int in b.fuoco_bordo.quante:
		bocche += q
	verifica(b.fuoco_bordo.spara.size() >= 8, "con dieci navi a tiro ne sparano almeno otto (%d)" % b.fuoco_bordo.spara.size())
	verifica(bocche <= FuocoDiBordo.CANNE, "e le bocche in tutto restano quelle di prima (%d)" % bocche)
	b.navi.resize(1)
	b.fuoco_bordo._scegli(b, b.giocatore)
	uguale(Array(b.fuoco_bordo.quante), [16], "una nave sola spara con tutte le sue")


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


## cabrando dritti il «di lato» si ricava dall'assetto: una volta dava un numero al posto di un vettore
func prova_scoppio_in_verticale() -> void:
	var b: Battaglia = _partita(true)
	b.giocatore.assetto = Quaternion(Vector3.RIGHT, PI * 0.5)
	b.giocatore.vel = Vector3(0.0, 110.0, 0.0)
	var p: Vector3 = b.fuoco_bordo.davanti(b, b.giocatore)
	verifica(p.y > b.giocatore.pos.y, "lo scoppio nasce davanti anche salendo in verticale")
