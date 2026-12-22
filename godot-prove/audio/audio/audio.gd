extends Node
## Direttore dell'audio (autoload «Audio»): bus, voci con tetto e priorità, motori, armi, eventi nel mondo,
## radio e musica. Il gioco gli dice cosa succede e dove; lui decide cosa si sente.

const SUONO: float = 343.0            ## m/s
const TETTO_TELEFONO: int = 32        ## voci insieme, tutto compreso
const TETTO_PC: int = 56
const RISERVATE: int = 16             ## motore proprio 3, armi 8, radio 2, musica 2, interfaccia 1
const COLPI_INSIEME: int = 8
const ANTICIPO: float = 0.1           ## silenzio in testa ai file dei colpi (prepara_suoni.py)
const PASSI_AL_SECONDO: float = 60.0  ## la cadenza delle armi è in passi della simulazione (sim/volo.js: 5 = 12/s)
const FILE_IMPOSTAZIONI: String = "user://impostazioni_audio.cfg"

const PRIORITA_ESPLOSIONE: int = 60
const PRIORITA_IMPATTO: int = 50
const PRIORITA_NEMICO: int = 40
const PRIORITA_MOTORE: int = 30
const PRIORITA_MOTORE_VICINO: int = 70   ## i 3 aerei più vicini non li zittisce nessuno scoppio

## volume di base di ogni bus (dB): il missaggio. Le impostazioni del giocatore si sommano sopra
const BASE_DB: Dictionary = {
	"Master": 0.0, "Mondo": 0.0, "Motori": -3.0, "Armi": -4.0, "Esplosioni": 0.0, "Ambiente": -6.0,
	"Radio": 0.0, "Musica": -12.0, "Interfaccia": -6.0,
}
const PADRI: Array = [
	["Mondo", "Master"], ["Motori", "Mondo"], ["Armi", "Mondo"], ["Esplosioni", "Mondo"], ["Ambiente", "Mondo"],
	["Radio", "Master"], ["Musica", "Master"], ["Interfaccia", "Master"],
]
## strato basso e alto di ogni motore, e come cambia il tono col regime
const MOTORI: Dictionary = {
	"merlin": {"basso": "merlin_basso", "alto": "merlin_alto", "tono_b": Vector2(0.85, 1.25), "tono_a": Vector2(0.75, 1.05)},
	"radiale": {"basso": "radiale_basso", "alto": "radiale_alto", "tono_b": Vector2(0.75, 1.15), "tono_a": Vector2(0.7, 1.02)},
	"quadrimotore": {"basso": "quadrimotore", "alto": "quadrimotore", "tono_b": Vector2(0.85, 1.15), "tono_a": Vector2(0.85, 1.15)},
}
const BRANI: Array[String] = ["calma", "ingaggio", "asso"]
const BPM: Array[float] = [110.0, 122.0, 120.0]


## un aereo che si sente: il gioco ne aggiorna posizione e regime, il direttore decide se dargli una voce
class Aereo extends RefCounted:
	var tipo: String = "merlin"
	var posizione: Vector3 = Vector3.ZERO
	var regime: float = 0.6
	var vivo: bool = true
	var distanza_prima: float = -1.0
	var doppler: float = 1.0
	var voci: Array[AudioStreamPlayer3D] = []


var tetto: int = TETTO_PC
var rompi: String = ""                ## solo per le prove: guasta apposta una cosa (vedi prova.sh)
var senza_intonazione: bool = false   ## solo per le prove: il regime non cambia il tono
var suoni: Dictionary = {}
var aerei: Array[Aereo] = []
var cabina: bool = false
var stato_musica: int = 0
var voci_rubate: int = 0
var voci_rifiutate: int = 0

var _pozzo: Array[AudioStreamPlayer3D] = []
var _proprio: Array[AudioStreamPlayer] = []   # basso, alto, abitacolo
var _proprio_tipo: String = ""
var _proprio_regime: float = 0.6
var _armi: AudioStreamPlayer
var _colpi_fino: Array[float] = []
var _spara: bool = false
var _prossimo_colpo: float = 0.0
var _passi_colpo: int = 5
var _radio: AudioStreamPlayer
var _fruscio: AudioStreamPlayer
var _radio_fine: float = -1.0
var _ui: AudioStreamPlayer
var _musica: AudioStreamPlayer
var _coda_eventi: Array[Dictionary] = []
var _orologio: float = 0.0
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--rompi="):
			rompi = a.get_slice("=", 1)
	_caso.seed = 1942
	var telefono: bool = OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android") \
			or "--telefono" in OS.get_cmdline_user_args()
	tetto = TETTO_TELEFONO if telefono else TETTO_PC
	_crea_bus()
	_carica_suoni()
	_crea_lettori()
	carica_impostazioni(FILE_IMPOSTAZIONI)


# ---------------------------------------------------------------- bus, impostazioni

func _crea_bus() -> void:
	for coppia: Array in PADRI:
		AudioServer.add_bus()
		var i: int = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, coppia[0])
		AudioServer.set_bus_send(i, coppia[1])
	for nome: String in BASE_DB:
		AudioServer.set_bus_volume_db(_bus(nome), BASE_DB[nome])
	# tetto finale: niente campioni sopra -1.5 dB
	if rompi != "limitatore":
		var lim: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.5
		lim.release = 0.1
		AudioServer.add_bus_effect(0, lim)
	else:
		AudioServer.set_bus_volume_db(0, 14.0)
	# quando parla la radio il mondo scende (il bus Radio sta a destra di Mondo, quindi è già calcolato)
	var comp: AudioEffectCompressor = AudioEffectCompressor.new()
	comp.sidechain = &"Radio" if rompi != "radio" else &""
	comp.threshold = -24.0
	comp.ratio = 4.0
	comp.attack_us = 20000.0
	comp.release_ms = 350.0
	AudioServer.add_bus_effect(_bus("Mondo"), comp)
	# filtro d'epoca: banda stretta e un filo di saturazione
	var alto: AudioEffectHighPassFilter = AudioEffectHighPassFilter.new()
	alto.cutoff_hz = 380.0
	var basso: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	basso.cutoff_hz = 2900.0
	var sporco: AudioEffectDistortion = AudioEffectDistortion.new()
	sporco.mode = AudioEffectDistortion.MODE_OVERDRIVE
	sporco.drive = 0.22
	sporco.post_gain = -1.0
	for effetto: AudioEffect in [alto, sporco, basso]:
		AudioServer.add_bus_effect(_bus("Radio"), effetto)
	# dalla cabina il mondo arriva più scuro (spento finché non si è dentro)
	for nome: String in ["Motori", "Esplosioni", "Ambiente"]:
		var tettuccio: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
		tettuccio.cutoff_hz = 900.0 if nome == "Motori" else 1600.0
		AudioServer.add_bus_effect(_bus(nome), tettuccio)
		AudioServer.set_bus_effect_enabled(_bus(nome), 0, false)


func _bus(nome: String) -> int:
	return AudioServer.get_bus_index(nome)


## volume di una categoria scelto dal giocatore, 0..1 (0 = muto)
func imposta_volume(categoria: String, valore: float) -> void:
	var i: int = _bus(categoria)
	if i < 0:
		return
	AudioServer.set_bus_volume_db(i, BASE_DB[categoria] + linear_to_db(clampf(valore, 0.0, 1.0)))
	AudioServer.set_bus_mute(i, valore <= 0.001)


func carica_impostazioni(percorso: String) -> void:
	var f: ConfigFile = ConfigFile.new()
	if f.load(percorso) != OK:
		return
	for nome: String in BASE_DB:
		imposta_volume(nome, float(f.get_value("volume", nome, 1.0)))


func salva_impostazioni(percorso: String, volumi: Dictionary) -> void:
	var f: ConfigFile = ConfigFile.new()
	for nome: String in volumi:
		f.set_value("volume", nome, volumi[nome])
		imposta_volume(nome, float(volumi[nome]))
	f.save(percorso)


# ---------------------------------------------------------------- suoni e lettori

func _carica_suoni() -> void:
	var anelli: Array[String] = ["merlin_basso", "merlin_alto", "radiale_basso", "radiale_alto", "quadrimotore",
			"cabina", "fruscio", "tono440", "tono8k"]
	for nome: String in ["mg0", "mg1", "mg2", "mg3", "mg4", "mg5", "mg6", "mg7", "mg_coda", "boato0", "boato1", "boato2",
			"flak0", "flak1", "metallo", "acqua", "voce0", "voce1", "squelch", "clic"] + anelli:
		var s: AudioStreamWAV = load("res://suoni/%s.wav" % nome) as AudioStreamWAV
		if nome in anelli:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_end = int(round(s.get_length() * s.mix_rate))
		suoni[nome] = s


func _lettore(bus: String, s: AudioStream = null) -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.bus = bus
	p.stream = s
	add_child(p)
	return p


func _crea_lettori() -> void:
	for i: int in 2:
		_proprio.append(_lettore("Motori"))
	_proprio.append(_lettore("Ambiente", suoni["cabina"]))
	var poli: AudioStreamPolyphonic = AudioStreamPolyphonic.new()
	poli.polyphony = COLPI_INSIEME if rompi != "taglio" else 1
	_armi = _lettore("Armi", poli)
	_radio = _lettore("Radio")
	_fruscio = _lettore("Radio", suoni["fruscio"])
	_ui = _lettore("Interfaccia", suoni["clic"])
	var quante: int = tetto - RISERVATE if rompi != "tetto" else 200
	for i: int in quante:
		var p: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.max_db = 0.0
		add_child(p)
		_pozzo.append(p)
	_crea_musica()


func _crea_musica() -> void:
	var m: AudioStreamInteractive = AudioStreamInteractive.new()
	m.clip_count = BRANI.size()
	for i: int in BRANI.size():
		var s: AudioStreamOggVorbis = load("res://suoni/%s.ogg" % BRANI[i]) as AudioStreamOggVorbis
		s.loop = true
		s.bpm = BPM[i]
		s.beat_count = 32
		s.bar_beats = 4
		m.set_clip_name(i, StringName(BRANI[i]))
		m.set_clip_stream(i, s)
	var quando: AudioStreamInteractive.TransitionFromTime = AudioStreamInteractive.TRANSITION_FROM_TIME_NEXT_BAR
	if rompi == "musica":
		quando = AudioStreamInteractive.TRANSITION_FROM_TIME_IMMEDIATE
	m.add_transition(AudioStreamInteractive.CLIP_ANY, AudioStreamInteractive.CLIP_ANY, quando,
			AudioStreamInteractive.TRANSITION_TO_TIME_START, AudioStreamInteractive.FADE_CROSS, 1.0)
	_musica = _lettore("Musica", m)


# ---------------------------------------------------------------- voci nel mondo: tetto e priorità

## quanto vale tenere accesa una voce: la priorità conta, a parità vince la più vicina
func _punteggio(priorita: int, distanza: float) -> float:
	return float(priorita) - minf(distanza, 3000.0) / 100.0


func _chi_ascolta() -> Vector3:
	var c: Camera3D = get_viewport().get_camera_3d()
	return c.global_position if c != null else Vector3.ZERO


## una voce libera del pozzo; se sono tutte prese ruba la meno importante, oppure rinuncia (null)
func _prendi_voce(priorita: int, distanza: float) -> AudioStreamPlayer3D:
	var nuovo: float = _punteggio(priorita, distanza)
	var peggiore: AudioStreamPlayer3D = null
	var minimo: float = INF
	for p: AudioStreamPlayer3D in _pozzo:
		if not p.playing and not p.has_meta("aereo"):
			p.set_meta("punti", nuovo)
			return p
		if float(p.get_meta("punti", 0.0)) < minimo:
			minimo = float(p.get_meta("punti", 0.0))
			peggiore = p
	if peggiore == null or nuovo <= minimo:
		if priorita != PRIORITA_MOTORE:   # gli aerei lontani ci riprovano a ogni fotogramma: non si contano
			voci_rifiutate += 1
		return null
	voci_rubate += 1
	if peggiore.has_meta("aereo"):
		_togli_voci(peggiore.get_meta("aereo") as Aereo)
	peggiore.stop()
	peggiore.set_meta("punti", nuovo)
	return peggiore


func _suona_3d(s: AudioStream, dove: Vector3, bus: String, priorita: int, ref: float, db: float, tono: float) -> AudioStreamPlayer3D:
	var d: float = dove.distance_to(_chi_ascolta())
	var p: AudioStreamPlayer3D = _prendi_voce(priorita, d)
	if p == null:
		return null
	p.stream = s
	p.bus = bus
	p.unit_size = ref
	p.volume_db = db
	p.pitch_scale = tono
	p.position = dove
	_aria(p, d)
	p.play()
	return p


## l'aria si mangia gli acuti: stessa curva del gioco (audio/gioco.js, filtroAria)
func _aria(p: AudioStreamPlayer3D, d: float) -> void:
	p.attenuation_filter_cutoff_hz = 650.0 + 15000.0 * exp(-d / 700.0)
	p.attenuation_filter_db = -36.0 if rompi != "aria" else 0.0


## un fatto nel mondo: si sente quando il suono ci arriva. tipo: esplosione, flak, sparo_nemico, metallo, acqua
func evento(tipo: String, dove: Vector3) -> void:
	var ritardo: float = dove.distance_to(_chi_ascolta()) / SUONO if rompi != "ritardo" else 0.0
	_coda_eventi.append({"tipo": tipo, "dove": dove, "quando": _orologio + ritardo})


func _fai_evento(tipo: String, dove: Vector3) -> void:
	var tono: float = _caso.randf_range(0.94, 1.06)
	match tipo:
		"esplosione":
			_suona_3d(suoni["boato%d" % _caso.randi_range(0, 2)], dove, "Esplosioni", PRIORITA_ESPLOSIONE, 300.0, 3.0, tono)
		"prova_esplosione":   # sempre lo stesso campione e tono: serve a misurare il ritardo
			_suona_3d(suoni["boato0"], dove, "Esplosioni", PRIORITA_ESPLOSIONE, 160.0, 0.0, 1.0)
		"flak":
			_suona_3d(suoni["flak%d" % _caso.randi_range(0, 1)], dove, "Esplosioni", PRIORITA_ESPLOSIONE, 120.0, 0.0, tono)
		"sparo_nemico":
			_suona_3d(suoni["mg%d" % _caso.randi_range(0, 7)], dove, "Armi", PRIORITA_NEMICO, 45.0, 0.0, 1.18 * tono)
		"metallo":
			_suona_3d(suoni["metallo"], dove, "Armi", PRIORITA_IMPATTO, 25.0, -3.0, tono)
		"acqua":
			_suona_3d(suoni["acqua"], dove, "Esplosioni", PRIORITA_IMPATTO, 60.0, -3.0, tono)


# ---------------------------------------------------------------- motori

func crea_aereo(tipo: String, dove: Vector3, regime: float = 0.6) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = tipo
	a.posizione = dove
	a.regime = regime
	aerei.append(a)
	return a


func togli_aereo(a: Aereo) -> void:
	_togli_voci(a)
	a.vivo = false
	aerei.erase(a)


func _togli_voci(a: Aereo) -> void:
	for p: AudioStreamPlayer3D in a.voci:
		p.stop()
		p.remove_meta("aereo")
		p.set_meta("punti", -INF)
	a.voci.clear()


## il motore del proprio aereo (non posizionale). tipo "" = spento
func motore_proprio(tipo: String, regime: float) -> void:
	_proprio_regime = clampf(regime, 0.0, 1.0)
	if tipo == _proprio_tipo:
		return
	_proprio_tipo = tipo
	for i: int in 2:
		_proprio[i].stop()
		if tipo != "":
			_proprio[i].stream = suoni[MOTORI[tipo]["basso" if i == 0 else "alto"]]


func visuale_cabina(dentro: bool) -> void:
	cabina = dentro and rompi != "cabina"
	for nome: String in ["Motori", "Esplosioni", "Ambiente"]:
		AudioServer.set_bus_effect_enabled(_bus(nome), 0, cabina)
	if cabina and not _proprio[2].playing:
		_proprio[2].play()
	elif not cabina:
		_proprio[2].stop()


## i due strati si incrociano a potenza costante col regime; il tono li accompagna
func _strati(tipo: String, regime: float) -> Array[Vector2]:
	var r: float = regime if rompi != "regime" else 0.3
	var m: float = smoothstep(0.2, 0.85, r)
	var dati: Dictionary = MOTORI[tipo]
	var tb: Vector2 = dati["tono_b"]
	var ta: Vector2 = dati["tono_a"]
	var t: float = 0.5 if senza_intonazione else r
	var spinta: float = lerpf(-5.0, 1.0, r)
	return [Vector2(cos(m * PI / 2.0), lerpf(tb.x, tb.y, t)) * Vector2(db_to_linear(spinta), 1.0),
			Vector2(sin(m * PI / 2.0), lerpf(ta.x, ta.y, t)) * Vector2(db_to_linear(spinta), 1.0)]


func _aggiorna_motore_proprio() -> void:
	if _proprio_tipo == "":
		return
	var strati: Array[Vector2] = _strati(_proprio_tipo, _proprio_regime)
	for i: int in 2:
		var p: AudioStreamPlayer = _proprio[i]
		p.volume_db = linear_to_db(maxf(strati[i].x, 0.0001)) + (1.5 if cabina else 0.0)
		p.pitch_scale = strati[i].y
		if not p.playing:
			p.play()


func _aggiorna_aerei(dt: float) -> void:
	var qui: Vector3 = _chi_ascolta()
	# prima i più vicini: avranno le voci
	aerei.sort_custom(func(a: Aereo, b: Aereo) -> bool: return a.posizione.distance_squared_to(qui) < b.posizione.distance_squared_to(qui))
	var con_voce: int = 0
	var massimo: int = 5 if tetto == TETTO_TELEFONO else 12
	if rompi == "tetto":
		massimo = 1000
	for a: Aereo in aerei:
		var d: float = a.posizione.distance_to(qui)
		if a.distanza_prima >= 0.0 and dt > 0.0:
			var avvicina: float = (d - a.distanza_prima) / dt   # positivo = si allontana
			a.doppler = clampf(SUONO / (SUONO + avvicina), 0.6, 1.7) if rompi != "doppler" else 1.0
		a.distanza_prima = d
		var vuole: bool = con_voce < massimo and d < 2500.0
		if not vuole:
			_togli_voci(a)
			continue
		con_voce += 1
		var priorita: int = PRIORITA_MOTORE_VICINO if con_voce <= 3 else PRIORITA_MOTORE
		if a.voci.is_empty():
			var quanti: int = 2 if MOTORI[a.tipo]["basso"] != MOTORI[a.tipo]["alto"] else 1
			for i: int in quanti:
				var p: AudioStreamPlayer3D = _prendi_voce(priorita, d)
				if p == null:
					break
				p.set_meta("aereo", a)
				p.stream = suoni[MOTORI[a.tipo]["basso" if i == 0 else "alto"]]
				p.bus = "Motori"
				p.unit_size = 45.0
				a.voci.append(p)
		var strati: Array[Vector2] = _strati(a.tipo, a.regime)
		for i: int in a.voci.size():
			var p: AudioStreamPlayer3D = a.voci[i]
			p.position = a.posizione
			p.volume_db = linear_to_db(maxf(strati[i].x if a.voci.size() > 1 else 1.0, 0.0001))
			p.pitch_scale = strati[i].y * a.doppler
			p.set_meta("punti", _punteggio(priorita, d))
			_aria(p, d)
			if not p.playing:
				p.play()


# ---------------------------------------------------------------- armi

## grilletto premuto: un colpo ogni `passi` passi di simulazione (5 = 12 al secondo)
func raffica_inizia(passi: int = 5) -> void:
	_passi_colpo = passi if rompi != "cadenza" else passi + 1
	_spara = true
	_prossimo_colpo = _orologio + 0.02


## grilletto lasciato: la coda che rimbomba
func raffica_ferma() -> void:
	if not _spara:
		return
	_spara = false
	_colpo(suoni["mg_coda"], maxf(_prossimo_colpo - _orologio, 0.0), -5.0, 1.0, 0.0)


func _colpo(s: AudioStream, fra: float, db: float, tono: float, silenzio_in_testa: float) -> void:
	if not _armi.playing:
		_armi.play()
	var pb: AudioStreamPlaybackPolyphonic = _armi.get_stream_playback() as AudioStreamPlaybackPolyphonic
	var da: float = maxf(silenzio_in_testa - fra * tono, 0.0) if rompi != "passo" else silenzio_in_testa
	if pb.play_stream(s, da, db, tono) != AudioStreamPlaybackPolyphonic.INVALID_ID:
		_colpi_fino.append(_orologio + (s.get_length() - da) / tono)


func _aggiorna_armi(dt: float) -> void:
	# i colpi che cadono prima del prossimo fotogramma si mandano ora, ognuno col suo anticipo
	while _spara and _prossimo_colpo < _orologio + minf(dt, ANTICIPO):
		_colpo(suoni["mg%d" % _caso.randi_range(0, 7)], maxf(_prossimo_colpo - _orologio, 0.0), _caso.randf_range(-1.5, 0.0),
				_caso.randf_range(0.97, 1.03), ANTICIPO)
		_prossimo_colpo += float(_passi_colpo) / PASSI_AL_SECONDO
	_colpi_fino = _colpi_fino.filter(func(f: float) -> bool: return f > _orologio)


# ---------------------------------------------------------------- radio, interfaccia, musica

func radio(id: String) -> void:
	_radio.stream = suoni[id]
	_radio.play()
	_fruscio.play()
	_radio_fine = _orologio + (suoni[id] as AudioStream).get_length()
	_colpo_radio()


func _colpo_radio() -> void:
	var clic: AudioStreamPlayer = _lettore("Radio", suoni["squelch"])
	clic.finished.connect(clic.queue_free)
	clic.play()


func interfaccia() -> void:
	_ui.play()


## 0 calma, 1 ingaggio, 2 asso: il cambio aspetta la battuta dopo
func musica(stato: int) -> void:
	stato = clampi(stato, 0, 2)
	if not _musica.playing:
		(_musica.stream as AudioStreamInteractive).initial_clip = stato
		_musica.play()
	elif stato != stato_musica:
		(_musica.get_stream_playback() as AudioStreamPlaybackInteractive).switch_to_clip(stato)
	stato_musica = stato


## intensità dell'azione 0..1 (la calcola il gioco): con isteresi, così non va avanti e indietro
func intensita(x: float) -> void:
	var sale: Array[float] = [0.55, 0.85]
	var scende: Array[float] = [0.4, 0.7]
	var s: int = stato_musica
	while s < 2 and x >= sale[s]:
		s += 1
	while s > 0 and x < scende[s - 1]:
		s -= 1
	musica(s)


# ---------------------------------------------------------------- ciclo

func _process(dt: float) -> void:
	_orologio += dt
	for i: int in range(_coda_eventi.size() - 1, -1, -1):
		if _coda_eventi[i]["quando"] <= _orologio + dt * 0.5:
			_fai_evento(_coda_eventi[i]["tipo"], _coda_eventi[i]["dove"])
			_coda_eventi.remove_at(i)
	_aggiorna_motore_proprio()
	_aggiorna_aerei(dt)
	_aggiorna_armi(dt)
	if _radio_fine > 0.0 and _orologio > _radio_fine:
		_radio_fine = -1.0
		_fruscio.stop()
		_colpo_radio()


## voci che stanno suonando adesso, contate sull'albero (non sul registro del direttore) più i colpi delle armi
func voci_attive() -> int:
	var n: int = _colpi_fino.size()
	for figlio: Node in get_children():
		if figlio == _armi:
			continue
		if figlio is AudioStreamPlayer and (figlio as AudioStreamPlayer).playing:
			n += 2 if figlio == _musica else 1   # la musica in dissolvenza legge due brani
		elif figlio is AudioStreamPlayer3D and (figlio as AudioStreamPlayer3D).playing:
			n += 1
	return n
