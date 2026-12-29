extends Prova
## I suoni registrati e ciò che li fa partire: cannoni delle batterie, siluri a vuoto, strati dei motori, passaggio
## radente, navi, musica di tensione, radio di Honolulu (con eventi finti), musica dei menu, peso della cartella.

const DT: float = 1.0 / 60.0
const CARTELLA: String = "res://audio/suoni/"
const PESO_MASSIMO: int = 6_000_000     ## byte, musica compresa
const NOTA_MASSIMA: float = 15.5        ## dB: oltre, un colpo «suona». I tin tin di prima stavano a 18 e 24, le lamiere vere fra 8 e 14
const FINESTRA: int = 4096              ## campioni guardati per cercare una nota (93 ms)

var d: DirettoreAudio
var p: PartitaFinta


## un direttore solo, con la camera ferma 12 m dietro al giocatore: i fotogrammi li chiama la prova
func _monta(missione: StringName = &"") -> void:
	p = PartitaFinta.new()
	Sessione.inizia(p, {}, 7, ComandiFinti.new())
	p.missione = missione
	Mondo.metti_origine(p.giocatore.pos)
	var camera: Camera3D = Camera3D.new()
	radice.add_child(camera)
	camera.make_current()
	d = (load("res://audio/audio.tscn") as PackedScene).instantiate() as DirettoreAudio
	radice.add_child(d)
	d.imposta_camera(camera)
	camera.global_position = Mondo.in_scena(p.giocatore.pos) + Vector3(-12.0, 3.0, 0.0)


func _avanti(secondi: float) -> void:
	for i: int in int(ceil(secondi / DT - 0.001)):
		d.fotogramma(DT)


func _evento(tipo: Evento.Tipo, distanza: float, chi: int = -1, nome: StringName = &"", forza: float = 1.0) -> Evento:
	var e: Evento = Evento.new(tipo, d.ascolto() + Vector3(0.0, 0.0, -distanza))
	e.chi = chi
	e.nome = nome
	e.forza = forza
	d.evento(e)
	return e


func _in_viaggio() -> PackedStringArray:
	var fuori: PackedStringArray = PackedStringArray()
	for v: Dictionary in d.coda:
		for k: String in v["chiavi"]:
			fuori.append(k)
	return fuori


func _nemico(id: int, dove: Vector3, velocita: Vector3, tipo: StringName = &"a6m") -> Aereo:
	var a: Aereo = Aereo.new()
	a.id = id
	a.squadra = Mezzo.GIAPPONE
	a.tipo = tipo
	a.metti(dove, velocita.normalized() if velocita.length() > 0.1 else Vector3.FORWARD, velocita.length())
	p.aerei.append(a)
	return a


func prova_cannoni_delle_batterie_un_colpo_per_sparo() -> void:
	_monta()
	_evento(Evento.Tipo.SPARO, 600.0, 900, &"flak_76", 0.0)
	_evento(Evento.Tipo.SPARO, 700.0, 901, &"cannone_navale_127", 0.0)
	uguale(_in_viaggio(), PackedStringArray(["cannone_contraereo", "cannone_navale"]), "due cannonate in viaggio")
	verifica(d.raffiche.in_corso.is_empty(), "e nessuna raffica: il 127 navale non è un cannoncino automatico")
	# controprova: una mitragliera resta una raffica
	_evento(Evento.Tipo.SPARO, 200.0, 902, &"m2_50")
	verifica(d.raffiche.in_corso.size() == 1 and _in_viaggio().size() == 2, "la .50 di bordo è una raffica")
	uguale(d.raffiche.arma(&"hispano", Mezzo.USA), &"cannone20", "l'Hispano è un 20 mm")
	uguale(d.raffiche.arma(&"an_30", Mezzo.USA), &"mg77", "la .30 suona leggera")


## Davide, 23/12 notte: cannoni di navi e contraerea, vicini e lontani, non lo stesso suono abbassato di volume
func prova_i_cannoni_lontani_hanno_il_loro_suono() -> void:
	_monta()
	_evento(Evento.Tipo.SALVA_NAVE, 200.0)
	_evento(Evento.Tipo.SPARO, 250.0, 900, &"flak_76", 0.0)
	_evento(Evento.Tipo.SALVA_NAVE, 2400.0)
	_evento(Evento.Tipo.SPARO, 1500.0, 901, &"flak_76", 0.0)
	_avanti(8.0)
	var sentiti: PackedStringArray = PackedStringArray()
	for v: VoceAudio in d.voci.voci:
		if String(v.scheda.chiave).begins_with("cannone"):
			sentiti.append(String(v.scheda.chiave))
	sentiti.sort()
	uguale(sentiti, PackedStringArray(["cannone_contraereo", "cannone_contraereo_lontano", "cannone_navale", "cannone_navale_lontano"]), "vicini e lontani")
	var lontani: Dictionary = d.tab.grezza["armi"]["colpi_lontani"]
	for cannone: String in (d.tab.grezza["armi"]["colpi_singoli"] as Dictionary).values():
		verifica(lontani.has(cannone), "%s ha il suo suono da lontano" % cannone)
		for chiave: String in (lontani.get(cannone, {}) as Dictionary).get("lontano", []):
			verifica(d.tab.scheda(StringName(chiave)) != null, "la scheda %s esiste" % chiave)


## R08: l'attacco a una nave o a una base dei tuoi si sente anche da 15 km, dalla sua parte; quello ai nemici resta com'era
func prova_l_allarme_dei_tuoi_arriva_da_ogni_distanza() -> void:
	_monta()
	var nostra: Aereo = _nemico(90, p.giocatore.pos + Vector3(900.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	nostra.squadra = p.giocatore.squadra
	var loro: Aereo = _nemico(91, p.giocatore.pos + Vector3(1900.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	_avanti(0.1)     # il direttore sa dov'è chi ascolta
	# prima uno scafo nemico colpito accanto: la sua sirena non deve togliere il posto all'allarme dei tuoi
	_evento(Evento.Tipo.ALLARME, 500.0, loro.id, &"nave")
	for caso: Array in [[&"nave", &"allarme_mio"], [&"base", &"sirena_mia"]]:
		_evento(Evento.Tipo.ALLARME, 15000.0, nostra.id, caso[0])
		var suo: VoceAudio = _voce(caso[1])
		verifica(suo != null, "%s a 15 km: l'allarme parte" % caso[0])
		if suo == null:
			continue
		var l: AudioStreamPlayer3D = suo.lettore as AudioStreamPlayer3D
		var verso: Vector3 = l.position - Mondo.in_scena(d.ascolto())
		verifica(l.max_distance == 0.0 and verso.length() <= suo.scheda.unit + 1.0 and verso.normalized().dot(Vector3.FORWARD) > 0.99,
				"%s: viene dalla sua direzione, abbastanza vicino da sentirsi (%.0f m)" % [caso[0], verso.length()])
		var meno: float = suo.db - l.volume_db
		verifica(meno > 3.0 and meno <= PoolVoci.LONTANO_MAX_DB + 0.1, "%s: da lontano è più piano, ma non di troppo (%.1f dB)" % [caso[0], meno])
	_evento(Evento.Tipo.ALLARME, 15000.0, loro.id, &"base")
	verifica(_voce(&"sirena") == null and _voce(&"sirena_mia") != null, "la sirena di una base nemica a 15 km non si sente")


## «esplosione e suono che danno gusto»: la radio abbassa il mondo di 16 dB, l'abbattimento molto meno
func prova_la_radio_non_abbassa_l_abbattimento() -> void:
	_monta()
	var zero: Aereo = _nemico(80, p.giocatore.pos + Vector3(300.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	_avanti(0.1)
	d.abbassamento = -16.0      # come mentre parla la radio
	var giu: Evento = Evento.new(Evento.Tipo.ABBATTUTO, zero.pos)
	giu.chi = zero.id
	giu.da = p.giocatore.id
	d.evento(giu)
	var suo: VoceAudio = _voce(&"abbattuto")
	verifica(suo != null and suo.db - 16.0 > suo.scheda.db - 6.0, "l'abbattimento sotto la radio perde pochi dB (%.1f)" % (suo.db - 16.0 - suo.scheda.db if suo != null else -99.0))


## chi cade scoppia (si vede la vampata): lo si sente dal suo posto, dopo il tempo che ci mette il suono
func prova_chi_cade_scoppia_e_si_sente() -> void:
	_monta()
	var zero: Aereo = _nemico(80, p.giocatore.pos + Vector3(300.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	_avanti(0.1)
	var giu: Evento = Evento.new(Evento.Tipo.ABBATTUTO, zero.pos)
	giu.chi = zero.id
	giu.da = p.giocatore.id
	d.evento(giu)
	verifica(_voce(&"abbattuto") != null and _in_viaggio().has("scoppio_caduto"), "la conferma subito, lo scoppio è in viaggio")
	_avanti(1.2)
	verifica(_voce(&"scoppio_caduto") != null, "e poi arriva")
	# chi è andato in pezzi ha già la sua esplosione: non due
	var pezzi: Aereo = _nemico(81, p.giocatore.pos + Vector3(300.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	pezzi.danni = Danni.new()
	(pezzi.danni as Danni).stato = Danni.Stato.ESPLOSO
	var botto: Evento = Evento.new(Evento.Tipo.ABBATTUTO, pezzi.pos)
	botto.chi = pezzi.id
	d.evento(botto)
	verifica(not _in_viaggio().has("scoppio_caduto"), "per chi è esploso non si raddoppia")


func _voce(chiave: StringName) -> VoceAudio:
	for v: VoceAudio in d.voci.voci:
		if v.scheda.chiave == chiave:
			return v
	return null


func prova_siluri_a_vuoto_non_esplodono() -> void:
	_monta()
	_evento(Evento.Tipo.SCOPPIO_BOMBA, 500.0, -1, &"mare", 0.0)
	verifica(d.coda.is_empty(), "il siluro che affonda senza prendere niente non fa rumore")
	_evento(Evento.Tipo.SILURO_A_SEGNO, 500.0, -1, &"", 0.0)
	uguale(_in_viaggio(), PackedStringArray(["lamiera"]), "quello difettoso batte sullo scafo e basta")
	d.azzera()
	_evento(Evento.Tipo.SCOPPIO_BOMBA, 500.0, -1, &"mare", 1.0)
	uguale(_in_viaggio(), PackedStringArray(["colonna", "tuffo"]), "una bomba in mare: colonna d'acqua")
	d.azzera()
	_evento(Evento.Tipo.SILURO_A_SEGNO, 500.0, -1, &"", 1.0)
	uguale(_in_viaggio(), PackedStringArray(["siluro", "colonna"]), "un siluro buono scoppia")


func prova_un_razzo_parte_col_suo_soffio() -> void:
	_monta()
	var suonati: Callable = func() -> PackedStringArray:
		return PackedStringArray(d.voci.voci.map(func(v: VoceAudio) -> String: return String(d.tab.schede.find_key(v.scheda))))
	_evento(Evento.Tipo.SGANCIO, 0.0, p.giocatore.id, &"razzo")
	_evento(Evento.Tipo.SGANCIO, 0.0, p.giocatore.id, &"razzo")
	uguale(suonati.call(), PackedStringArray(["razzo_mio"]), "una coppia di razzi è una partenza sola, subito")
	_evento(Evento.Tipo.SGANCIO, 400.0, 900, &"razzo")
	uguale(_in_viaggio(), PackedStringArray(["razzo"]), "quello di un altro arriva da dove è partito")
	d.azzera()
	_evento(Evento.Tipo.SGANCIO, 0.0, p.giocatore.id, &"bomba")
	uguale(suonati.call(), PackedStringArray(["sgancio_mio"]), "una bomba si sgancia come prima")
	verifica(d.tab.scheda(&"razzo_mio").db > d.tab.scheda(&"razzo").db, "il proprio è più forte")


func prova_tre_strati_di_motore() -> void:
	_monta()
	p.giocatore.tipo = &"f6f"
	p.giocatore.giri = 0.55
	p.giocatore.comandi.manetta = 0.4
	_avanti(2.0)
	var crociera: VoceAudio = d.motori.voce_propria("crociera")
	verifica(crociera != null and crociera.viva, "a mezza manetta c'è lo strato di crociera")
	for altro: String in ["basso", "alto"]:
		var v: VoceAudio = d.motori.voce_propria(altro)
		verifica(v == null or v.db < crociera.db - 6.0, "e comanda lui sullo strato %s" % altro)
	uguale(d.motori.strati(&"linea"), ["basso", "alto"], "il motore in linea ne ha due")
	var zero: Aereo = _nemico(50, p.giocatore.pos + Vector3(200.0, 0.0, 0.0), Vector3(180.0, 0.0, 0.0))
	_avanti(0.1)
	uguale(String(d.motori.voce_di(zero.id).scheda.chiave), "radiale_giapponese:crociera:3d", "gli altri aerei usano la crociera")
	var g4m: Aereo = _nemico(51, p.giocatore.pos + Vector3(-200.0, 0.0, 0.0), Vector3(150.0, 0.0, 0.0), &"g4m")
	uguale(d.motori.famiglia(g4m), &"bimotore", "il bombardiere bimotore ha il suo suono")


func prova_passaggio_radente() -> void:
	_monta()
	var qui: Vector3 = d.ascolto()
	p.giocatore.vel = Vector3.ZERO
	var radente: Aereo = _nemico(60, qui + Vector3(100.0, 5.0, 20.0), Vector3(-140.0, 0.0, 0.0))
	var largo: Aereo = _nemico(61, qui + Vector3(100.0, 0.0, 400.0), Vector3(-140.0, 0.0, 0.0))
	var lento: Aereo = _nemico(62, qui + Vector3(30.0, 0.0, 20.0), Vector3(-30.0, 0.0, 0.0))
	d.fotogramma(DT)
	var v: VoceAudio = d.motori.voce_del_passaggio(radente.id)
	verifica(v != null and v.viva and v.scheda.chiave == &"passaggio_giapponese", "lo Zero che sfreccia si fa sentire")
	verifica(d.motori.voce_del_passaggio(largo.id) == null, "a 400 m di lato no")
	verifica(d.motori.voce_del_passaggio(lento.id) == null, "e nemmeno chi va piano")
	radente.pos = qui + Vector3(-40.0, 5.0, 20.0)
	d.fotogramma(DT)
	uguale(d.motori.voce_del_passaggio(radente.id), v, "uno solo per passata")
	verifica(v.pos.x < qui.x, "la voce lo segue dall'altra parte")


func prova_macchine_e_prua_vicino_alle_navi() -> void:
	_monta()
	var n: Nave = Nave.new()
	n.id = 70
	n.classe = &"portaerei"
	n.nodi = 25.0
	n.pos = d.ascolto() + Vector3(0.0, -200.0, 150.0)
	p.navi.append(n)
	_avanti(0.1)
	var macchine: Array[VoceAudio] = d.voci.voci.filter(func(v: VoceAudio) -> bool: return v.scheda.chiave == &"sala_macchine")
	var prua: Array[VoceAudio] = d.voci.voci.filter(func(v: VoceAudio) -> bool: return v.scheda.chiave == &"onda_prua")
	verifica(macchine.size() == 1 and prua.size() == 1, "vicino alla nave: macchine e onda di prua")
	verifica(prua[0].pos.distance_to(macchine[0].pos) > 80.0, "la prua sta avanti, le macchine a mezza nave")
	n.pos += Vector3(3000.0, 0.0, 0.0)
	_avanti(0.1)
	verifica(not d.voci.voci.any(func(v: VoceAudio) -> bool: return v.scheda.bus == &"Ambiente" and v.posizionale), "lontano tacciono")


## una partita a ondate come la vive chi gioca: ogni passaggio ha la sua musica, e la seconda battaglia non è la prima
func prova_la_musica_segue_le_ondate() -> void:
	_monta()
	p.aerei[1].squadra = Mezzo.USA
	_avanti(0.1)
	uguale(d.musica.stato, &"calma", "nessuno in giro")
	var zero: Aereo = _nemico(80, p.giocatore.pos + Vector3(8000.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	_avanti(0.1)
	uguale(d.musica.stato, &"calma", "a 8 km ancora calma")
	zero.pos = p.giocatore.pos + Vector3(4000.0, 0.0, 0.0)
	_avanti(0.1)
	uguale(d.musica.stato, &"tensione", "a 4 km: arrivano i nemici")
	zero.pos = p.giocatore.pos + Vector3(500.0, 0.0, 0.0)
	_avanti(0.1)
	uguale(d.musica.stato, &"ingaggio", "addosso: combattimento")
	_abbatti(zero)
	_avanti(1.0)
	uguale(d.musica.stato, &"ingaggio", "un secondo dopo suona ancora la battaglia")
	_avanti(0.7)
	uguale(d.musica.stato, &"respiro", "l'ondata è finita: il finale del brano")
	_evento(Evento.Tipo.SPARO, 2.0, p.giocatore.id)
	_avanti(0.1)
	uguale(d.musica.stato, &"respiro", "uno sparo al vento non riapre la battaglia")
	_avanti(9.0)
	uguale(d.musica.stato, &"ripresa", "poi si riparte, con un'altra musica")
	# la seconda ondata, di due
	var due: Array[Aereo] = [_nemico(81, p.giocatore.pos + Vector3(3000.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0)),
			_nemico(82, p.giocatore.pos + Vector3(2500.0, 0.0, 100.0), Vector3(100.0, 0.0, 0.0))]
	_avanti(0.1)
	uguale(d.musica.stato, &"tensione", "ne arrivano altri")
	due[0].pos = p.giocatore.pos + Vector3(400.0, 0.0, 0.0)
	_avanti(0.1)
	uguale(d.musica.stato, &"ingaggio2", "la seconda battaglia ha la sua musica")
	_abbatti(due[0])
	_avanti(3.0)
	uguale(d.musica.stato, &"ingaggio2", "giù uno, ma l'altro è ancora in giro")
	# un'altra ondata è già in viaggio: non deve impedire a questa di finire (nelle missioni vere succedeva quasi sempre),
	# e finito il respiro si sente arrivare, senza passare dalla ripresa
	var terzo: Aereo = _nemico(83, p.giocatore.pos + Vector3(3800.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	d.silenzio(true)
	_abbatti(due[1])
	_avanti(4.0)
	uguale(d.musica.stato, &"ingaggio2", "nella kill cam la musica tace: il finale aspetta")
	d.silenzio(false)
	_avanti(1.7)
	uguale(d.musica.stato, &"respiro2", "e parte quando si può sentire")
	_avanti(9.0)
	uguale(d.musica.stato, &"tensione", "chi sta arrivando si sente")
	terzo.pos = p.giocatore.pos + Vector3(300.0, 0.0, 0.0)
	_avanti(0.1)
	uguale(d.musica.stato, &"ingaggio", "la terza battaglia torna al primo brano")
	_evento(Evento.Tipo.FINE, 0.0, -1, &"vittoria")
	uguale(d.musica.stato, &"vittoria", "fine del quadro")


func _abbatti(a: Aereo) -> void:
	a.vivo = false
	var e: Evento = Evento.new(Evento.Tipo.ABBATTUTO, a.pos)
	e.chi = a.id
	e.da = p.giocatore.id
	d.evento(e)


func prova_chi_se_ne_va_non_e_una_vittoria() -> void:
	_monta()
	p.aerei[1].squadra = Mezzo.USA
	var zero: Aereo = _nemico(80, p.giocatore.pos + Vector3(500.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	var fermo: Aereo = _nemico(81, p.giocatore.pos + Vector3(300.0, 0.0, 0.0), Vector3.ZERO)
	_avanti(0.1)
	uguale(d.musica.stato, &"ingaggio", "si combatte")
	zero.pos += Vector3(9000.0, 0.0, 0.0)
	_avanti(5.0)
	uguale(d.musica.stato, &"ingaggio", "scappato: la battaglia si spegne piano")
	_avanti(2.9)
	uguale(d.musica.stato, &"ingaggio", "ancora un attimo")
	_avanti(1.1)
	uguale(d.musica.stato, &"ripresa", "e si riparte senza festeggiare; quello parcheggiato non conta")
	verifica(fermo.vivo and d.regia_musica.ondate == 1, "l'ondata è comunque chiusa")
	d.azzera()
	uguale(d.regia_musica.ondate, 0, "alla partita dopo si ricomincia da capo")


## gli anelli devono durare un numero intero di battute, se no a ogni giro la musica inciampa e i cambi cadono fuori tempo
func prova_i_brani_sono_fatti_di_battute_intere() -> void:
	var stati: Dictionary = TabellaSuoni.unica().grezza["musica"]["stati"]
	uguale(stati.size(), MusicaAudio.STATI.size(), "un brano per ogni stato")
	for nome: StringName in MusicaAudio.STATI:
		var r: Dictionary = stati[String(nome)]
		var s: AudioStream = load(CARTELLA + String(r["file"]) + ".ogg")
		if r["anello"]:
			var battute: float = s.get_length() * float(r["bpm"]) / 60.0 / float(r.get("misura", 4))
			vicino(battute, roundf(battute), 0.01, "%s: battute intere" % nome)
		else:
			verifica(s.get_length() > 6.0, "%s: un finale che si fa sentire" % nome)
	var regia: Dictionary = TabellaSuoni.unica().grezza["musica"]["regia"]
	for finale: StringName in [&"musica_respiro", &"musica_respiro2"] as Array[StringName]:
		verifica((load(CARTELLA + finale + ".ogg") as AudioStream).get_length() >= float(regia["respiro_s"]), "%s non finisce prima della ripresa" % finale)


func prova_radio_di_honolulu_segue_le_fasi() -> void:
	_monta(&"op1-s1")
	var fase: Callable = func(nome: StringName, secondi: float) -> void:
		_evento(Evento.Tipo.FASE, 0.0, -1, nome)
		_avanti(secondi)
	verifica(not d.radio_am.lettore.playing, "prima della fase «musica» la radio è spenta")
	fase.call(&"musica", 0.1)
	verifica(d.radio_am.lettore.playing and d.radio_am.lettore.bus == &"Musica", "la stazione suona, sul cursore della musica")
	verifica(d.musica.coperta and d.musica.lettore.volume_db < -60.0, "e l'orchestra tace fin dall'inizio")
	var piena: float = d.radio_am.lettore.volume_db
	fase.call(&"attacco", 2.0)
	verifica(d.radio_am.lettore.playing and d.radio_am.lettore.volume_db < -60.0, "all'attacco sparisce sotto gli spari")
	verifica(not d.musica.coperta, "e l'orchestra può entrare")
	fase.call(&"rasente", 2.0)
	vicino(d.radio_am.lettore.volume_db, piena, 0.1, "con «rasente» torna")
	fase.call(&"avviso", 2.0)
	vicino(d.radio_am.lettore.volume_db, piena - 6.0, 0.1, "sotto l'avviso scende")
	fase.call(&"silenzio", 0.0)
	verifica(not d.radio_am.lettore.playing, "«silenzio»: si ferma di colpo, senza sfumare")
	_avanti(1.0)
	fase.call(&"campo", 0.5)
	verifica(not d.radio_am.lettore.playing and d.musica.coperta, "e non torna; resta il silenzio")
	_evento(Evento.Tipo.FINE, 0.0, -1, &"vittoria")
	_avanti(0.5)
	verifica(d.musica.stato == &"vittoria", "il finale ha la sua musica")
	d.azzera()
	verifica(not d.radio_am.spenta, "alla partita dopo ricomincia da capo")


func prova_la_radio_solo_nella_sua_missione() -> void:
	_monta(&"op3-m3")
	_evento(Evento.Tipo.FASE, 0.0, -1, &"musica")
	_avanti(0.1)
	verifica(not d.radio_am.lettore.playing and not d.musica.coperta, "altrove la fase «musica» non accende niente")


func prova_musica_dei_menu() -> void:
	var m: MusicaMenu = MusicaMenu.new()
	radice.add_child(m)
	await fotogrammi(2)
	verifica(m.lettore.playing and m.lettore.bus == &"Musica", "il brano dei menu suona sul bus Musica")
	verifica((m.lettore.stream as AudioStreamOggVorbis).loop, "ad anello")


## unendo due rami la stessa riga può entrare due volte: il JSON tiene l'ultima in silenzio (23/12, ALLARME senza «subito»)
func prova_nessuna_riga_doppia_nella_tabella() -> void:
	var tabella: String = FileAccess.get_file_as_string(TabellaSuoni.VIA)
	var letta: Dictionary = JSON.parse_string(tabella)
	var doppie: PackedStringArray = PackedStringArray()
	for gruppo: String in ["suoni", "eventi"]:
		var da: int = tabella.find("\n \"%s\": {" % gruppo)
		var blocco: String = tabella.substr(da, tabella.find("\n },", da) - da)   # dalla sua apertura alla sua chiusura
		verifica(da > 0 and blocco.length() > 500, "ho trovato la parte «%s» della tabella" % gruppo)
		for nome: String in (letta[gruppo] as Dictionary):
			var quante: int = RegEx.create_from_string("(?m)^  \"%s\"\\s*:" % nome).search_all(blocco).size()
			if quante != 1:
				doppie.append("%s %d volte" % [nome, quante])
	uguale(doppie, PackedStringArray(), "ogni suono e ogni evento ha una riga sola")


## «pam pam pam» (Davide, 23/12): colpi staccati al ritmo delle botte che si vedono (8, 10 e 6 al secondo, gli stessi
## numeri degli effetti), col rumore del ferro e senza note. Il primo suono si impastava (fra un colpo e l'altro scendeva
## di appena 7 dB); il «pom» che l'ha seguito «sembra un tamburo»: sopra 900 Hz aveva solo il 5-14% di ciò che si sente
func prova_gli_spari_sono_colpi_di_ferro() -> void:
	for arma: Array in [["mg50", 8], ["mg77", 10], ["cannone20", 6]]:
		for coda_nome: String in ["_mia", ""]:
			var nome: String = String(arma[0]) + coda_nome
			var onda: AudioStream = load(CARTELLA + nome + ".ogg")
			var suona: AudioStreamPlayback = onda.instantiate_playback()
			suona.start()
			var quanti: int = roundi(onda.get_length() * float(arma[1]))
			verifica(quanti >= 8 and absf(onda.get_length() - float(quanti) / float(arma[1])) < 0.02, "%s: l'anello dura un numero intero di colpi a %d al secondo" % [nome, arma[1]])
			var d_: PackedVector2Array = suona.mix_audio(1.0, int(onda.get_length() * AudioServer.get_mix_rate()))
			var passo: float = float(d_.size()) / float(quanti)
			var peggio: float = -200.0
			var deboli: int = 0
			for k: int in quanti:
				var botta: float = _livello_tratto(d_, int(k * passo), int(k * passo + passo * 0.25))
				var vuoto: float = _livello_tratto(d_, int(k * passo + passo * 0.6), int(k * passo + passo * 0.9))
				peggio = maxf(peggio, linear_to_db(vuoto / maxf(botta, 0.000001)))
				if botta < 0.08:
					deboli += 1
			uguale(deboli, 0, "%s: ogni colpo comincia dove deve" % nome)
			verifica(peggio < -15.0, "%s: fra un colpo e l'altro c'è il vuoto (%.0f dB, ne servono almeno 15)" % [nome, -peggio])
			var x: PackedFloat32Array = _campioni(nome, onda.get_length())
			var nota: float = _nota(x)
			verifica(nota < NOTA_MASSIMA, "%s: rumore di ferro, non un campanello (%.1f dB, al massimo %.1f)" % [nome, nota, NOTA_MASSIMA])
			if coda_nome == "_mia":
				var ferro: float = _quota_sopra(x, 900.0)
				verifica(ferro > 0.25, "%s: non è un tamburo, sopra 900 Hz c'è il %.0f%% (almeno il 25)" % [nome, ferro * 100.0])


## quanta parte dell'energia del primo colpo sta sopra `hz`
func _quota_sopra(x: PackedFloat32Array, hz: float) -> float:
	var re: PackedFloat64Array = PackedFloat64Array()
	var im: PackedFloat64Array = PackedFloat64Array()
	re.resize(FINESTRA)
	im.resize(FINESTRA)
	for i: int in FINESTRA:
		re[i] = x[i] if i < x.size() else 0.0
	_trasforma(re, im)
	var sopra: float = 0.0
	var tutto: float = 0.0
	for i: int in range(1, FINESTRA / 2):
		var e: float = re[i] * re[i] + im[i] * im[i]
		tutto += e
		if i * AudioServer.get_mix_rate() / FINESTRA >= hz:
			sopra += e
	return sopra / maxf(tutto, 0.000001)


func _livello_tratto(onda: PackedVector2Array, da: int, a: int) -> float:
	var somma: float = 0.0
	for i: int in range(da, mini(a, onda.size())):
		somma += onda[i].x * onda[i].x
	return sqrt(somma / maxf(1.0, float(a - da)))


func prova_cartella_sotto_il_tetto_e_senza_file_morti() -> void:
	var tabella: String = FileAccess.get_file_as_string(TabellaSuoni.VIA)
	var peso: int = 0
	var orfani: PackedStringArray = PackedStringArray()
	var quanti: int = 0
	for f: String in ResourceLoader.list_directory(CARTELLA):
		if f.get_extension() != "ogg":
			continue
		quanti += 1
		peso += FileAccess.get_file_as_bytes(CARTELLA + f).size()
		var nome: String = f.get_basename()
		# un file è usato se la tabella lo nomina; i motori li nomina la famiglia (file + strato)
		if not tabella.contains("\"%s\"" % nome) and not (nome.begins_with("motore_") and _del_motore(nome)):
			orfani.append(nome)
	verifica(quanti > 80, "ho guardato davvero la cartella: %d suoni" % quanti)
	verifica(peso > 1_000_000 and peso < PESO_MASSIMO, "audio/suoni pesa %.2f MB (tetto 6)" % (peso / 1e6))
	uguale(orfani, PackedStringArray(), "nessun suono che non usa nessuno")
	verifica(not _del_motore("motore_che_non_ce"), "controprova: un file inventato risulta orfano")
	nota("%d suoni, %.2f MB" % [quanti, peso / 1e6])


func _del_motore(nome: String) -> bool:
	for f: Dictionary in (TabellaSuoni.unica().grezza["motori"]["famiglie"] as Dictionary).values():
		for strato: String in f.get("strati", MotoriAudio.STRATI):
			if nome == "%s_%s" % [f["file"], strato] or nome == "%s_%s_dentro" % [f["file"], strato]:
				return true
	return false


## il suono così come uscirebbe, in mono: quello del file, senza volume né tono
func _campioni(file: String, secondi: float = 0.4) -> PackedFloat32Array:
	var lettura: AudioStreamPlayback = (load(CARTELLA + file + ".ogg") as AudioStream).instantiate_playback()
	lettura.start(0.0)
	var fuori: PackedFloat32Array = PackedFloat32Array()
	for v: Vector2 in lettura.mix_audio(1.0, int(AudioServer.get_mix_rate() * secondi)):
		fuori.append((v.x + v.y) * 0.5)
	return fuori


## quanto una riga dello spettro sta sopra la media della sua mezza ottava (dB), 15 ms dopo la botta. Un campanello
## è fatto di poche righe che spiccano, una lamiera sfondata di rumore. Contano solo le righe che si sentono davvero
func _nota(x: PackedFloat32Array) -> float:
	var hz: float = AudioServer.get_mix_rate()
	var botta: int = 0
	for i: int in x.size():
		if absf(x[i]) > absf(x[botta]):
			botta = i
	var re: PackedFloat64Array = PackedFloat64Array()
	var im: PackedFloat64Array = PackedFloat64Array()
	re.resize(FINESTRA * 2)
	im.resize(FINESTRA * 2)
	for i: int in FINESTRA:
		var j: int = botta + int(0.015 * hz) + i
		re[i] = x[j] * (0.5 - 0.5 * cos(TAU * i / FINESTRA)) if j < x.size() else 0.0
	_trasforma(re, im)
	var potenza: PackedFloat64Array = PackedFloat64Array()
	var massimo: float = 0.0
	for i: int in FINESTRA:
		potenza.append(re[i] * re[i] + im[i] * im[i])
		massimo = maxf(massimo, potenza[i])
	var nota: float = 0.0
	var centro: float = 300.0
	while centro < 8000.0:
		var da: int = int(centro / sqrt(2.0) / hz * FINESTRA * 2.0)
		var a: int = int(centro * sqrt(2.0) / hz * FINESTRA * 2.0)
		var picco: float = 0.0
		var somma: float = 0.0
		for i: int in range(da, a):
			picco = maxf(picco, potenza[i])
			somma += potenza[i]
		if picco > massimo * 0.1:
			nota = maxf(nota, picco * (a - da) / somma)
		centro *= 1.06
	return 10.0 * log(maxf(nota, 1.0)) / log(10.0)


## trasformata di Fourier sul posto; la lunghezza è una potenza di due
func _trasforma(re: PackedFloat64Array, im: PackedFloat64Array) -> void:
	var n: int = re.size()
	var j: int = 0
	for i: int in range(1, n):
		var b: int = n >> 1
		while j & b:
			j ^= b
			b >>= 1
		j ^= b
		if i < j:
			var t: float = re[i]
			re[i] = re[j]
			re[j] = t
	var passo: int = 2
	while passo <= n:
		var meta: int = passo >> 1
		for k: int in meta:
			var c: float = cos(TAU * k / passo)
			var s: float = -sin(TAU * k / passo)
			for i: int in range(k, n, passo):
				var r: float = re[i + meta] * c - im[i + meta] * s
				var m: float = re[i + meta] * s + im[i + meta] * c
				re[i + meta] = re[i] - r
				im[i + meta] = im[i] - m
				re[i] += r
				im[i] += m
		passo <<= 1


## Davide, 22/12: il colpo a segno faceva «tin tin» come i Lego. Erano tre note finte, sempre a tempo
func prova_i_colpi_non_suonano_come_campanelli() -> void:
	_monta()
	for chiave: StringName in [&"a_segno", &"abbattuto", &"lamiera", &"lamiera_mia"] as Array[StringName]:
		for file: String in d.tab.grezza["suoni"][chiave]["file"]:
			var nota: float = _nota(_campioni(file))
			verifica(nota > 0.0 and nota < NOTA_MASSIMA, "%s: nota a %.1f dB, al massimo %.1f" % [file, nota, NOTA_MASSIMA])
	# controprova: le tre note del suono di prima
	var finto: PackedFloat32Array = PackedFloat32Array()
	for i: int in 8000:
		var t: float = i / AudioServer.get_mix_rate()
		finto.append(exp(-t * 38.0) * sin(TAU * 1180.0 * t) + 0.6 * exp(-t * 50.0) * sin(TAU * 2730.0 * t))
	verifica(_nota(finto) > NOTA_MASSIMA + 2.0, "il campanello di prima si riconosce (%.1f dB)" % _nota(finto))


## un suono vicinissimo non esce a tutto volume: conta il suo db, se no uno scoppio copre motore, spari e voci
func prova_da_vicino_resta_il_suo_volume() -> void:
	_monta()
	for chiave: StringName in [&"esplosione", &"tuffo", &"flak", &"lamiera"] as Array[StringName]:
		var s: SchedaSuono = d.tab.scheda(chiave)
		var v: VoceAudio = d.voci.avvia(s, s.db, 1.0, true, d.voci.ascolto + Vector3(5.0, 0.0, 0.0))
		var l: AudioStreamPlayer3D = v.lettore as AudioStreamPlayer3D
		verifica(l.max_db <= s.db + s.db_var * 0.5 + PoolVoci.DA_VICINO_DB + 0.01, "%s a 5 metri: al massimo %.1f dB" % [chiave, l.max_db])


## quanto è forte un suono: i suoi 4 decimi di secondo più pieni (dB), a scatti di uno
func _forza(x: PackedFloat32Array) -> float:
	var decimo: int = int(AudioServer.get_mix_rate() * 0.1)
	var energie: PackedFloat32Array = PackedFloat32Array()
	for i: int in ceili(x.size() / float(decimo)):
		var e: float = 0.0
		for k: int in range(i * decimo, mini(x.size(), (i + 1) * decimo)):
			e += x[k] * x[k]
		energie.append(e / decimo)
	var massima: float = 0.0
	for i: int in energie.size():
		var somma: float = 0.0
		for k: int in range(i, mini(energie.size(), i + 4)):
			somma += energie[k]
		massima = maxf(massima, somma / 4.0)
	return linear_to_db(sqrt(massima))


## dello stesso suono una variante può essere diversa, non molto più forte: un'esplosione su tre era 6 dB sopra le altre.
## Chi ha `db_var` cambia volume apposta
func prova_le_varianti_di_un_suono_sono_alla_pari() -> void:
	_monta()
	var provati: int = 0
	for chiave: String in d.tab.grezza["suoni"]:
		var riga: Dictionary = d.tab.grezza["suoni"][chiave]
		if (riga["file"] as Array).size() < 2 or riga.has("db_var") or riga.get("bus", "") == "Voci":
			continue
		var piano: float = INF
		var forte: float = -INF
		for file: String in riga["file"]:
			var db: float = _forza(_campioni(file, 5.0))
			piano = minf(piano, db)
			forte = maxf(forte, db)
		provati += 1
		verifica(forte - piano < 3.5, "%s: fra la variante più forte e la più piano %.1f dB, al massimo 3,5" % [chiave, forte - piano])
	verifica(provati > 5, "suoni con più varianti: %d" % provati)


## Davide, 24/12: il colpo a segno e l'abbattimento si sentono sopra motore e raffica, anche dall'altoparlante di un
## telefono: nei primi 50 ms, sopra i 450 Hz, ogni file col suo db deve arrivare almeno a questo (misurato contro la
## raffica: con i file e i livelli di prima non ci arrivavano)
func prova_le_conferme_dei_colpi_sono_forti_nelle_medie() -> void:
	_monta()
	for caso: Array in [[&"a_segno", -19.0], [&"abbattuto", -16.5]]:
		var riga: Dictionary = d.tab.grezza["suoni"][caso[0]]
		for file: String in riga["file"]:
			var x: PackedFloat32Array = _campioni(file, 0.05)
			# due passa-alto del primo ordine a 450 Hz
			var a: float = 1.0 / (1.0 + TAU * 450.0 / AudioServer.get_mix_rate())
			for giro: int in 2:
				var prima: float = 0.0
				var y: float = 0.0
				for i: int in x.size():
					y = a * (y + x[i] - prima)
					prima = x[i]
					x[i] = y
			var energia: float = 0.0
			for v: float in x:
				energia += v * v
			var forza: float = linear_to_db(sqrt(energia / x.size())) + float(riga["db"])
			verifica(forza >= float(caso[1]), "%s: %.1f dB, almeno %.1f" % [file, forza, caso[1]])


func prova_i_colpi_a_segno_non_battono_a_tempo() -> void:
	_monta()
	var scheda: SchedaSuono = d.tab.scheda(&"a_segno")
	verifica(scheda.flussi.size() >= 5, "almeno cinque colpi diversi")
	var quando: Array[float] = []
	var prima: AudioStream = null
	var uguali: int = 0
	for i: int in 600:
		var v: VoceAudio = d.voci.avvia(scheda, 0.0, 1.0)
		if v != null:
			var flusso: AudioStream = v.lettore.get(&"stream")
			uguali += int(flusso == prima)
			prima = flusso
			quando.append(i * DT)
			v.lettore.call(&"stop")     # qui il tempo è finto: il file non finirebbe mai da solo
		d.fotogramma(DT)
	uguale(uguali, 0, "mai due volte di fila lo stesso file")
	var pause: Dictionary[int, bool] = {}
	for i: int in range(1, quando.size()):
		pause[roundi((quando[i] - quando[i - 1]) / DT)] = true
	verifica(quando.size() > 40, "sotto una raffica continua si sentono (%d in 10 s)" % quando.size())
	verifica(pause.size() >= 4, "le pause fra un colpo e l'altro cambiano (%d misure)" % pause.size())
