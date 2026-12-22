extends Node
## Scenari da registrare con Movie Maker (li lancia misura.sh): la ScenaVolo vera, col direttore vero dentro.
## --scenario=demo | caos | doppler | radio | ritardo | cadenza     --rompi=limite | abbassa | suono | cadenza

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
	[46.0, "una nave affonda: sirena; seconda battuta alla radio"],
	[51.0, "vittoria: la musica finale parte alla battuta dopo"],
]

var scenario: String = "demo"
var rompi: String = ""     ## guasta apposta una cosa: la misura relativa deve diventare rossa
var durata: float = 62.0
var partita: PartitaAscolto
var volo: ScenaVolo
var audio: DirettoreAudio
var t: float = 0.0
var _tono: AudioStreamPlayer


class Manetta:
	extends SorgenteComandi
	var valore: float = 0.75
	func leggi(c: ComandiVolo, _passo: int) -> void:
		c.azzera()
		c.manetta = valore


var manetta: Manetta = Manetta.new()


func _ready() -> void:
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


func _process(delta: float) -> void:
	t += delta
	if t >= durata and volo != null:
		print("ESITO ", JSON.stringify({"scenario": scenario, "durata": durata, "minutaggi": DEMO if scenario == "demo" else []}))
		# si chiude per bene: prima la partita e la scena, poi il programma
		Sessione.chiudi()
		volo.queue_free()
		volo = null
		await get_tree().create_timer(0.3).timeout
		get_tree().quit()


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


## lo Zero passa a 150 m/s davanti a chi ascolta; al posto del motore un tono a 440 Hz
func _prepara_doppler() -> void:
	durata = 9.0
	_zitto()
	var z: Aereo = partita.nuovo(2, &"a6m", Mezzo.GIAPPONE, partita.giocatore.pos + Vector3(-600.0, 0.0, -40.0), Vector3(1.0, 0.0, 0.0), 150.0)
	z.giri = 0.5
	audio.motori._scheda(&"radiale_giapponese", "alto", true).flussi = [_sinusoide(440.0, 0.5)]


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
