extends Prova
## I suoni registrati e ciò che li fa partire: cannoni delle batterie, siluri a vuoto, strati dei motori, passaggio
## radente, navi, musica di tensione, radio di Honolulu (con eventi finti), musica dei menu, peso della cartella.

const DT: float = 1.0 / 60.0
const CARTELLA: String = "res://audio/suoni/"
const PESO_MASSIMO: int = 6_000_000     ## byte, musica compresa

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


func prova_musica_di_tensione() -> void:
	_monta()
	p.aerei[1].squadra = Mezzo.USA
	_avanti(0.1)
	uguale(d.musica.stato, &"calma", "nessuno in giro")
	var zero: Aereo = _nemico(80, p.giocatore.pos + Vector3(5000.0, 0.0, 0.0), Vector3(100.0, 0.0, 0.0))
	_avanti(0.1)
	uguale(d.musica.stato, &"calma", "a 5 km ancora calma")
	zero.pos = p.giocatore.pos + Vector3(1800.0, 0.0, 0.0)
	_avanti(0.1)
	uguale(d.musica.stato, &"tensione", "a 1800 m sale la tensione")
	zero.pos = p.giocatore.pos + Vector3(500.0, 0.0, 0.0)
	_avanti(0.1)
	uguale(d.musica.stato, &"ingaggio", "addosso: combattimento")
	zero.vivo = false
	_avanti(DirettoreAudio.COMBATTIMENTO + 0.2)
	uguale(d.musica.stato, &"calma", "finito tutto, torna la calma")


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
