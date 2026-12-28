extends Prova
## Audio in volo, sul direttore vero: tetto e priorità, ritardo, Doppler, origine mobile, raffiche, musica, radio,
## pausa, rallentatore, abitacolo, fine partita. La partita è quella finta della base.

const DT: float = 1.0 / 60.0

var d: DirettoreAudio
var p: PartitaFinta
var camera: Camera3D


## un direttore solo, con la camera ferma 12 m dietro al giocatore: i fotogrammi li chiama la prova
func _monta(partita: PartitaFinta = null) -> void:
	p = partita if partita != null else PartitaFinta.new()
	Sessione.inizia(p, {}, 7, ComandiFinti.new())
	Mondo.metti_origine(p.giocatore.pos)
	camera = Camera3D.new()
	radice.add_child(camera)
	camera.make_current()
	d = (load("res://audio/audio.tscn") as PackedScene).instantiate() as DirettoreAudio
	radice.add_child(d)
	d.imposta_camera(camera)
	_segui()


func _segui() -> void:
	camera.global_position = Mondo.in_scena(p.giocatore.pos) + Vector3(-12.0, 3.0, 0.0)


func _avanti(secondi: float) -> void:
	for i: int in int(ceil(secondi / DT - 0.001)):
		d.fotogramma(DT)


## un evento a una data distanza da chi ascolta
func _evento(tipo: Evento.Tipo, distanza: float, chi: int = -1, nome: StringName = &"", forza: float = 1.0) -> Evento:
	var e: Evento = Evento.new(tipo, d.ascolto() + Vector3(0.0, 0.0, -distanza))
	e.chi = chi
	e.nome = nome
	e.forza = forza
	d.evento(e)
	return e


func _quante(chiave: StringName) -> int:
	return d.voci.voci.filter(func(v: VoceAudio) -> bool: return v.scheda.chiave == chiave).size()


func prova_la_scena_del_volo_lo_monta() -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	p = PartitaFinta.new()
	Sessione.inizia(p, {}, 7, ComandiFinti.new())
	await fotogrammi(20)
	var a: DirettoreAudio = s.pezzi.get(&"audio") as DirettoreAudio
	verifica(a != null and DirettoreAudio.attivo == a, "ScenaVolo monta audio/audio.tscn")
	verifica(a.camera == s.regia.camera and a.scena == s, "gli ha dato camera e scena")
	verifica(a.motori.voce_propria("alto") != null, "il motore del giocatore suona")
	uguale(a.musica.stato, &"ingaggio", "i comandi finti sparano: musica d'ingaggio")
	verifica(a.musica.lettore.playing, "la musica suona")
	s.regia.vista = Regia.Vista.CABINA
	await radice.get_tree().create_timer(0.5).timeout
	verifica(BusAudio.acceso(&"Ambiente", "tettuccio"), "dentro: l'aria arriva filtrata")
	var dentro: VoceAudio = a.motori.voce_propria("alto_dentro")
	verifica(dentro != null and (a.motori.voce_propria("alto") == null or a.motori.voce_propria("alto").db < dentro.db - 12.0),
			"dentro: il motore passa agli strati dell'abitacolo")
	s.regia.vista = Regia.Vista.INSEGUI
	await radice.get_tree().create_timer(0.5).timeout
	verifica(not BusAudio.acceso(&"Ambiente", "tettuccio") and a.motori.voce_propria("alto_dentro") == null, "fuori: di nuovo aperto")


func prova_tetto_delle_voci_e_priorita() -> void:
	_monta()
	d.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	uguale(d.tetto, 32, "telefono: 32 voci")
	for i: int in 40:   # quaranta aerei addosso
		var a: Aereo = Aereo.new()
		a.id = 100 + i
		a.squadra = Mezzo.GIAPPONE
		a.tipo = &"a6m"
		a.metti(p.giocatore.pos + Vector3(60.0 + 40.0 * i, 0.0, 30.0), Vector3(1.0, 0.0, 0.0), 120.0)
		p.aerei.append(a)
	_avanti(0.1)
	var tipi: Array[Evento.Tipo] = [Evento.Tipo.ESPLOSIONE, Evento.Tipo.SCOPPIO_FLAK, Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_MARE, Evento.Tipo.SALVA_NAVE]
	var peggio: int = 0
	for i: int in 240:
		_evento(tipi[i % tipi.size()], 20.0 + i % 50, 100 + i % 40)
		_evento(Evento.Tipo.SPARO, 30.0, 100 + i % 40, &"type97")
		d.fotogramma(DT)
		peggio = maxi(peggio, d.voci_attive())
	verifica(peggio <= d.tetto, "mai oltre il tetto: %d voci" % peggio)
	verifica(d.voci.rubate + d.voci.rifiutate > 0, "il tetto ha lavorato")
	nota("40 aerei e 480 eventi: al massimo %d voci (tetto %d), %d rubate, %d rifiutate" % [peggio, d.tetto, d.voci.rubate, d.voci.rifiutate])
	verifica(d.motori.voce_propria("alto") != null and d.motori.voce_propria("alto").viva, "il proprio motore non lo zittisce nessuno")
	for id: int in [p.aerei[1].id, p.aerei[2].id, 100]:   # i due compagni e il primo nemico
		var v: VoceAudio = d.motori.voce_di(id)
		verifica(v != null and v.viva, "il motore dell'aereo %d, fra i tre più vicini, si sente" % id)
	# il gruppo di voci da solo: chi vale meno cede il posto, chi vale meno di tutti resta fuori
	d.voci.ferma_tutto()
	var s: SchedaSuono = d.tab.scheda(&"esplosione").duplicate_scheda()
	s.insieme = 999
	for i: int in 200:
		d.voci.avvia(s, 0.0, 1.0, false, Vector3.ZERO, 40)
	uguale(d.voci.voci.size(), d.tetto - DirettoreAudio.RISERVATE, "200 richieste: pieno fino al tetto e basta")
	verifica(d.voci.avvia(s, 0.0, 1.0, false, Vector3.ZERO, 30) == null, "una meno importante non entra")
	verifica(d.voci.avvia(s, 0.0, 1.0, false, Vector3.ZERO, 80) != null, "una più importante prende il posto")
	# guasto voluto: senza tetto il conto lo vede
	d.voci.tetto = 500
	for i: int in 60:
		d.voci.avvia(s, 0.0, 1.0, false, Vector3.ZERO, 40)
	verifica(d.voci_attive() > 32, "il conto vede i lettori veri: %d senza tetto" % d.voci_attive())


## chi spara sente subito di aver preso qualcuno, anche a 400 m; se il colpo è di un altro, o l'ha preso lui, no
func prova_il_colpo_a_segno_ha_un_suono_suo() -> void:
	_monta()
	var io: int = p.giocatore.id
	for caso: Array in [[Evento.Tipo.COLPO_AEREO, 100, io, &"a_segno", 1], [Evento.Tipo.COLPO_AEREO, 100, 101, &"a_segno", 0],
			[Evento.Tipo.COLPO_AEREO, io, 100, &"a_segno", 0], [Evento.Tipo.ABBATTUTO, 100, io, &"abbattuto", 1],
			[Evento.Tipo.ABBATTUTO, 100, 101, &"abbattuto", 0]]:
		d.azzera()
		var e: Evento = Evento.new(caso[0])
		e.chi = caso[1]
		e.da = caso[2]
		e.pos = p.giocatore.pos + Vector3(0, 0, -400.0)
		d.evento(e)
		uguale(_quante(caso[3]), caso[4], "%s: chi %d, da %d" % [Evento.Tipo.keys()[caso[0]], caso[1], caso[2]])


## una partita con dei bersagli a terra e in mare, come la Battaglia
class ConBersagli:
	extends PartitaFinta
	var installazioni: Dictionary = {}


func _bersaglio(x: Installazione, id: int, squadra: int, pos: Vector3, raffiche: int = 2) -> Installazione:
	x.id = id
	x.squadra = squadra
	x.pos = pos
	x.raggio = 20.0
	x.raffiche_per_cadere = raffiche
	(p as ConBersagli).installazioni[id] = x
	p.altri.append(x)
	return x


## Davide, 24/12: mitragliando un cannone, un carro o un mezzo da sbarco non si sentiva nessuna conferma
func prova_il_colpo_su_un_bersaglio_a_terra_si_conferma() -> void:
	_monta(ConBersagli.new())
	var io: int = p.giocatore.id
	var nemica: int = Mezzo.GIAPPONE if p.giocatore.squadra != Mezzo.GIAPPONE else Mezzo.USA
	var la: Vector3 = p.giocatore.pos + Vector3(0.0, -400.0, -300.0)
	var cannone: Installazione = _bersaglio(Installazione.new(), 200, nemica, la)
	_bersaglio(Installazione.new(), 201, p.giocatore.squadra, la + Vector3(100.0, 0.0, 0.0))
	_bersaglio(Installazione.new(), 202, nemica, la + Vector3(200.0, 0.0, 0.0), 0)
	_bersaglio(Veicolo.new(), 203, nemica, la + Vector3(300.0, 0.0, 0.0))
	var colpo: Callable = func(tipo: Evento.Tipo, scarto: float, da: int) -> int:
		d.azzera()
		var e: Evento = Evento.new(tipo, la + Vector3(scarto, 0.0, 0.0))
		e.da = da
		d.evento(e)
		return _quante(&"a_segno")
	uguale(colpo.call(Evento.Tipo.COLPO_TERRA, 10.0, io), 1, "sul cannone nemico")
	uguale(colpo.call(Evento.Tipo.COLPO_TERRA, 10.0, 101), 0, "di un altro")
	uguale(colpo.call(Evento.Tipo.COLPO_TERRA, 40.0, io), 0, "fuori dal raggio")
	uguale(colpo.call(Evento.Tipo.COLPO_TERRA, 100.0, io), 0, "su un cannone amico")
	uguale(colpo.call(Evento.Tipo.COLPO_TERRA, 200.0, io), 0, "su ciò che la mitraglia non butta giù")
	uguale(colpo.call(Evento.Tipo.COLPO_MARE, 300.0, io), 1, "sul mezzo da sbarco in mare")
	uguale(colpo.call(Evento.Tipo.COLPO_MARE, 10.0, io), 0, "in mare valgono solo i mezzi")
	cannone.vivo = false
	uguale(colpo.call(Evento.Tipo.COLPO_TERRA, 10.0, io), 0, "già distrutto")


func prova_il_bersaglio_che_salta_suona_abbattuto_una_volta() -> void:
	_monta(ConBersagli.new())
	var io: int = p.giocatore.id
	var nemica: int = Mezzo.GIAPPONE if p.giocatore.squadra != Mezzo.GIAPPONE else Mezzo.USA
	var cannone: Installazione = _bersaglio(Installazione.new(), 200, nemica, p.giocatore.pos + Vector3(0.0, -400.0, -300.0))
	var suo: Installazione = _bersaglio(Installazione.new(), 201, p.giocatore.squadra, cannone.pos + Vector3(100.0, 0.0, 0.0))
	for caso: Array in [[Evento.Tipo.ESPLOSIONE, cannone.pos, 200, io, &"cannone", 1], [Evento.Tipo.NAVE_AFFONDA, cannone.pos, 900, io, &"di_lato", 1],
			[Evento.Tipo.ESPLOSIONE, cannone.pos, 200, 101, &"cannone", 0], [Evento.Tipo.ESPLOSIONE, suo.pos, 201, io, &"cannone", 0],
			[Evento.Tipo.ESPLOSIONE, cannone.pos, 100, io, &"aereo", 0]]:
		d.azzera()
		var e: Evento = Evento.new(caso[0], caso[1])
		e.chi = caso[2]
		e.da = caso[3]
		e.nome = caso[4]
		d.evento(e)
		uguale(_quante(&"abbattuto"), caso[5], "%s %s: chi %d, da %d" % [Evento.Tipo.keys()[caso[0]], caso[4], caso[2], caso[3]])
	# l'aereo abbattuto e il suo scoppio nello stesso istante: un suono solo
	d.azzera()
	for tipo: Evento.Tipo in [Evento.Tipo.ABBATTUTO, Evento.Tipo.ESPLOSIONE] as Array[Evento.Tipo]:
		var e: Evento = Evento.new(tipo, cannone.pos)
		e.chi = 100
		e.da = io
		e.nome = &"aereo" if tipo == Evento.Tipo.ESPLOSIONE else &""
		d.evento(e)
	uguale(_quante(&"abbattuto"), 1, "aereo: una volta sola")


## la conferma si fa largo: armi e motori scendono per un attimo, il resto no
func prova_sotto_il_colpo_a_segno_armi_e_motore_scendono() -> void:
	_monta()
	var db: Callable = func(bus: StringName) -> float:
		return (BusAudio.effetto(bus, "abbassa") as AudioEffectAmplify).volume_db
	d.fotogramma(DT)
	var prima: Array = [db.call(&"Armi"), db.call(&"Motori"), db.call(&"Effetti")]
	for caso: Array in [[Evento.Tipo.COLPO_AEREO, 0.25], [Evento.Tipo.ABBATTUTO, 0.6]]:
		var e: Evento = Evento.new(caso[0], p.giocatore.pos + Vector3(0.0, 0.0, -400.0))
		e.chi = 100
		e.da = p.giocatore.id
		d.evento(e)
		d.fotogramma(DT)
		verifica(db.call(&"Armi") <= prima[0] - 6.0, "le armi scendono: %.1f dB" % db.call(&"Armi"))
		verifica(db.call(&"Motori") <= prima[1] - 6.0, "il motore scende: %.1f dB" % db.call(&"Motori"))
		vicino(db.call(&"Effetti"), prima[2], 0.01, "il bus della conferma no")
		_avanti(caso[1])
		vicino(db.call(&"Armi"), prima[0], 0.01, "poi le armi tornano su")
		vicino(db.call(&"Motori"), prima[1], 0.01, "e il motore")


func prova_il_suono_viaggia_a_343() -> void:
	_monta()
	var arriva: Callable = func(distanza: float, chiave: StringName) -> float:
		d.azzera()
		_evento(Evento.Tipo.ESPLOSIONE, distanza)
		var t: float = 0.0
		while _quante(chiave) == 0 and t < 8.0:
			d.fotogramma(DT)
			t += DT
		return t
	vicino(arriva.call(343.0, &"esplosione"), 1.0, 0.03, "a 343 m arriva dopo un secondo")
	vicino(arriva.call(20.0, &"esplosione"), 0.06, 0.03, "a 20 m è subito")
	vicino(arriva.call(1715.0, &"esplosione_lontana"), 5.0, 0.03, "a 1715 m arriva dopo 5 s, col suono lontano")
	uguale(_quante(&"esplosione"), 0, "lontano non si usa lo scoppio vicino")
	# guasto voluto: senza ritardo la misura lo vede
	d.velocita_suono = 1e9
	var subito: float = arriva.call(343.0, &"esplosione")
	verifica(subito < 0.9, "senza ritardo il controllo fallirebbe (%.2f s)" % subito)
	d.velocita_suono = DirettoreAudio.SUONO
	# su di me: subito, senza viaggio
	d.azzera()
	_evento(Evento.Tipo.COLPO_AEREO, 3.0, p.giocatore.id)
	uguale(_quante(&"lamiera_mia"), 1, "il colpo sulla mia lamiera si sente nello stesso istante")


func prova_doppler_e_scatto_dell_origine() -> void:
	_monta()
	var a: Aereo = p.aerei[1]
	a.squadra = Mezzo.GIAPPONE
	a.tipo = &"a6m"
	p.giocatore.vel = Vector3.ZERO
	a.metti(p.giocatore.pos + Vector3(600.0, 0.0, 40.0), Vector3(-1.0, 0.0, 0.0), 150.0)
	a.giri = 0.5
	p.aerei = [p.giocatore, a]
	var base: float = lerpf(0.82, 1.08, 0.5)
	_avanti(0.1)
	var v: VoceAudio = d.motori.voce_di(a.id)
	var lettore: AudioStreamPlayer3D = v.lettore as AudioStreamPlayer3D
	vicino(lettore.pitch_scale / base, 343.0 / (343.0 - 150.0), 0.03, "in avvicinamento a 150 m/s il tono sale")
	verifica(v.pos.distance_to(p.giocatore.pos) > 700.0, "e si sente dov'era quando il suono è partito (%.0f m)" % v.pos.distance_to(p.giocatore.pos))
	a.vel = -a.vel
	_avanti(0.05)
	vicino(lettore.pitch_scale / base, 343.0 / (343.0 + 150.0), 0.03, "in allontanamento scende")
	var prima: Vector3 = lettore.global_position - camera.global_position
	var tono: float = lettore.pitch_scale
	# lo scatto di 1024 m: la scena intera si sposta, fra chi ascolta e chi suona non deve cambiare niente
	Mondo.metti_origine(Mondo.origine + Vector3(Mondo.SCATTO_ORIGINE, 0.0, 0.0))
	_segui()
	vicino((lettore.global_position - camera.global_position - prima).length(), 0.0, 0.05, "spostato subito, anche prima del fotogramma")
	d.fotogramma(DT)
	vicino((lettore.global_position - camera.global_position - prima).length(), 0.0, 0.05, "stesso posto rispetto all'ascolto")
	vicino(lettore.pitch_scale, tono, 0.001, "nessun Doppler falso")
	# guasto voluto: senza ascoltare l'origine il suono salta
	Mondo.origine_spostata.disconnect(d._origine_spostata)
	Mondo.metti_origine(Mondo.origine + Vector3(Mondo.SCATTO_ORIGINE, 0.0, 0.0))
	_segui()
	verifica((lettore.global_position - camera.global_position - prima).length() > 1000.0, "senza l'aggancio il salto si vedrebbe")
	Mondo.origine_spostata.connect(d._origine_spostata)


func prova_raffica_un_anello_non_cento_colpi() -> void:
	_monta()
	var io: int = p.giocatore.id
	var chiavi: Dictionary = {}
	for passo: int in 60:
		if passo % 5 == 0:
			_evento(Evento.Tipo.SPARO, 2.0, io, &"m2_127")
		d.fotogramma(DT)
		chiavi[_quante(&"mia_mg50")] = true
	uguale(chiavi.keys(), [1], "per un secondo di fuoco un solo anello, sempre acceso")
	var motori: AudioEffectAmplify = BusAudio.effetto(&"Motori", "abbassa") as AudioEffectAmplify
	verifica(motori.volume_db <= -3.0, "mentre spari il motore si fa indietro, e ogni colpo si stacca (%.1f dB)" % motori.volume_db)
	_avanti(0.3)
	_avanti(0.5)
	vicino(motori.volume_db, 0.0, 0.1, "poi il motore torna pieno")
	uguale(_quante(&"mia_mg50"), 0, "lasciato il grilletto si ferma")
	uguale(_quante(&"mia_mg50_coda"), 1, "con la sua coda")
	uguale(d.raffiche.arma(&"type99_20", Mezzo.GIAPPONE), &"cannone20", "il 20 mm ha il suo")
	uguale(d.raffiche.arma(&"", Mezzo.GIAPPONE), &"mg77", "senza nome vale la squadra")
	# un nemico a 686 m: la raffica arriva dopo due secondi
	d.azzera()
	var n: Aereo = p.aerei[1]
	n.squadra = Mezzo.GIAPPONE
	n.pos = d.ascolto() + Vector3(0.0, 0.0, -686.0)
	var parte: float = -1.0
	for passo: int in 240:
		if passo < 60 and passo % 5 == 0:
			var e: Evento = Evento.new(Evento.Tipo.SPARO, n.pos)
			e.chi = n.id
			d.evento(e)
		d.fotogramma(DT)
		if parte < 0.0 and _quante(&"mg77") > 0:
			parte = (passo + 1) * DT
	vicino(parte, 2.0, 0.05, "la raffica nemica arriva col ritardo del suono")
	uguale(_quante(&"mg77"), 0, "e poi finisce")
	verifica(d.raffiche.in_corso.is_empty(), "nessuna raffica appesa")


## Davide, 25/12: «il sibilo non va bene, è troppo, rimuovilo». Sparando si sente la raffica e basta
func prova_nessun_sibilo_sui_colpi() -> void:
	verifica(not FileAccess.get_file_as_string(TabellaSuoni.VIA).contains("sibilo"), "nessun sibilo nella tabella dei suoni")
	_monta()
	for passo: int in 60:
		if passo % 5 == 0:
			_evento(Evento.Tipo.SPARO, 2.0, p.giocatore.id, &"m2_127")
		d.fotogramma(DT)
	uguale(_quante(&"mia_mg50"), 1, "la raffica c'è")


func prova_motori_per_famiglia() -> void:
	_monta()
	var di: Callable = func(tipo: StringName, squadra: int) -> StringName:
		var a: Aereo = Aereo.new()
		a.tipo = tipo
		a.squadra = squadra
		return d.motori.famiglia(a)
	for t: StringName in [&"f4f", &"f4u"]:
		uguale(di.call(t, Mezzo.USA), &"radiale", "%s: radiale" % t)
	uguale(di.call(&"a6m", Mezzo.GIAPPONE), &"radiale_giapponese", "lo Zero ha il suo timbro")
	uguale(di.call(&"p51", Mezzo.USA), &"linea", "il Mustang ha il motore in linea")
	uguale(di.call(&"nuovo", Mezzo.GIAPPONE), &"radiale_giapponese", "uno sconosciuto va per squadra")
	# manetta e giri: cambiano strati e tono
	p.giocatore.giri = 0.1
	p.giocatore.comandi.manetta = 0.0
	_avanti(2.0)
	var basso: VoceAudio = d.motori.voce_propria("basso")
	var tono: float = basso.tono
	verifica(d.motori.voce_propria("alto") == null or d.motori.voce_propria("alto").db < basso.db - 10.0, "al minimo comanda lo strato basso")
	p.giocatore.giri = 1.0
	p.giocatore.comandi.manetta = 1.0
	_avanti(1.5)
	var alto: VoceAudio = d.motori.voce_propria("alto")
	verifica(alto != null and alto.viva and (not basso.viva or basso.db < alto.db - 10.0), "a tutta manetta comanda quello alto")
	verifica(d.motori._proprio["basso"].voce == null or d.motori._proprio["basso"].voce.tono > tono, "e il tono sale")


## in mezzo a tanti aerei quello al limite dei posti entrava e usciva a ogni sorpasso, e il suo motore ripartiva da capo (25/12, Midway)
func prova_motori_altrui_non_ripartono_di_continuo() -> void:
	_monta()
	_avanti(0.1)      # così le voci sanno dov'è chi ascolta
	var qui: Vector3 = p.giocatore.pos
	var tanti: Array[Aereo] = []
	for k: int in 4:
		var a: Aereo = Aereo.new()
		a.id = 900 + k
		a.tipo = &"a6m"
		a.squadra = Mezzo.GIAPPONE
		a.vivo = true
		tanti.append(a)
	for ampiezza: float in [60.0, 700.0]:      # si sfiorano, poi si scavalcano di molto
		d.motori.ferma()
		var voci: Dictionary[int, VoceAudio] = {}
		var partenze: Dictionary[int, int] = {}
		for passo: int in int(10.0 / DT):
			for k: int in 4:
				tanti[k].pos = qui + Vector3(0.0, 0.0, -1000.0 + ampiezza * sin(passo * DT * TAU + k * TAU / 4.0))
			d.voci.aggiorna(DT)
			d.motori.altri(tanti, p.giocatore, qui, Vector3.ZERO, 2)
			for a: Aereo in tanti:
				var v: VoceAudio = d.motori.voce_di(a.id)
				if v != null and v != voci.get(a.id):
					partenze[a.id] = partenze.get(a.id, 0) + 1
				voci[a.id] = v
		var piu: int = 0
		for id: int in partenze:
			piu = maxi(piu, partenze[id])
		verifica(piu >= 1 and piu <= 3, "scavalcandosi di %d m ogni motore parte al massimo 3 volte in 10 s (%d)" % [ampiezza, piu])
		if ampiezza < 100.0:
			uguale(partenze.size(), 2, "chi ha la voce la tiene, se l'altro è vicino uguale")
	d.motori.ferma()


func prova_aria_mare_stallo_picchiata() -> void:
	_monta()
	var a: Aereo = p.giocatore
	a.tas = 60.0
	_avanti(0.1)
	var piano: float = d.ambiente.strati[&"vento"].voce.db
	a.tas = 180.0
	_avanti(0.1)
	verifica(d.ambiente.strati[&"vento"].voce.db > piano + 8.0, "il vento cresce con la velocità")
	verifica(not d.ambiente.strati[&"mare"].suona() and not d.ambiente.strati[&"vibrazione"].suona(), "in quota e in volo dritto: né mare né vibrazione")
	a.stallo = 0.8
	a.vel = Vector3(100.0, -90.0, 0.0)
	a.tas = 190.0
	a.pos.y = 40.0
	_segui()
	_avanti(0.1)
	verifica(d.ambiente.strati[&"vibrazione"].suona(), "in stallo la cellula vibra")
	verifica(d.ambiente.strati[&"picchiata"].suona(), "in picchiata fischia")
	verifica(d.ambiente.strati[&"mare"].suona(), "a 40 m si sente il mare")
	_evento(Evento.Tipo.INCENDIO, 1.0, a.id, &"motore", 1.0)
	_avanti(0.1)
	verifica(d.ambiente.strati[&"fuoco_mio"].suona(), "a bordo brucia")
	_evento(Evento.Tipo.INCENDIO, 1.0, a.id, &"motore", 0.0)
	_avanti(0.1)
	verifica(not d.ambiente.strati[&"fuoco_mio"].suona(), "spento")


func prova_la_musica_cambia_a_battuta() -> void:
	_monta()
	var albero: SceneTree = radice.get_tree()
	var misura: Callable = func() -> float:
		d.azzera()
		await fotogrammi(1)
		d.fotogramma(DT)
		var t0: int = Time.get_ticks_msec()
		await albero.create_timer(0.5).timeout
		uguale(d.musica.clip_in_corso(), &"calma", "parte calma")
		_evento(Evento.Tipo.SPARO, 2.0, p.giocatore.id)
		d.fotogramma(DT)
		uguale(d.musica.stato, &"ingaggio", "uno sparo chiede l'ingaggio")
		while d.musica.clip_in_corso() != &"ingaggio" and Time.get_ticks_msec() - t0 < 5000:
			await albero.process_frame
		return (Time.get_ticks_msec() - t0) / 1000.0
	var battuta: float = 4.0 * 60.0 / 103.0
	var quando: float = await misura.call()
	vicino(quando, battuta, 0.3, "il cambio aspetta la fine della battuta")
	nota("ingaggio chiesto a 0,5 s, partito a %.2f s (battuta %.2f s)" % [quando, battuta])
	_avanti(float(d.tab.grezza["musica"]["regia"]["battaglia_s"]) + 1.0)
	uguale(d.musica.stato, &"ripresa", "finito il combattimento si riparte con un'altra musica")
	var fine: Evento = Evento.new(Evento.Tipo.FINE)
	fine.nome = &"sconfitta"
	d.evento(fine)
	uguale(d.musica.stato, &"sconfitta", "finale perso")
	_evento(Evento.Tipo.SPARO, 2.0, p.giocatore.id)
	d.fotogramma(DT)
	uguale(d.musica.stato, &"sconfitta", "il finale non si interrompe")
	d.azzera()
	d.fotogramma(DT)
	fine.nome = &"vittoria"
	d.evento(fine)
	uguale(d.musica.stato, &"vittoria", "finale vinto")
	d.silenzio(true)
	_avanti(0.5)
	verifica(d.musica.lettore.volume_db < -60.0, "kill cam: la musica tace")
	d.silenzio(false)
	_avanti(1.5)
	vicino(d.musica.lettore.volume_db, float(d.tab.grezza["musica"]["db"]), 0.1, "e poi torna")
	# guasto voluto: con il cambio immediato la misura lo vede
	d.musica.flusso.erase_transition(AudioStreamInteractive.CLIP_ANY, AudioStreamInteractive.CLIP_ANY)
	d.musica.flusso.add_transition(AudioStreamInteractive.CLIP_ANY, AudioStreamInteractive.CLIP_ANY,
			AudioStreamInteractive.TRANSITION_FROM_TIME_IMMEDIATE, AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_CROSS, 1.0)
	var subito: float = await misura.call()
	verifica(subito < battuta - 0.5, "un cambio senza aspettare la battuta si vedrebbe (%.2f s)" % subito)


func prova_radio_filtro_e_abbassamento() -> void:
	_monta()
	var parola: AudioStream = d.tab.scheda(&"sirena").flussi[0]   # un file qualsiasi al posto di una voce
	_avanti(0.1)
	d.radio(null, 1.0)
	_avanti(0.3)
	verifica(BusAudio.acceso(&"Voci", "radio_alti") and BusAudio.acceso(&"Voci", "radio_bassi"), "filtro del 1942 acceso")
	# lo squelch è brevissimo e su una macchina carica può essere già finito: si guarda che sia partito (23/12, rosso una volta su tante)
	verifica(d.voci._ultima.has(&"squelch_apri") and _quante(&"squelch_apri") <= 1 and _quante(&"fruscio") == 1, "squelch d'apertura e fruscio")
	verifica(d.abbassamento <= -8.0, "il mondo scende di %.1f dB" % d.abbassamento)
	vicino((BusAudio.effetto(&"Armi", "abbassa") as AudioEffectAmplify).volume_db, d.abbassamento, 0.01, "davvero sul bus Armi")
	var motore: float = (BusAudio.effetto(&"Motori", "abbassa") as AudioEffectAmplify).volume_db
	verifica(motore >= -11.0 and motore <= -8.0, "il rombo del motore resta sotto le voci: %.1f dB" % motore)
	var sotto: float = (BusAudio.effetto(&"Musica", "abbassa") as AudioEffectAmplify).volume_db
	verifica(sotto >= -7.0 and sotto <= -3.0, "sotto le voci la musica si fa da parte ma resta: %.1f dB" % sotto)
	_avanti(1.5)
	verifica(not d.parlato.trasmette and not BusAudio.acceso(&"Voci", "radio_alti"), "chiuso il canale, filtro spento")
	for i: int in 30:                       # lo squelch di chiusura suona in tempo vero: su una macchina occupata ci mette di più
		await radice.get_tree().create_timer(0.1).timeout
		_avanti(1.0)
		if absf(d.abbassamento) < 0.01:
			break
	vicino(d.abbassamento, 0.0, 0.01, "il mondo risale")
	# una voce data da fuori passa dalla stessa coda (le battute vere: prova_radio.gd)
	d.azzera()
	d.radio(parola)
	d.fotogramma(DT)
	# lo squelch è brevissimo: su un computer lento può essere già finito. Si guarda che sia partito (e mai due insieme)
	verifica(d.voci._ultima.has(&"squelch_apri") and _quante(&"squelch_apri") <= 1, "uno squelch solo")
	verifica(d.parlato.lettore.playing and d.parlato.lettore.bus == &"Voci", "la voce passa dal bus Voci")
	d.voce(parola)
	verifica(not BusAudio.acceso(&"Voci", "radio_alti") and not d.parlato.trasmette and d.parlato.lettore.playing,
			"il personaggio in scena parla senza filtro")
	_avanti(0.3)
	verifica(d.abbassamento <= -8.0, "e il mondo scende anche per lui")
	# il nemico alla radio non si sente
	d.azzera()
	p.aerei[1].squadra = Mezzo.GIAPPONE
	_evento(Evento.Tipo.RADIO, 1.0, p.aerei[1].id, &"frase")
	d.fotogramma(DT)
	verifica(not d.parlato.trasmette and d.coda_radio.attesa.is_empty(), "la radio giapponese non arriva nelle cuffie")


func prova_pausa_rallentatore_e_fine() -> void:
	_monta()
	var albero: SceneTree = radice.get_tree()
	_evento(Evento.Tipo.SPARO, 2.0, p.giocatore.id)
	_evento(Evento.Tipo.INCENDIO, 1.0, p.giocatore.id, &"motore", 1.0)
	_avanti(0.2)
	await fotogrammi(2)
	var tono: float = (d.motori.voce_propria("alto").lettore as AudioStreamPlayer).pitch_scale
	Engine.time_scale = 0.25
	d.fotogramma(DT * 0.25)
	vicino((d.motori.voce_propria("alto").lettore as AudioStreamPlayer).pitch_scale / tono, 0.625, 0.02, "rallentatore: giù di tono, ma non di quattro volte")
	Engine.time_scale = 1.0
	d.fotogramma(DT)
	albero.paused = true
	var clic: AudioStreamPlayer = SuoniUI.suona(&"clic")
	# si guarda a ogni fotogramma e si ascolta la fine: su una macchina carica il clic finisce prima di essere visto suonare
	var suonato: Array[bool] = [false]
	clic.finished.connect(func() -> void: suonato[0] = true)
	for i: int in 3:
		await fotogrammi(1)
		suonato[0] = suonato[0] or not is_instance_valid(clic) or (clic.playing and clic.can_process())
	var fermi: bool = true
	for l: Node in d.find_children("*", "AudioStreamPlayer", true, false):
		fermi = fermi and not l.get(&"playing")
	verifica(fermi, "in pausa è tutto fermo")
	verifica(suonato[0], "tranne l'interfaccia")
	albero.paused = false
	await fotogrammi(2)
	d.fotogramma(DT)
	verifica(d.voci_attive() > 2 and d.motori.voce_propria("alto").viva, "tolta la pausa riprende da dov'era (%d voci)" % d.voci_attive())
	_evento(Evento.Tipo.ESPLOSIONE, 2000.0)
	d.radio(null, 5.0)
	Sessione.chiudi()
	await fotogrammi(2)
	uguale(d.voci_attive(), 0, "partita chiusa: nessun lettore acceso")
	verifica(d.coda.is_empty() and d.raffiche.in_corso.is_empty() and d.voci.voci.is_empty(), "niente in coda")
	verifica(not BusAudio.acceso(&"Voci", "radio_alti") and (BusAudio.effetto(&"Motori", "abbassa") as AudioEffectAmplify).volume_db == 0.0, "bus come nuovi")
	p = PartitaFinta.new()
	Sessione.inizia(p, {}, 8, ComandiFinti.new())
	uguale(d.voci_attive(), 0, "la partita nuova parte pulita")
	d.fotogramma(DT)
	verifica(d.voci_attive() > 0, "e riparte")
	d.queue_free()
	await albero.create_timer(0.5).timeout
	uguale(albero.root.find_children("*", "AudioStreamPlayer", true, false).size() + albero.root.find_children("*", "AudioStreamPlayer3D", true, false).size(), 0,
			"tolto il volo non resta nessun lettore")
	verifica(DirettoreAudio.attivo == null, "né il direttore")
