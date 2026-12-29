extends Node
## Scenari da registrare con Movie Maker (li lancia misura.sh): la ScenaVolo vera, col direttore vero dentro.
## --scenario=atollo | demo | caos | ascolto | ondate | picchiata | doppler | radio | ritardo | cadenza | allarme
## --rompi=limite | abbassa | suono | cadenza | voce_bassa | comprimi | musica_forte
## servono a misurare: muta_voce (il mondo sotto la voce), lineare (la voce senza saturazione), solo_musica, senza_musica,
## solo_motore (il motore di chi gioca e nient'altro) e muta_allarme

## le battute radio in inglese del filmato d'apertura (Kokoro-82M): lette da fuori il progetto, solo per questo ascolto
const PartitaAscolto = preload("partita_ascolto.gd")
const VOCI: String = "../app-sorgenti/aurora-squadron/pacifico/src/apertura/suoni/"

## minutaggi dell'ascolto: finiscono nel file .txt accanto all'mp3
const DEMO: Array = [
	[0.0, "volo: motore radiale a crociera, vento, musica calma"],
	[4.0, "manetta al minimo e poi tutta"],
	[9.0, "vista dall'abitacolo"],
	[13.0, "fuori; battuta alla radio (il mondo si abbassa)"],
	[18.0, "uno Zero incrocia: Doppler; la musica passa all'ingaggio"],
	[22.0, "raffica delle .50, colpi a segno sul nemico"],
	[26.0, "lo Zero spara: raffica nemica e colpi sulla nostra lamiera"],
	[29.0, "contraerea"],
	[32.0, "lo Zero s'incendia, esplode (col ritardo del suono) e finisce in mare"],
	[37.0, "picchiata e vibrazione da stallo"],
	[42.0, "a pelo d'acqua: mare, schizzi, scoppio lontano"],
	[46.0, "una nave affonda: metallo che si torce e allarme; seconda battuta alla radio"],
	[51.0, "vittoria: la musica finale parte alla battuta dopo"],
]

## una partita a due ondate, dall'inizio alla fine del quadro: la musica dovrebbe raccontarla da sola
const ONDATE: Array = [
	[0.0, "si vola: motore, vento, musica calma"],
	[8.0, "arrivano i nemici"],
	[19.5, "si combatte: raffiche delle .50 e colpi a segno"],
	[26.0, "abbattuto: l'ondata è finita"],
	[37.0, "si riparte, con un'altra musica"],
	[46.0, "arriva la seconda ondata"],
	[57.5, "seconda battaglia, con la sua musica, e contraerea"],
	[65.0, "abbattuto anche questo"],
	[74.0, "fine del quadro"],
]
const COPIONI: Dictionary = {"demo": DEMO, "ascolto": ASCOLTO, "ondate": ONDATE}

var scenario: String = "demo"
var rompi: String = ""     ## guasta apposta una cosa: la misura relativa deve diventare rossa
var durata: float = 62.0
var partita: PartitaAscolto
var volo: ScenaVolo
var audio: DirettoreAudio
var t: float = 0.0
var _tono: AudioStreamPlayer
var _voce_da: float = -1.0          ## quando è cominciata la voce che sta parlando
var _voci: Array = []               ## [da, a] di ogni voce alla radio: finiscono nell'ESITO


class Manetta:
	extends SorgenteComandi
	var valore: float = 0.75
	func leggi(c: ComandiVolo, _passo: int) -> void:
		c.azzera()
		c.manetta = valore


var manetta: Manetta = Manetta.new()


func _ready() -> void:
	process_priority = 100     # dopo il direttore: così le prove sulle voci vedono quelle appena partite
	Impostazioni.salva_su_disco = false
	get_viewport().disable_3d = true    # qui si registra solo il suono
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--scenario="):
			scenario = a.get_slice("=", 1)
		if a.begins_with("--rompi="):
			rompi = a.get_slice("=", 1)
	volo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	add_child(volo)
	audio = volo.pezzi[&"audio"] as DirettoreAudio
	if scenario == "atollo":
		_inizia_atollo()
	else:
		partita = PartitaAscolto.new()
		partita.copione = Callable(self, "_copione_" + scenario)
		Sessione.inizia(partita, {}, 1, manetta)
	if has_method("_prepara_" + scenario):
		call("_prepara_" + scenario)
	_guasta()


func _guasta() -> void:
	match rompi:
		"limite":
			BusAudio.accendi(&"Master", "limite", false)
			AudioServer.set_bus_volume_db(0, 14.0)
		"abbassa":
			audio.tab.grezza["radio_abbassa_db"] = 0.0
		"suono":
			audio.velocita_suono = 1e9
		"cadenza":
			audio.tab.scheda(&"mia_mg50").flussi = audio.tab.scheda(&"mia_mg77").flussi
		"voce_bassa":
			audio.tab.grezza["voce_db"] = -14.0
		"lineare":
			BusAudio.accendi(&"Master", "limite", false)
		"musica_forte", "musica_bassa", "solo_musica", "senza_musica":
			if rompi == "musica_forte":
				audio.musica._db += 9.0
			if rompi == "musica_bassa":
				audio.musica._db -= 8.0
			for bus: StringName in BusAudio.MONDO:
				if (bus == &"Musica") == (rompi == "senza_musica"):
					AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), true)
		"senza_motore":
			AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Motori"), true)
		"solo_motore":
			for bus: StringName in BusAudio.MONDO:
				if bus != &"Motori":
					AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), true)
			for f: Dictionary in (audio.tab.grezza["motori"]["famiglie"] as Dictionary).values():
				f["db_altri"] = -80.0
		"muta_allarme", "sirena_fioca":
			audio.tab.scheda(&"sirena").db = -80.0 if rompi == "muta_allarme" else -25.0
			audio.tab.scheda(&"allarme_mio").db = -80.0 if rompi == "muta_allarme" else -25.0
		"sirena_corta":     # com'era: oltre i 10 km l'allarme dei tuoi non partiva
			audio.tab.scheda(&"allarme_mio").sempre = false
			audio.tab.scheda(&"allarme_mio").max_m = 10000.0
		"conferme_fioche":
			audio.tab.scheda(&"abbattuto").db = -30.0
		"comprimi":
			var c: AudioEffectCompressor = AudioEffectCompressor.new()
			c.threshold = -30.0
			c.ratio = 8.0
			AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Voci"), c)


func _process(delta: float) -> void:
	t += delta
	_segui_la_voce()
	if battaglia != null and volo != null:
		_segna_i_suoni()
	if t >= durata and volo != null:
		print("ESITO ", JSON.stringify({"scenario": scenario, "durata": durata, "minutaggi": COPIONI.get(scenario, []), "voce": _voci}))
		# si chiude per bene: prima la partita e la scena, poi il programma
		Sessione.chiudi()
		volo.queue_free()
		volo = null
		await get_tree().create_timer(0.3).timeout
		get_tree().quit()


func _segui_la_voce() -> void:
	if audio == null or volo == null:
		return
	var parla: bool = audio.parlato.lettore.playing
	if rompi == "lineare":     # il direttore la riaccende a ogni chiamata: si rispegne a ogni fotogramma
		BusAudio.accendi(&"Voci", "radio_sporco", false)
	if parla and rompi == "muta_voce":
		audio.parlato.lettore.volume_db = -80.0
	if parla and _voce_da < 0.0:
		_voce_da = t
	elif not parla and _voce_da >= 0.0:
		_voci.append([snappedf(_voce_da, 0.01), snappedf(t, 0.01)])
		_voce_da = -1.0


# ---------------------------------------------------------------- la Battaglia aperta vera

var battaglia: Battaglia
var _nate: Dictionary[int, bool] = {}
var _musica: String = ""


## ai comandi c'è il pilota delle prove: insegue e spara come una mano vera, sempre allo stesso modo
class Pilota:
	extends SorgenteComandi
	var pilota: PilotaFinto = PilotaFinto.new()
	var b: Battaglia
	func leggi(c: ComandiVolo, _passo: int) -> void:
		var d: ComandiVolo = pilota.decidi(b)
		for n: Dictionary in d.get_property_list():
			if int(n["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				c.set(n["name"], d.get(n["name"]))


func _inizia_atollo() -> void:
	durata = 90.0
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": 2})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	battaglia = Battaglia.new()
	var chi: Pilota = Pilota.new()
	chi.b = battaglia
	Sessione.inizia(battaglia, m, 2, chi)


## nel .log: ogni suono che parte (quando, quale, a che distanza, da che lato) e i cambi di musica; lo legge analizza.py
func _segna_i_suoni() -> void:
	# il punto nel filmato: nei rallentatori `t` resta indietro
	var quando: float = Engine.get_process_frames() / 60.0
	var camera: Camera3D = get_viewport().get_camera_3d()
	for v: VoceAudio in audio.voci.voci:
		if _nate.has(v.get_instance_id()):
			continue
		_nate[v.get_instance_id()] = true
		var lontano: float = 0.0
		var lato: float = 0.0
		if v.posizionale and camera != null:
			var verso: Vector3 = Mondo.in_scena(v.pos) - camera.global_position
			lontano = verso.length()
			lato = camera.global_basis.x.dot(verso.normalized())
		print("SUONO %.2f %s %.0f %.2f %.1f" % [quando, v.scheda.chiave, lontano, lato, v.db])
	var ora: String = "%s %s" % [audio.musica.stato, audio.musica.clip_in_corso()]
	if ora != _musica:
		_musica = ora
		print("MUSICA %.2f %s" % [quando, _musica])


## vero nel passo in cui l'istante `quando` è passato
func _ora(s: float, quando: float) -> bool:
	return s >= quando and s - Partita.DT < quando


func _ogni(s: float, da: float, a: float, passi: int) -> bool:
	return s >= da and s < a and partita.passo_n % passi == 0


func _voce(n: int) -> AudioStream:
	return AudioStreamMP3.load_from_file(ProjectSettings.globalize_path("res://").path_join(VOCI + "voce%d.mp3" % n))


func _zero() -> Aereo:
	return partita.aerei[1] if partita.aerei.size() > 1 else null


# ---------------------------------------------------------------- l'ascolto di un minuto

func _copione_demo(p: PartitaAscolto, s: float) -> void:
	var io: Aereo = p.giocatore
	var avanti: Vector3 = Vector3(1.0, 0.0, 0.0)
	if s < 4.0:
		manetta.valore = 0.75
		io.giri = 0.75
	elif s < 9.0:
		manetta.valore = 0.1 if s < 6.3 else 1.0
		io.giri = lerpf(io.giri, 0.2 if s < 6.3 else 1.0, 0.03)
	elif s < 37.0:
		manetta.valore = 0.85
		io.giri = lerpf(io.giri, 0.85, 0.02)
		io.carico = 3.5 if s > 22.0 and s < 30.0 else 1.0
	if _ora(s, 9.0):
		volo.regia.vista = Regia.Vista.CABINA
	if _ora(s, 13.0):
		volo.regia.vista = Regia.Vista.INSEGUI
	if _ora(s, 13.4):
		audio.radio(_voce(1))
	# lo Zero arriva di fronte e incrocia al secondo 20
	if _ora(s, 16.0):
		var z: Aereo = p.nuovo(2, &"a6m", Mezzo.GIAPPONE, io.pos + Vector3(960.0, 12.0, 35.0), -avanti, 130.0)
		z.giri = 0.9
	var z: Aereo = _zero()
	if z != null and _ora(s, 21.0):
		# adesso ci sta davanti e va nella nostra direzione
		z.metti(io.pos + Vector3(140.0, 8.0, 10.0), avanti, 112.0)
	if _ogni(s, 22.0, 25.0, 5):
		p.fa(Evento.Tipo.SPARO, io.pos + avanti * 3.0, io.id, -1, &"m2_127")
		if z != null and p.passo_n % 15 == 0:
			p.fa(Evento.Tipo.COLPO_AEREO, z.pos, z.id, io.id, &"ala_sx")
	if z != null and _ora(s, 25.6):
		z.metti(io.pos + Vector3(-130.0, 6.0, -15.0), avanti, 112.0)
	if z != null and _ogni(s, 26.0, 28.4, 4):
		p.fa(Evento.Tipo.SPARO, z.pos, z.id, -1, &"type97")
		if s > 26.5 and p.passo_n % 16 == 0:
			p.fa(Evento.Tipo.COLPO_AEREO, io.pos + Vector3(0.0, 0.5, 2.0), io.id, z.id, &"fusoliera")
	if _ogni(s, 29.0, 32.0, 21):
		var k: int = p.passo_n % 5
		p.fa(Evento.Tipo.SCOPPIO_FLAK, io.pos + Vector3(60.0 + 40.0 * k, 25.0 - 12.0 * k, -70.0 + 33.0 * k), -1, -1, &"", 20.0)
	if z != null and _ora(s, 31.0):
		z.metti(io.pos + Vector3(230.0, -10.0, 60.0), avanti, 100.0)
	if z != null and _ogni(s, 31.3, 33.0, 5):
		p.fa(Evento.Tipo.SPARO, io.pos, io.id, -1, &"m2_127")
		p.fa(Evento.Tipo.COLPO_AEREO, z.pos, z.id, io.id, &"motore")
	if z != null and _ora(s, 32.6):
		p.fa(Evento.Tipo.MOTORE_FERMO, z.pos, z.id)
		p.fa(Evento.Tipo.INCENDIO, z.pos, z.id, -1, &"motore", 1.0)
		p.fa(Evento.Tipo.PEZZO_PERSO, z.pos, z.id, -1, &"ala_sx")
	if z != null and _ora(s, 33.6):
		p.fa(Evento.Tipo.ABBATTUTO, z.pos, z.id, io.id)
		p.fa(Evento.Tipo.ESPLOSIONE, z.pos, z.id, io.id, &"aereo", 1.3)
		z.vivo = false
	if _ora(s, 35.2):
		p.fa(Evento.Tipo.SCHIANTO_MARE, Vector3(io.pos.x + 150.0, 0.0, io.pos.z + 300.0), 2)
		p.aerei.resize(1)
	# picchiata e richiamata
	if s >= 37.0 and s < 42.0:
		var giu: float = -110.0 * sin(clampf((s - 37.0) / 5.0, 0.0, 1.0) * PI * 0.8)
		io.vel = Vector3(150.0, giu, 0.0)
		io.giri = 0.9
		io.stallo = clampf((s - 39.8) / 0.4, 0.0, 1.0) * (1.0 if s < 41.3 else 0.0)
		io.carico = 1.0 + 4.0 * io.stallo
	if _ora(s, 42.0):
		io.stallo = 0.0
		io.carico = 1.0
		io.pos.y = 25.0
		io.vel = Vector3(120.0, 0.0, 0.0)
	if _ogni(s, 42.5, 44.0, 9):
		p.fa(Evento.Tipo.COLPO_MARE, Vector3(io.pos.x + 25.0, 0.0, io.pos.z + float(p.passo_n % 4) * 9.0 - 12.0), -1, 1, &"", 12.7)
	if _ora(s, 43.5):
		p.fa(Evento.Tipo.SCOPPIO_BOMBA, io.pos + Vector3(300.0, -25.0, 850.0), -1, -1, &"mare")
	if _ora(s, 46.0):
		p.fa(Evento.Tipo.NAVE_AFFONDA, io.pos + Vector3(400.0, -20.0, 200.0), -1, -1, &"di_lato")
		io.vel = Vector3(120.0, 35.0, 0.0)
	if _ora(s, 47.5):
		audio.radio(_voce(4))
	if _ora(s, 51.0):
		p.fa(Evento.Tipo.FINE, io.pos, -1, -1, &"vittoria")


# ---------------------------------------------------------------- la scena del confronto prima/dopo

## inizio di ogni pezzo: lì si taglia per mettere «prima» e «dopo» uno di seguito all'altro
const ASCOLTO: Array = [
	[0.0, "motore del proprio caccia: minimo, crociera, pieno"],
	[7.0, "raffiche delle .50 e colpi a segno sullo Zero"],
	[13.0, "lo Zero spara (20 mm e 7,7): colpi sulla nostra lamiera"],
	[19.0, "contraerea vicina e lontana"],
	[25.0, "esplosioni vicina e lontana, colonna d'acqua, colpi in mare"],
	[31.0, "passaggio radente di uno Zero"],
	[37.0, "picchiata e richiamata"],
	[43.0, "battaglia con la radio: voci, armi, contraerea, motore"],
]
const ASCOLTO_FINE: float = 55.0


func _prepara_ascolto() -> void:
	durata = ASCOLTO_FINE


## un nemico nuovo al posto di quello di prima
func _nemico(p: PartitaAscolto, dove: Vector3, verso: Vector3, velocita: float) -> Aereo:
	p.aerei.resize(1)
	var z: Aereo = p.nuovo(2, &"a6m", Mezzo.GIAPPONE, p.giocatore.pos + dove, verso, velocita)
	z.giri = 0.9
	return z


func _copione_ascolto(p: PartitaAscolto, s: float) -> void:
	var io: Aereo = p.giocatore
	var avanti: Vector3 = Vector3(1.0, 0.0, 0.0)
	var z: Aereo = _zero()
	if s < 37.0:
		var voluta: float = 0.0 if s < 2.5 else (0.55 if s < 4.6 else (1.0 if s < 7.0 else 0.8))
		manetta.valore = voluta
		io.giri = move_toward(io.giri, maxf(voluta, 0.2) if s > 0.1 else 0.2, 0.012)
		if s < 0.05:
			io.giri = 0.2
	if _ora(s, 7.0):
		_nemico(p, Vector3(140.0, 6.0, 8.0), avanti, 112.0)
	if z != null and (_ogni(s, 7.6, 9.2, 5) or _ogni(s, 10.4, 12.2, 5)):
		p.fa(Evento.Tipo.SPARO, io.pos + avanti * 3.0, io.id, -1, &"m2_50")
		if p.passo_n % 15 == 0:
			p.fa(Evento.Tipo.COLPO_AEREO, z.pos, z.id, io.id, &"ala_sx")
	if _ora(s, 13.0):
		_nemico(p, Vector3(-120.0, 5.0, -12.0), avanti, 112.0)
	if z != null and _ogni(s, 13.5, 15.2, 15):
		p.fa(Evento.Tipo.SPARO, z.pos, z.id, -1, &"tipo99_1")
	if z != null and (_ogni(s, 13.5, 15.2, 16) or _ogni(s, 16.2, 17.8, 16)):
		p.fa(Evento.Tipo.COLPO_AEREO, io.pos + Vector3(0.0, 0.5, 2.0), io.id, z.id, &"fusoliera")
	if z != null and _ogni(s, 16.2, 17.8, 4):
		p.fa(Evento.Tipo.SPARO, z.pos, z.id, -1, &"tipo97")
	if _ora(s, 19.0):
		p.aerei.resize(1)
	if _ogni(s, 19.3, 22.0, 33):
		var k: int = p.passo_n % 5
		p.fa(Evento.Tipo.SCOPPIO_FLAK, io.pos + Vector3(30.0 + 12.0 * k, 14.0 - 8.0 * k, -40.0 + 20.0 * k), -1, -1, &"", 26.0)
	if _ogni(s, 22.0, 24.0, 26):
		p.fa(Evento.Tipo.SCOPPIO_FLAK, io.pos + Vector3(900.0, 80.0, -500.0 + float(p.passo_n % 7) * 90.0), -1, -1, &"", 26.0)
	if _ora(s, 25.2):
		p.fa(Evento.Tipo.ESPLOSIONE, io.pos + Vector3(60.0, -5.0, 30.0), 9, -1, &"aereo", 1.3)
	if _ora(s, 27.0):
		p.fa(Evento.Tipo.ESPLOSIONE, io.pos + Vector3(500.0, -40.0, 500.0), 9, -1, &"deposito", 2.0)
	if _ora(s, 27.6):
		p.fa(Evento.Tipo.SCOPPIO_BOMBA, io.pos + Vector3(60.0, -40.0, -80.0), -1, -1, &"mare")
	if _ogni(s, 29.5, 30.8, 9):
		p.fa(Evento.Tipo.COLPO_MARE, io.pos + Vector3(20.0, -15.0, float(p.passo_n % 4) * 9.0 - 12.0), -1, 1, &"", 12.7)
	# passaggio radente: di fronte, a 20 m, al secondo 34
	if _ora(s, 32.0):
		_nemico(p, Vector3(480.0, 6.0, 20.0), -avanti, 130.0)
	if _ora(s, 37.0):
		p.aerei.resize(1)
	if s >= 37.0 and s < 43.0:
		var giu: float = -120.0 * sin(clampf((s - 37.0) / 5.5, 0.0, 1.0) * PI * 0.85)
		io.vel = Vector3(160.0, giu, 0.0)
		manetta.valore = 0.6
		io.giri = 0.85
		io.stallo = clampf((s - 41.0) / 0.4, 0.0, 1.0) * (1.0 if s < 42.4 else 0.0)
		io.carico = 1.0 + 4.5 * io.stallo
	if _ora(s, 43.0):
		io.stallo = 0.0
		io.carico = 1.0
		io.vel = Vector3(110.0, 0.0, 0.0)
		manetta.valore = 1.0
		io.giri = 1.0
		_nemico(p, Vector3(200.0, 10.0, 15.0), avanti, 112.0)
	if _ora(s, 43.4):
		audio.coda_radio.chiama(&"op3-m3.radio.zeri")
	if _ora(s, 46.5):
		audio.coda_radio.chiama(&"op3-m3.radio.uniti")
	if _ora(s, 50.5):
		audio.coda_radio.chiama(&"op3-m3.radio.tira_su")
	if z != null and _ogni(s, 43.8, 49.0, 5) and fmod(s, 1.6) < 1.0:
		p.fa(Evento.Tipo.SPARO, io.pos, io.id, -1, &"m2_50")
		if p.passo_n % 15 == 0:
			p.fa(Evento.Tipo.COLPO_AEREO, z.pos, z.id, io.id, &"motore")
	if _ogni(s, 44.0, 53.0, 41):
		var k: int = p.passo_n % 3
		p.fa(Evento.Tipo.SCOPPIO_FLAK, io.pos + Vector3(50.0 + 60.0 * k, 20.0 - 15.0 * k, -60.0 + 50.0 * k), -1, -1, &"", 26.0)
	if z != null and _ora(s, 49.0):
		p.fa(Evento.Tipo.MOTORE_FERMO, z.pos, z.id)
		p.fa(Evento.Tipo.PEZZO_PERSO, z.pos, z.id, -1, &"ala_sx")
		p.fa(Evento.Tipo.ESPLOSIONE, z.pos, z.id, io.id, &"aereo", 1.3)
		z.vivo = false


# ---------------------------------------------------------------- due ondate: la musica che segue la partita

func _prepara_ondate() -> void:
	durata = 84.0


func _copione_ondate(p: PartitaAscolto, s: float) -> void:
	var io: Aereo = p.giocatore
	var avanti: Vector3 = Vector3(1.0, 0.0, 0.0)
	manetta.valore = 0.75 if s < 5.0 or s > 36.0 and s < 46.0 else 1.0
	io.giri = move_toward(io.giri, manetta.valore, 0.006)
	for ondata: float in [0.0, 38.0] as Array[float]:
		if _ora(s, 8.0 + ondata):
			_nemico(p, Vector3(3400.0, 60.0, 30.0), -avanti, 130.0)
		var z: Aereo = _zero()
		if z == null or not z.vivo:
			continue
		if _ora(s, 20.0 + ondata):
			z.metti(io.pos + Vector3(150.0, 8.0, 10.0), avanti, 112.0)
		if _ogni(s, 20.6 + ondata, 22.0 + ondata, 5) or _ogni(s, 23.0 + ondata, 25.6 + ondata, 5):
			p.fa(Evento.Tipo.SPARO, io.pos + avanti * 3.0, io.id, -1, &"m2_50")
			if p.passo_n % 15 == 0:
				p.fa(Evento.Tipo.COLPO_AEREO, z.pos, z.id, io.id, &"ala_sx")
		if ondata > 0.0 and _ogni(s, 59.0, 64.0, 47):
			var k: int = p.passo_n % 3
			p.fa(Evento.Tipo.SCOPPIO_FLAK, io.pos + Vector3(150.0 + 60.0 * k, 40.0 - 25.0 * k, -110.0 + 90.0 * k), -1, -1, &"", 26.0)
		if _ora(s, 26.0 + ondata + (1.0 if ondata > 0.0 else 0.0)):
			p.fa(Evento.Tipo.MOTORE_FERMO, z.pos, z.id)
			p.fa(Evento.Tipo.ABBATTUTO, z.pos, z.id, io.id)
			p.fa(Evento.Tipo.ESPLOSIONE, z.pos, z.id, io.id, &"aereo", 1.3)
			z.vivo = false
	if _ora(s, 74.0):
		p.fa(Evento.Tipo.FINE, io.pos, -1, -1, &"vittoria")


# ---------------------------------------------------------------- tutto insieme: serve al picco

func _prepara_caos() -> void:
	durata = 12.0
	for i: int in 30:
		partita.nuovo(10 + i, &"a6m" if i % 2 == 0 else &"f4f", Mezzo.GIAPPONE if i % 2 == 0 else Mezzo.USA,
				partita.giocatore.pos + Vector3(25.0 + 9.0 * i, float(i % 7) - 3.0, 12.0 - 2.0 * i), Vector3(1.0, 0.0, 0.0), 110.0)


func _copione_caos(p: PartitaAscolto, s: float) -> void:
	var io: Aereo = p.giocatore
	manetta.valore = 1.0
	io.giri = 1.0
	if _ogni(s, 1.0, 11.0, 5):
		p.fa(Evento.Tipo.SPARO, io.pos, io.id, -1, &"m2_127")
		p.fa(Evento.Tipo.SPARO, io.pos, io.id, -1, &"type99_20")
		for i: int in 12:
			var a: Aereo = p.aerei[1 + i]
			p.fa(Evento.Tipo.SPARO, a.pos, a.id)
	if _ogni(s, 1.0, 11.0, 6):
		p.fa(Evento.Tipo.ESPLOSIONE, io.pos + Vector3(12.0, 0.0, 5.0), 11, 1, &"aereo", 2.0)
		p.fa(Evento.Tipo.COLPO_AEREO, io.pos, io.id, 12)
		p.fa(Evento.Tipo.SCOPPIO_FLAK, io.pos + Vector3(-15.0, 4.0, 3.0))
		p.fa(Evento.Tipo.SALVA_NAVE, io.pos + Vector3(20.0, -5.0, -8.0))
	if _ora(s, 5.0):
		audio.radio(_voce(1))


# ---------------------------------------------------------------- la radio della picchiata

## le sette battute di op3-m3, che nei file crescono di volume: il canale non deve appiattirle. Due giri: all'interfono
## (è il mitragliere che parla) e poi le stesse passate dal canale radio, dove c'è la saturazione
const PICCHIATA: Array[String] = ["diecimila", "ottomila", "seimila", "quattromila", "sgancia_ora", "tira_su", "fuori"]


func _prepara_picchiata() -> void:
	durata = 7.0 * PICCHIATA.size() + 4.0
	_zitto()


func _copione_picchiata(_p: PartitaAscolto, s: float) -> void:
	var giro: float = 3.5 * PICCHIATA.size() + 2.0
	if _ora(s, giro):
		audio.tab.grezza["radio"]["voci"]["mitragliere"] = "aereo"
	for i: int in PICCHIATA.size():
		if _ora(s, 1.0 + 3.5 * i) or _ora(s, giro + 1.0 + 3.5 * i):
			audio.coda_radio.chiama(StringName("op3-m3.radio." + PICCHIATA[i]))


# ---------------------------------------------------------------- misure

## un mondo zitto: niente motore proprio, niente vento, niente musica
func _zitto() -> void:
	Impostazioni.scrivi("audio/musica", 0.0)
	partita.giocatore.vivo = false
	partita.giocatore.vel = Vector3.ZERO


func _sinusoide(hz: float, ampiezza: float) -> AudioStreamWAV:
	var w: AudioStreamWAV = AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 32000
	var dati: PackedByteArray = PackedByteArray()
	dati.resize(64000)
	for i: int in 32000:
		dati.encode_s16(i * 2, int(sin(TAU * hz * i / 32000.0) * ampiezza * 32767.0))
	w.data = dati
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = 32000
	return w


## in volo di crociera, col proprio motore: parte l'allarme a una base 3 km a destra di chi ascolta
func _prepara_allarme() -> void:
	durata = 12.0
	Impostazioni.scrivi("audio/musica", 0.0)


func _copione_allarme(p: PartitaAscolto, s: float) -> void:
	if _ora(s, 2.0):
		p.fa(Evento.Tipo.ALLARME, audio.ascolto() + volo.get_viewport().get_camera_3d().global_basis.x * 3000.0, -1, -1, &"base", 6.0)


## l'attacco a una nave dei tuoi a 15 km, a destra: nella Battaglia aperta le flotte stanno anche più in là (R08)
func _prepara_allarme_lontano() -> void:
	_prepara_allarme()
	partita.nuovo(9, &"f4f", Mezzo.USA, partita.giocatore.pos + Vector3(0.0, 300.0, 900.0), Vector3(1.0, 0.0, 0.0), 100.0)


func _copione_allarme_lontano(p: PartitaAscolto, s: float) -> void:
	if _ora(s, 2.0):
		p.fa(Evento.Tipo.ALLARME, audio.ascolto() + volo.get_viewport().get_camera_3d().global_basis.x * 15000.0, 9, -1, &"nave", 6.0)


## lo Zero passa a 150 m/s davanti a chi ascolta; al posto del motore un tono a 440 Hz
func _prepara_doppler() -> void:
	durata = 9.0
	_zitto()
	var z: Aereo = partita.nuovo(2, &"a6m", Mezzo.GIAPPONE, partita.giocatore.pos + Vector3(-600.0, 0.0, -40.0), Vector3(1.0, 0.0, 0.0), 150.0)
	z.giri = 0.5
	audio.motori._scheda(&"radiale_giapponese", "crociera", true).flussi = [_sinusoide(440.0, 0.5)]


func _copione_doppler(_p: PartitaAscolto, _s: float) -> void:
	pass


## un tono a 8 kHz sul bus Effetti (fuori dalla banda della radio) fa da «mondo»; poi parla la radio
func _prepara_radio() -> void:
	durata = 8.0
	_zitto()
	_tono = AudioStreamPlayer.new()
	_tono.stream = _sinusoide(8000.0, 0.1)
	_tono.bus = &"Effetti"
	add_child(_tono)
	_tono.play()


func _copione_radio(_p: PartitaAscolto, s: float) -> void:
	if _ora(s, 2.0):
		audio.radio(_voce(4))


func _prepara_ritardo() -> void:
	durata = 5.0
	_zitto()
	# un tono con l'attacco netto al posto del boato
	audio.tab.scheda(&"esplosione_lontana").flussi = [_sinusoide(1000.0, 0.5)]


func _copione_ritardo(p: PartitaAscolto, s: float) -> void:
	if _ora(s, 1.0):
		p.fa(Evento.Tipo.ESPLOSIONE, audio.ascolto() + Vector3(0.0, 0.0, -686.0))


func _prepara_cadenza() -> void:
	durata = 4.0
	_zitto()


func _copione_cadenza(p: PartitaAscolto, s: float) -> void:
	if _ogni(s, 1.0, 3.0, 5):
		p.fa(Evento.Tipo.SPARO, p.giocatore.pos, 1, -1, &"m2_127")
