class_name BusAudio
extends RefCounted
## I bus dell'audio, coi nomi dei contratti: creati se mancano, volumi dalle Impostazioni, limitatore sul Master.
## Tutto statico: lo usano il direttore in volo e i clic dei menu, senza autoload.

const NOMI: Array[StringName] = [&"Master", &"Musica", &"Motori", &"Armi", &"Effetti", &"Ambiente", &"Voci", &"Interfaccia"]
const VOLUME: Dictionary[StringName, String] = {
	&"Master": "audio/generale", &"Musica": "audio/musica", &"Voci": "audio/voci", &"Motori": "audio/effetti",
	&"Armi": "audio/effetti", &"Effetti": "audio/effetti", &"Ambiente": "audio/effetti", &"Interfaccia": "audio/effetti",
}
const MONDO: Array[StringName] = [&"Musica", &"Motori", &"Armi", &"Effetti", &"Ambiente"]  ## si abbassa quando parlano le Voci
const DAL_TETTUCCIO: Dictionary[StringName, float] = {&"Armi": 5000.0, &"Effetti": 3500.0, &"Ambiente": 1800.0}  ## Hz
const SOFFITTO_DB: float = -1.6

## sul web serve la riproduzione «Stream»: con «Sample», che è il suo predefinito, gli effetti dei bus non ci sono
static var web: bool = OS.has_feature("web")


static func prepara() -> void:
	for nome: StringName in NOMI:
		if AudioServer.get_bus_index(nome) < 0:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, &"Master")
	if effetto(&"Master", "limite") == null:
		var lim: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		lim.ceiling_db = SOFFITTO_DB
		_metti(&"Master", lim, "limite", true)
	for nome: StringName in MONDO:
		if effetto(nome, "abbassa") == null:
			_metti(nome, AudioEffectAmplify.new(), "abbassa", true)
	for nome: StringName in DAL_TETTUCCIO:
		if effetto(nome, "tettuccio") == null:
			var f: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
			f.cutoff_hz = DAL_TETTUCCIO[nome]
			_metti(nome, f, "tettuccio", false)
	_prepara_radio()
	if not Impostazioni.cambiata.is_connected(_cambiata):
		Impostazioni.cambiata.connect(_cambiata)
	volumi()


## il filtro della radio del 1942 sul bus Voci: la banda stretta. La saturazione resta montata ma spenta: l'OVERDRIVE di Godot ignora
## `drive` e distorceva forte le voci (Davide, 22/12: voci senza distorsione)
static func _prepara_radio() -> void:
	if effetto(&"Voci", "radio_alti") != null:
		return
	var alto: AudioEffectHighPassFilter = AudioEffectHighPassFilter.new()
	alto.cutoff_hz = 420.0   # la banda vera la mette banda(), secondo chi parla
	alto.db = AudioEffectFilter.FILTER_12DB
	var sporco: AudioEffectDistortion = AudioEffectDistortion.new()
	sporco.mode = AudioEffectDistortion.MODE_OVERDRIVE
	sporco.drive = 0.22
	sporco.post_gain = -1.0
	var basso: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	basso.cutoff_hz = 2800.0
	basso.db = AudioEffectFilter.FILTER_18DB
	_metti(&"Voci", alto, "radio_alti", false)
	_metti(&"Voci", sporco, "radio_sporco", false)
	_metti(&"Voci", basso, "radio_bassi", false)


static func _metti(bus: StringName, e: AudioEffect, nome: String, acceso: bool) -> void:
	var i: int = AudioServer.get_bus_index(bus)
	e.resource_name = "aurora_" + nome
	AudioServer.add_bus_effect(i, e)
	AudioServer.set_bus_effect_enabled(i, AudioServer.get_bus_effect_count(i) - 1, acceso)


static func _posto(bus: StringName, nome: String) -> int:
	var i: int = AudioServer.get_bus_index(bus)
	for k: int in (AudioServer.get_bus_effect_count(i) if i >= 0 else 0):
		if AudioServer.get_bus_effect(i, k).resource_name == "aurora_" + nome:
			return k
	return -1


static func effetto(bus: StringName, nome: String) -> AudioEffect:
	var k: int = _posto(bus, nome)
	return AudioServer.get_bus_effect(AudioServer.get_bus_index(bus), k) if k >= 0 else null


static func acceso(bus: StringName, nome: String) -> bool:
	var k: int = _posto(bus, nome)
	return k >= 0 and AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(bus), k)


static func accendi(bus: StringName, nome: String, si: bool) -> void:
	var k: int = _posto(bus, nome)
	if k >= 0:
		AudioServer.set_bus_effect_enabled(AudioServer.get_bus_index(bus), k, si)


static func radio(si: bool) -> void:
	for nome: String in ["radio_alti", "radio_bassi"]:
		accendi(&"Voci", nome, si)


## la banda del canale radio, secondo chi parla
static func banda(alti_hz: float, bassi_hz: float, sporco: float) -> void:
	(effetto(&"Voci", "radio_alti") as AudioEffectHighPassFilter).cutoff_hz = alti_hz
	(effetto(&"Voci", "radio_bassi") as AudioEffectLowPassFilter).cutoff_hz = bassi_hz
	(effetto(&"Voci", "radio_sporco") as AudioEffectDistortion).drive = sporco


static func tettuccio(dentro: bool) -> void:
	for bus: StringName in DAL_TETTUCCIO:
		accendi(bus, "tettuccio", dentro)


## abbassa di `db` (negativo) i bus del mondo; musica e motori hanno il loro valore a parte (sopra 0 = come il mondo)
## `botta_db` si aggiunge solo ad armi e motori: il buco di un attimo in cui passa la conferma di un colpo
static func abbassa(db: float, musica_db: float, motori_db: float = 1.0, botta_db: float = 0.0) -> void:
	for bus: StringName in MONDO:
		var a: AudioEffectAmplify = effetto(bus, "abbassa") as AudioEffectAmplify
		if a != null:
			a.volume_db = musica_db if bus == &"Musica" else motori_db if bus == &"Motori" and motori_db <= 0.0 else db
			if bus == &"Armi" or bus == &"Motori":
				a.volume_db += botta_db


static func volumi() -> void:
	for nome: StringName in NOMI:
		var i: int = AudioServer.get_bus_index(nome)
		var v: float = clampf(float(Impostazioni.leggi(VOLUME[nome])), 0.0, 1.0)
		# generale vale solo sul Master; gli altri bus passano tutti di lì
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


static func _cambiata(gruppo: StringName, _chiave: StringName) -> void:
	if gruppo == &"audio":
		volumi()


## ogni lettore del gioco passa di qui
static func adatta(lettore: Node) -> void:
	if web:
		lettore.set(&"playback_type", AudioServer.PLAYBACK_TYPE_STREAM)
