extends Node3D
## Scenari di prova e ascolto dimostrativo. Si lancia con: -- --scenario=NOME (vedi prova.sh).

var scenario: String = "demo"
var t: float = 0.0
var durata: float = 52.0
var passi: Array[Dictionary] = []          # {t, f}: cose da fare una volta
var sempre: Array[Callable] = []           # a ogni fotogramma
var massimo_voci: int = 0
var controlli: Dictionary = {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--scenario="):
			scenario = a.get_slice("=", 1)
	var camera: Camera3D = Camera3D.new()
	add_child(camera)
	camera.make_current()
	call("_scenario_" + scenario)


func a(quando: float, f: Callable) -> void:
	passi.append({"t": quando, "f": f})


func _process(dt: float) -> void:
	t += dt
	var ora: Array[Callable] = []
	for i: int in range(passi.size() - 1, -1, -1):
		if t >= passi[i]["t"] - dt * 0.5:
			ora.push_front(passi[i]["f"])
			passi.remove_at(i)
	for f: Callable in ora:
		f.call()
	for f: Callable in sempre:
		f.call(dt)
	massimo_voci = maxi(massimo_voci, Audio.voci_attive())
	if t >= durata:
		var esito: Dictionary = {"scenario": scenario, "massimo_voci": massimo_voci, "tetto": Audio.tetto,
				"rubate": Audio.voci_rubate, "rifiutate": Audio.voci_rifiutate}
		esito.merge(controlli)
		print("ESITO ", JSON.stringify(esito))
		get_tree().quit()


## un aereo che passa davanti: x da x0 a velocità v (m/s), a distanza z
func _vola(aereo: Audio.Aereo, t0: float, x0: float, v: float, y: float, z: float) -> void:
	sempre.append(func(_dt: float) -> void:
		aereo.posizione = Vector3(x0 + v * maxf(t - t0, 0.0), y, z))


func _passaggio(tipo: String, tono: bool) -> void:
	durata = 10.0
	Audio.senza_intonazione = true
	if tono:
		Audio.suoni["quadrimotore"] = Audio.suoni["tono440"]
	var aereo: Audio.Aereo = Audio.crea_aereo(tipo, Vector3(-500, 0, -30), 0.2 if tipo == "merlin" else 0.5)
	_vola(aereo, 0.0, -500.0, 100.0, 0.0, -30.0)


func _scenario_doppler_tono() -> void:
	_passaggio("quadrimotore", true)


func _scenario_doppler_motore() -> void:
	_passaggio("merlin", false)


func _scenario_radio() -> void:
	durata = 8.0
	var mondo: AudioStreamPlayer = AudioStreamPlayer.new()
	mondo.stream = Audio.suoni["tono8k"]     # il «mondo» è un tono fuori dalla banda della radio
	mondo.bus = "Ambiente"
	add_child(mondo)
	mondo.play()
	a(2.0, func() -> void: Audio.radio("voce0"))


func _scenario_regime() -> void:
	durata = 20.0
	Audio.senza_intonazione = true           # il tono resta fermo: se il timbro cambia sono gli strati
	a(0.0, func() -> void: Audio.motore_proprio("merlin", 0.1))
	a(5.0, func() -> void: Audio.motore_proprio("merlin", 1.0))
	a(10.0, func() -> void: Audio.motore_proprio("radiale", 0.1))
	a(15.0, func() -> void: Audio.motore_proprio("radiale", 1.0))


func _scenario_cabina() -> void:
	durata = 6.0
	a(0.0, func() -> void: Audio.motore_proprio("merlin", 0.7))
	a(3.0, func() -> void: Audio.visuale_cabina(true))


func _scenario_aria() -> void:
	durata = 9.0
	a(0.5, func() -> void: Audio.evento("prova_esplosione", Vector3(0, 0, -20)))
	a(4.0, func() -> void: Audio.evento("prova_esplosione", Vector3(0, 0, -800)))


func _scenario_ritardo() -> void:
	durata = 12.0
	a(0.5, func() -> void: Audio.evento("prova_esplosione", Vector3(0, 0, -10)))
	a(5.0, func() -> void: Audio.evento("prova_esplosione", Vector3(0, 0, -1000)))


func _scenario_cadenza() -> void:
	durata = 5.0
	a(0.5, func() -> void: Audio.raffica_inizia(5))
	a(3.5, func() -> void: Audio.raffica_ferma())


func _scenario_musica() -> void:
	durata = 9.0
	a(0.5, func() -> void: Audio.musica(0))
	a(3.0, func() -> void: Audio.intensita(0.6))


## 40 aerei, 40 scoppi insieme, raffica, radio, musica: il caso peggiore
func _scenario_tetto() -> void:
	durata = 6.0
	a(0.2, func() -> void:
		Audio.motore_proprio("merlin", 1.0)
		Audio.visuale_cabina(true)
		Audio.musica(2)
		Audio.raffica_inizia(4)
		for i: int in 40:
			Audio.crea_aereo("radiale" if i % 2 == 0 else "merlin", Vector3(30.0 + i * 12.0, 5.0, -40.0 - i * 9.0), 0.8))
	a(1.0, func() -> void:
		for i: int in 40:
			Audio.evento(["esplosione", "flak", "sparo_nemico", "metallo"][i % 4], Vector3(i - 20, 2, -15 - i)))
	a(2.0, func() -> void:
		Audio.radio("voce1")
		Audio.interfaccia())
	a(4.0, func() -> void:
		var vicini: int = 0
		for aereo: Audio.Aereo in Audio.aerei.slice(0, 3):
			vicini += aereo.voci.size()
		controlli = {"voci_dei_tre_vicini": vicini})


func _scenario_demo() -> void:
	durata = 52.0
	a(0.0, func() -> void:
		Audio.musica(0)
		Audio.visuale_cabina(true))
	a(6.0, func() -> void: Audio.visuale_cabina(false))
	# il proprio motore: crociera, manetta giù (8-12), su (12-17); dal 47 il radiale che sale di giri
	sempre.append(func(_dt: float) -> void:
		var r: float = 0.45
		if t > 8.0 and t < 12.0:
			r = 0.45 - 0.35 * sin((t - 8.0) / 4.0 * PI)
		elif t >= 12.0 and t < 17.0:
			r = 0.45 + 0.55 * sin((t - 12.0) / 5.0 * PI)
		if t >= 47.0:
			Audio.motore_proprio("radiale", clampf((t - 47.0) / 3.0, 0.1, 1.0))
		else:
			Audio.motore_proprio("merlin", r))
	# passaggio radente di un radiale: il più vicino al secondo 16.5
	a(12.0, func() -> void:
		var z: Audio.Aereo = Audio.crea_aereo("radiale", Vector3(-450, 12, -28), 0.85)
		_vola(z, 12.0, -450.0, 100.0, 12.0, -28.0)
		a(21.0, func() -> void: Audio.togli_aereo(z)))
	a(18.0, func() -> void: Audio.intensita(0.65))
	a(22.0, func() -> void: Audio.raffica_inizia(5))
	a(25.5, func() -> void: Audio.raffica_ferma())
	for i: int in 4:
		a(23.0 + i * 0.35, func() -> void: Audio.evento("metallo", Vector3(8 - i * 5, 0, -60)))
	a(27.0, func() -> void: Audio.evento("esplosione", Vector3(250, 0, -900)))
	a(31.0, func() -> void: Audio.radio("voce0"))
	for i: int in 12:
		a(35.0 + i * 0.09, func() -> void: Audio.evento("sparo_nemico", Vector3(-60, 10, -80)))
	a(36.5, func() -> void: Audio.evento("flak", Vector3(60, 40, -150)))
	a(37.3, func() -> void: Audio.evento("flak", Vector3(-120, 60, -220)))
	a(38.5, func() -> void: Audio.evento("acqua", Vector3(30, -10, -50)))
	a(39.0, func() -> void: Audio.intensita(0.95))
	a(40.0, func() -> void: Audio.raffica_inizia(4))
	a(42.0, func() -> void: Audio.raffica_ferma())
	a(42.3, func() -> void: Audio.evento("esplosione", Vector3(-40, 5, -90)))
	a(43.0, func() -> void: Audio.radio("voce1"))
