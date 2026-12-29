extends Prova
## La radio della battaglia sul direttore vero: una voce per volta, priorità, scadenza, pausa, riavvio, strumento
## spento, battute che mancano, timbri, filmato, frasi di sistema, mondo che si abbassa.

const DT: float = 1.0 / 60.0

## op3-m1 giocata «medio» (prova a secco): secondo della missione, battuta
const COPIONE: Array[Array] = [
	[0.5, "radar"], [12.5, "avvistati"], [17.1, "ordine"], [27.0, "bombardieri"], [38.0, "mira"], [43.1, "giu"],
	[54.4, "primo"], [55.1, "zero"], [63.1, "non_girare"], [79.2, "aiuto"], [101.4, "salvo"], [133.1, "incalza"],
	[150.7, "meta"], [150.7, "quarto"], [164.6, "fuoco"], [189.4, "seconda"], [195.8, "ultimi"], [216.8, "lascia"],
	[219.9, "in_vista"], [244.2, "perso_1"], [246.8, "picchiata"], [262.8, "si_buttano"], [288.2, "cessato"],
	[288.2, "bravo"],
]

var d: DirettoreAudio
var p: PartitaFinta
var coda: CodaRadio


func _monta() -> void:
	p = PartitaFinta.new()
	Sessione.inizia(p, {"id": "op3-m1"}, 7, ComandiFinti.new())
	Mondo.metti_origine(p.giocatore.pos)
	var camera: Camera3D = Camera3D.new()
	radice.add_child(camera)
	camera.make_current()
	camera.global_position = Mondo.in_scena(p.giocatore.pos) + Vector3(-12.0, 3.0, 0.0)
	d = (load("res://audio/audio.tscn") as PackedScene).instantiate() as DirettoreAudio
	radice.add_child(d)
	d.imposta_camera(camera)
	coda = d.coda_radio
	d.fotogramma(DT)


func _avanti(secondi: float) -> void:
	for i: int in int(ceil(secondi / DT - 0.001)):
		d.fotogramma(DT)
		if i % 60 == 59:
			await fotogrammi(1)


func _evento(tipo: Evento.Tipo, nome: StringName = &"", forza: float = 1.0, chi: int = -1, da: int = -1) -> void:
	var e: Evento = Evento.new(tipo, d.ascolto())
	e.nome = nome
	e.forza = forza
	e.chi = chi
	e.da = da
	d.evento(e)


func _dire(battuta: String, missione: String = "op3-m1") -> void:
	_evento(Evento.Tipo.RADIO, StringName("%s.radio.%s" % [missione, battuta]))


func _parla() -> String:
	return String(coda.in_corso.chiave).get_slice("_radio_", 1) if coda.in_corso != null else ""


func _squelch() -> int:
	return d.voci.voci.filter(func(v: VoceAudio) -> bool: return v.scheda.chiave == &"squelch_apri").size()


## gli inneschi di op3-m1 nei loro tempi: nessuna voce sopra l'altra, niente perso per strada, lo Zero taglia
func prova_la_missione_op3m1_una_voce_per_volta() -> void:
	_monta()
	var della_missione: Array[String] = []
	for innesco: Dictionary in Campagna.missione(&"op3-m1")["inneschi"]:
		for azione: Dictionary in innesco["allora"]:
			if azione.get("tipo") == "radio":
				della_missione.append_array(Array(Campagna.battute(azione)).map(func(k: StringName) -> String: return String(k).get_slice(".", 2)))
	for r: Array in COPIONE:
		verifica(r[1] in della_missione, "«%s» è davvero un innesco della missione" % r[1])
	var turni: Array[Dictionary] = []   ## {nome, da, a, intera, chiesta}
	var prima: CodaRadio.Chiamata = null
	var n: int = 0
	var t: float = 0.0
	var sovrapposte: int = 0
	var voci: Dictionary[AudioStream, bool] = {}
	const PASSO: float = 1.0 / 30.0
	while t < 300.0:
		while n < COPIONE.size() and COPIONE[n][0] <= t:
			_dire(COPIONE[n][1])
			n += 1
		d.fotogramma(PASSO)
		t += PASSO
		# un fotogramma vero ogni tanto: il mixer lavora in tempo vero e va lasciato smaltire le voci fermate
		if int(t / PASSO) % 30 == 0:
			await fotogrammi(1)
		if coda.in_corso != prima:
			if prima != null:
				turni.back()["a"] = t
				turni.back()["intera"] = prima.tempo >= prima.durata
			prima = coda.in_corso
			if prima != null:
				turni.append({"nome": _parla(), "da": t, "a": 0.0, "intera": false, "chiesta": prima.arrivata})
		if prima != null:
			voci[prima.voce] = true
			if d.parlato.lettore.stream != prima.voce:
				sovrapposte += 1
		# nessun altro lettore (rumori, squelch, motore sotto) sta suonando una battuta
		for l: AudioStreamPlayer in d.find_children("*", "AudioStreamPlayer", true, false):
			if l != d.parlato.lettore and l.playing and voci.has(l.stream):
				sovrapposte += 1
	uguale(sovrapposte, 0, "suona sempre e solo la battuta di turno")
	uguale(turni.size(), COPIONE.size(), "le ha dette tutte: %s" % [turni.map(func(x: Dictionary) -> String: return x["nome"])])
	var attesa_max: float = 0.0
	for i: int in turni.size():
		attesa_max = maxf(attesa_max, turni[i]["da"] - turni[i]["chiesta"])
		if i > 0:
			verifica(turni[i]["da"] >= turni[i - 1]["a"] + 0.1, "«%s» comincia a canale libero" % turni[i]["nome"])
	verifica(attesa_max <= 8.0, "nessuna ha aspettato più di 8 secondi (%.1f)" % attesa_max)
	var per_nome: Dictionary = {}
	for x: Dictionary in turni:
		per_nome[x["nome"]] = x
	verifica(not per_nome["primo"]["intera"], "«Zero!» taglia il complimento")
	verifica(per_nome["zero"]["da"] - 55.1 < 0.35, "e parte subito (%.2f s dopo)" % (per_nome["zero"]["da"] - 55.1))
	verifica(turni.all(func(x: Dictionary) -> bool: return x["intera"] or x["nome"] == "primo"), "le altre arrivano in fondo")
	verifica(per_nome["meta"]["da"] < per_nome["quarto"]["da"], "a pari merito, in ordine d'arrivo")
	nota("%d battute in 300 s, attesa massima %.1f s" % [turni.size(), attesa_max])


func prova_chi_aspetta_piu_di_otto_secondi_si_scarta() -> void:
	_monta()
	for b: String in ["fuoco", "seconda", "ordine"]:
		_dire(b)
	var sentite: Array[String] = []
	for i: int in int(20.0 / DT):
		d.fotogramma(DT)
		if i % 60 == 0:
			await fotogrammi(1)
		if _parla() != "" and not _parla() in sentite:
			sentite.append(_parla())
	uguale(sentite, ["fuoco", "seconda"] as Array[String], "la terza, dopo 10 s, non serve più")
	# il guasto apposta: senza la scadenza la terza si sentirebbe
	d.azzera()
	d.fotogramma(DT)
	var cfg: Dictionary = d.tab.grezza["radio"]
	var vera: float = cfg["attesa_massima_s"]
	cfg["attesa_massima_s"] = 100.0
	sentite.clear()
	for b: String in ["fuoco", "seconda", "ordine"]:
		_dire(b)
	for i: int in int(20.0 / DT):
		d.fotogramma(DT)
		if i % 60 == 0:
			await fotogrammi(1)
		if _parla() != "" and not _parla() in sentite:
			sentite.append(_parla())
	cfg["attesa_massima_s"] = vera
	uguale(sentite.size(), 3, "senza scadenza la prova se ne accorge")


func prova_priorita_urgenze_e_ripetizioni() -> void:
	_monta()
	_dire("fuoco")
	await _avanti(1.0)
	uguale(_parla(), "fuoco", "parla")
	verifica(not coda.chiama(&"op3-m1.radio.fuoco"), "la stessa frase non entra due volte")
	coda.chiama(&"radio_in_coda")
	var pieno: float = d.parlato.lettore.volume_db
	await _avanti(0.06)
	uguale(_parla(), "fuoco", "lo stacco non è uno schiocco: un attimo di sfumatura")
	verifica(d.parlato.lettore.volume_db < pieno - 4.0, "che scende di %.1f dB" % (pieno - d.parlato.lettore.volume_db))
	await _avanti(0.3)
	uguale(String(coda.in_corso.chiave), "radio_in_coda", "l'urgenza passa subito")
	coda.chiama(&"radio_quota")
	await _avanti(0.5)
	uguale(String(coda.in_corso.chiave), "radio_in_coda", "un'urgenza non taglia un'altra urgenza")
	await _avanti(1.5)
	uguale(String(coda.in_corso.chiave), "radio_quota", "viene subito dopo")
	await _avanti(3.0)
	verifica(coda.in_corso == null and coda.attesa.is_empty(), "la frase tagliata non ritorna")
	# la 1 passa davanti alla 2, anche se arriva dopo
	d.azzera()
	d.fotogramma(DT)
	_dire("ordine")
	await _avanti(0.2)
	coda.chiama(&"radio_abbattuto")
	coda.chiama(&"radio_fumo")
	await _avanti(5.0)
	uguale(String(coda.in_corso.chiave), "radio_fumo", "priorità 1 prima della 2")
	# l'urgenza detta dalla missione: la «picchiata» taglia anche se la voce registrata dice 1 o 0
	verifica(coda._urgenti.has(&"op3-m1_radio_picchiata"), "gli inneschi urgenti della missione contano")
	# dopo un po' la stessa frase si può ridire, subito no
	d.azzera()
	d.fotogramma(DT)
	_dire("giu")
	await _avanti(3.0)
	verifica(not coda.chiama(&"op3-m1.radio.giu"), "appena detta, no")
	await _avanti(10.0)
	verifica(coda.chiama(&"op3-m1.radio.giu"), "dieci secondi dopo, sì")


func prova_pausa_riavvio_e_fine() -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	p = PartitaFinta.new()
	Sessione.inizia(p, {"id": "op3-m1"}, 7, ComandiFinti.new())
	await fotogrammi(5)
	d = s.pezzi[&"audio"] as DirettoreAudio
	coda = d.coda_radio
	var albero: SceneTree = radice.get_tree()
	_dire("fuoco")
	_dire("seconda")
	await albero.create_timer(0.5).timeout
	uguale(_parla(), "fuoco", "in volo parla")
	albero.paused = true
	var ora: float = coda.ora
	await albero.create_timer(0.6, true).timeout
	verifica(coda.ora == ora and coda.in_corso.tempo < 1.0, "in pausa la coda è ferma")
	verifica(d.parlato.lettore.stream_paused or not d.parlato.lettore.playing, "e la voce tace")
	albero.paused = false
	await albero.create_timer(0.3).timeout
	verifica(coda.ora > ora and _parla() == "fuoco" and d.parlato.lettore.playing, "poi riprende da dov'era")
	# riavvio della missione: niente resta appeso
	p = PartitaFinta.new()
	Sessione.inizia(p, {"id": "op3-m1"}, 8, ComandiFinti.new())
	verifica(coda.in_corso == null and coda.attesa.is_empty() and not d.parlato.lettore.playing, "partita nuova: radio muta")
	await fotogrammi(3)
	_dire("fuoco")
	await fotogrammi(3)
	uguale(_parla(), "fuoco", "e la stessa frase si risente")
	_dire("seconda")
	_evento(Evento.Tipo.FINE, &"vittoria")
	verifica(coda.attesa.is_empty() and coda.in_corso != null, "a missione finita la coda si svuota, chi parla finisce")
	verifica(not coda.chiama(&"op3-m1.radio.bravo"), "e non si aggiunge altro")
	Sessione.chiudi()
	await fotogrammi(2)
	verifica(coda.in_corso == null and not d.parlato.lettore.playing, "uscendo tace")


func prova_con_lo_strumento_radio_spento_resta_l_interfono() -> void:
	_monta()
	_dire("fuoco")
	_dire("seconda")
	await _avanti(0.5)
	_evento(Evento.Tipo.STRUMENTO, &"radio", 0.0)
	await _avanti(0.3)
	verifica(coda.in_corso == null and coda.attesa.is_empty(), "la voce via radio si perde, anche quella in attesa")
	_dire("ordine")
	await _avanti(0.5)
	verifica(coda.in_corso == null and coda.attesa.is_empty() and not d.parlato.aperto, "le nuove non arrivano")
	_dire("caccia", "op3-m2")
	await _avanti(0.5)
	verifica(coda.in_corso != null and coda.in_corso.chi == &"mitragliere" and d.parlato.lettore.playing, "il mitragliere si sente")
	_evento(Evento.Tipo.STRUMENTO, &"bussola", 0.0)
	_evento(Evento.Tipo.STRUMENTO, &"radio", 1.0)
	await _avanti(5.0)
	_dire("ordine")
	await _avanti(0.5)
	uguale(_parla(), "ordine", "riaccesa, si risente")


func prova_una_battuta_che_manca_non_rompe_nulla() -> void:
	_monta()
	Battuta.finta_muta = "op1-s2"
	_dire("vedetta", "op1-s2")
	# lo squelch dura un attimo di tempo vero (vedi sotto): si guarda a ogni fotogramma
	var aperto: int = 0
	for i: int in int(0.3 / DT):
		d.fotogramma(DT)
		aperto = maxi(aperto, _squelch())
	verifica(coda.in_corso != null and coda.in_corso.voce == null, "tiene il canale")
	verifica(not d.parlato.lettore.playing and d.parlato.trasmette, "si sente solo il canale che si apre")
	verifica(aperto == 1, "lo squelch")
	uguale(coda.sottotitolo().get("testo", ""), Campagna.testo(&"op1-s2.radio.vedetta", StringName(Traduzioni.lingua)), "resta il testo")
	await _avanti(12.0)
	verifica(coda.in_corso == null, "e poi libera il canale")
	Battuta.finta_muta = ""
	_dire("questa_non_esiste")
	_evento(Evento.Tipo.RADIO, &"frase senza chiave.")
	await _avanti(8.0)
	verifica(coda.in_corso == null and coda.attesa.is_empty(), "anche una chiave sconosciuta passa senza danni")


## chi parla ha un nome in ogni missione, e quello giusto: dalla Lexington non risponde Midway
func prova_ogni_missione_ha_i_suoi_nomi() -> void:
	_monta()
	var battute: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://personaggi/voci/battute.json"))["battute"]
	var senza: Dictionary[String, bool] = {}
	for chiave: String in battute:
		var b: Dictionary = battute[chiave]
		if not chiave.contains("_radio_") or b["chi"] == "io":
			continue
		# le voci possono arrivare un giro prima della loro missione
		if not FileAccess.file_exists("res://dati/campagna/testi/%s.json" % (b["testo"] as String).get_slice(".", 0)):
			continue
		var c: CodaRadio.Chiamata = CodaRadio.Chiamata.new()
		c.testo = StringName(b["testo"])
		c.chi = StringName(b["chi"])
		c.durata = 1.0
		coda.missione = StringName((b["testo"] as String).get_slice(".", 0))
		coda.in_corso = c
		if coda.sottotitolo().get("nome", "") == "":
			senza["%s in %s" % [c.chi, coda.missione]] = true
	verifica(senza.is_empty(), "senza nome: %s" % [senza.keys()])
	coda.in_corso.chi = &"controllo"
	coda.missione = &"op1-m4"
	uguale(coda.sottotitolo()["nome"], "LEXINGTON", "op1-m4")
	coda.missione = &"op3-m1"
	uguale(coda.sottotitolo()["nome"], "MIDWAY", "op3-m1")
	coda.in_corso.chi = &"mitragliere"
	uguale(coda.timbro_di(coda.in_corso), &"interfono", "il mitragliere parla a bordo")
	coda.missione = &"op1-s1"
	coda.in_corso.testo = &"op1-s1.radio.trasmette"
	uguale(coda.timbro_di(coda.in_corso), &"aereo", "ma quando trasmette lo sentono tutti")
	coda.in_corso = null


func prova_ogni_voce_ha_il_suo_timbro() -> void:
	_monta()
	var alti: Dictionary[StringName, float] = {}
	var casi: Array[Array] = [[&"op3-m1.radio.radar", &"terra"], [&"op3-m1.radio.avvistati", &"aereo"], [&"op3-m2.radio.caccia", &"interfono"]]
	for c: Array in casi:
		d.azzera()
		d.fotogramma(DT)
		# lo squelch dura un attimo di tempo vero: su un computer lento finisce dentro un solo fotogramma (rosso su GitHub il 23 e il 29/12).
		# Si guarda se è partito, non se suona ancora
		var prima: float = d.voci.tempo()
		_evento(Evento.Tipo.RADIO, c[0])
		for i: int in int(0.2 / DT):
			d.fotogramma(DT)
		var squelch: int = int(d.voci._ultima.get(&"squelch_apri", -100.0) >= prima)
		uguale(d.parlato.timbro, c[1], "%s: timbro di %s" % [c[0], coda.in_corso.chi])
		var sotto: Array = d.parlato._strati.map(func(s: StratoAudio) -> StringName: return s.scheda.chiave)
		alti[c[1]] = (BusAudio.effetto(&"Voci", "radio_alti") as AudioEffectHighPassFilter).cutoff_hz
		match c[1]:
			&"terra":
				verifica(BusAudio.acceso(&"Voci", "radio_alti") and sotto == [&"fruscio"] and squelch == 1, "controllo: banda stretta, poco sotto %s" % [sotto])
			&"aereo":
				verifica(BusAudio.acceso(&"Voci", "radio_alti") and &"radio_motore" in sotto and squelch == 1, "caccia: c'è il motore %s" % [sotto])
			&"interfono":
				verifica(not BusAudio.acceso(&"Voci", "radio_alti") and squelch == 0 and &"interfono_vento" in sotto and not &"fruscio" in sotto,
						"interfono: niente filtro né squelch, vento dietro %s" % [sotto])
	verifica(alti[&"terra"] > alti[&"aereo"], "da terra la banda è più stretta che da un aereo")
	_evento(Evento.Tipo.STRUMENTO, &"radio", 1.0)
	await _avanti(6.0)
	verifica(d.parlato._strati.is_empty() and d.voci.voci.all(func(v: VoceAudio) -> bool: return not String(v.scheda.chiave).begins_with("interfono")),
			"finita la battuta, il sotto si spegne")


func prova_il_filmato_si_segue_e_si_salta() -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	p = PartitaFinta.new()
	Sessione.inizia(p, {"id": "op3-m1"}, 7, ComandiFinti.new())
	await fotogrammi(5)
	d = s.pezzi[&"audio"] as DirettoreAudio
	coda = d.coda_radio
	var f: Filmato = Filmato.da_dizionario({"id": "prova", "inquadrature": [{"dura": 20.0, "camera": "legata", "chi": "giocatore", "da": [0, 4, 15], "a": [0, 4, 15]}],
			"battute": [{"a": 0.0, "frase": "op3-m1.radio.radar"}, {"a": 0.3, "frase": "op3-m1.radio.avvistati"}]})
	s.regia.proietta(f)
	await radice.get_tree().create_timer(0.7).timeout
	uguale(_parla(), "radar", "la battuta del filmato va in onda")
	uguale(coda.attesa.size(), 1, "la seconda aspetta il suo turno")
	s.regia.salta()
	await radice.get_tree().create_timer(0.3).timeout
	verifica(coda.in_corso == null and coda.attesa.is_empty(), "saltata la scena, se ne vanno con lei")


## gregari e avvisi valgono in ogni missione: chi vola con i giapponesi li sente in giapponese, avvisi senza eventi compresi
func prova_i_gregari_parlano_la_lingua_di_chi_vola() -> void:
	for parte: int in [Mezzo.USA, Mezzo.GIAPPONE]:
		_monta()
		p.giocatore.squadra = parte
		_evento(Evento.Tipo.RADIO, &"comune.radio.ordine_1", 1.0, p.giocatore.id)
		await _avanti(0.3)
		uguale(String(coda.in_corso.battuta.lingua), "ja" if parte == Mezzo.GIAPPONE else "en", "la risposta a un ordine")
		uguale(coda.in_corso.voce, Battuta.carica(&"comune_radio_ordine_1", Battuta.lingua_della_parte(parte)).voce, "ed è quella voce")
		verifica(coda.sottotitolo().get("testo", "") != "", "con il suo sottotitolo")
		_monta()
		p.giocatore.squadra = parte
		_evento(Evento.Tipo.ABBATTUTO, &"", 1.0, p.giocatore.id)
		await _avanti(0.3)
		uguale(String(coda.in_corso.battuta.lingua), "ja" if parte == Mezzo.GIAPPONE else "en", "l'avviso quando il giocatore cade")
		uguale(coda.sottotitolo().get("nome", ""), Traduzioni.t("BASE"), "lo dice la base, non «Midway» in tutto il Pacifico")


func prova_le_frasi_di_sistema() -> void:
	_monta()
	var io: Aereo = p.giocatore
	var zeri: Array[Aereo] = []
	for i: int in 6:
		var a: Aereo = Aereo.new()
		a.id = 20 + i
		a.squadra = Mezzo.GIAPPONE
		a.ruolo = &"bombardiere" if i == 5 else &"caccia"
		a.metti(io.pos - io.avanti() * 200.0, io.avanti(), 100.0)
		p.aerei.append(a)
		zeri.append(a)
	var dette: Array[String] = []
	var ascolta: Callable = func() -> void:
		for i: int in int(5.0 / DT):
			d.fotogramma(DT)
			if i % 60 == 59:
				await fotogrammi(1)
			if coda.in_corso != null and not String(coda.in_corso.chiave) in dette:
				dette.append(String(coda.in_corso.chiave))
	for i: int in 4:
		_evento(Evento.Tipo.ABBATTUTO, &"", 1.0, zeri[i].id, io.id)
		dette.clear()
		await ascolta.call()
		uguale(dette, (["radio_abbattuto"] if i % 3 == 0 else []) as Array[String], "caccia abbattuto n. %d" % (i + 1))
		await _avanti(20.0)
	dette.clear()
	_evento(Evento.Tipo.ABBATTUTO, &"", 1.0, zeri[5].id, p.aerei[1].id)
	await ascolta.call()
	uguale(dette, ["radio_bombardiere_giu"] as Array[String], "un bombardiere giù")
	# i colpi: da dietro sì, di fronte no
	dette.clear()
	zeri[4].pos = io.pos + io.avanti() * 200.0
	_evento(Evento.Tipo.COLPO_AEREO, &"", 1.0, io.id, zeri[4].id)
	await ascolta.call()
	uguale(dette, [] as Array[String], "di fronte lo vedi da te")
	zeri[4].pos = io.pos - io.avanti() * 200.0
	_evento(Evento.Tipo.COLPO_AEREO, &"", 1.0, io.id, zeri[4].id)
	await ascolta.call()
	uguale(dette, ["radio_in_coda"] as Array[String], "in coda")
	dette.clear()
	_evento(Evento.Tipo.FUMO, &"nero", 0.8, io.id)
	await ascolta.call()
	uguale(dette, ["radio_fumo"] as Array[String], "fumo dal giocatore")
	dette.clear()
	var quota: float = io.pos.y
	var vel: Vector3 = io.vel
	io.pos.y = p.mondo.quota_suolo(io.pos.x, io.pos.z) + 60.0
	io.vel = Vector3(100.0, -30.0, 0.0)
	await ascolta.call()
	uguale(dette, ["radio_quota"] as Array[String], "il mare arriva")
	io.pos.y = quota
	io.vel = vel
	# la missione ha già detto la sua: la notizia di sistema tace
	await _avanti(25.0)
	dette.clear()
	_dire("primo")
	_evento(Evento.Tipo.ABBATTUTO, &"", 1.0, zeri[5].id, io.id)
	await _avanti(20.0)
	verifica(coda.attesa.is_empty(), "niente in attesa")
	uguale(String(coda._dette.keys().back()), "op3-m1_radio_primo", "una voce sola per lo stesso fatto")
	# senza gregari nessuno può dirlo
	d.azzera()
	d.fotogramma(DT)
	for a: Aereo in p.aerei:
		a.vivo = a == io or a.squadra == Mezzo.GIAPPONE
	_evento(Evento.Tipo.COLPO_AEREO, &"", 1.0, io.id, zeri[4].id)
	dette.clear()
	await ascolta.call()
	uguale(dette, [] as Array[String], "da solo, silenzio")
	_evento(Evento.Tipo.ABBATTUTO, &"", 1.0, io.id, zeri[4].id)
	await ascolta.call()
	uguale(dette, ["radio_disperso"] as Array[String], "ma la base ti chiama")


func prova_il_mondo_scende_e_non_pompa() -> void:
	uguale((await _buco_fra_due_battute()) <= -8.0, true, "fra due battute attaccate il mondo resta giù")
	# il guasto apposta: senza la tenuta risale fra l'una e l'altra
	var cfg: Dictionary = d.tab.grezza["radio"]
	var vera: float = cfg["abbassa_ancora_s"]
	cfg["abbassa_ancora_s"] = 0.0
	verifica((await _buco_fra_due_battute()) > -8.0, "senza la tenuta la prova se ne accorge")
	cfg["abbassa_ancora_s"] = vera
	# il livello del bus lo aggiorna il mixer, in tempo vero: lo squelch di chiusura deve finire davvero
	await radice.get_tree().create_timer(0.6).timeout
	await _avanti(3.0)
	vicino(d.abbassamento, 0.0, 0.01, "poi il mondo torna su")
	# vale anche per l'interfono e per un'urgenza
	for nome: StringName in [&"op3-m2.radio.caccia", &"radio_in_coda"]:
		d.azzera()
		d.fotogramma(DT)
		_evento(Evento.Tipo.RADIO, nome)
		await _avanti(0.3)
		verifica(d.abbassamento <= -8.0, "%s: il mondo scende di %.1f dB" % [nome, d.abbassamento])


## quanto risale il mondo al massimo fra la fine di una battuta e l'inizio della seguente
func _buco_fra_due_battute() -> float:
	if d == null:
		_monta()
	d.azzera()
	d.fotogramma(DT)
	_dire("giu")
	_dire("zero")
	coda.attesa[1].priorita = 1
	var su: float = -100.0
	var viste: Array[String] = []
	for i: int in int(5.0 / DT):
		# senza audio vero il livello del bus non si muove: conta chi ha la parola
		d.fotogramma(DT)
		if _parla() != "" and not _parla() in viste:
			viste.append(_parla())
		if (viste.size() == 1 and _parla() == "") or (viste.size() == 2 and _parla() == viste[1] and coda.in_corso.tempo < 0.1):
			su = maxf(su, d.abbassamento)
	return su
