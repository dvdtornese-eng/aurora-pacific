class_name EffettiNotte
extends Node3D
## La notte del combattimento: gli incendi si specchiano nel mare e hanno un chiarore, gli scarichi dei motori si vedono da lontano, i
## proiettori cercano chi attacca e, se lo trovano, lo illuminano. Di giorno non fa niente e non costa niente.
##   fuochi    chi ha un fuoco acceso: EffettiTerra, EffettiNavi, EffettiAerei (ognuno sa dire i suoi con `luci(l)`)
##   sparato() il giocatore ha appena sparato: finché spara, le vampe tengono accesa di arancio la sua ala
##   LuciNavi  le navi che si accendono per chi torna («illumina», `ambiente.luci`)
##   LuciPiste le piste di terra, con `ambiente.luci`
## Una luce sola e ferma, non una per colpo: a dieci lampi al secondo starebbe male chi è fotosensibile.

const BUIO: float = 0.05                 ## sotto, è giorno
const ADDOBBATE: int = 3                 ## quante volte i posti di sempre, se la flotta è illuminata a festa: restano un disegno solo
const SCARICHI_FINO_A: float = 2600.0    ## m

var luci: LuciNotte = LuciNotte.new()
var proiettori: Proiettori = Proiettori.new()
var navi: LuciNavi = LuciNavi.new()
var piste: LuciPiste = LuciPiste.new()
var lampi: LuciLampo
var fuochi: Array[Node3D] = []
var viste: Dictionary[int, VistaMezzo] = {}
var giocatore: int = -1
var _posti: int = 96
var _camera: Camera3D
var _vampa: OmniLight3D = OmniLight3D.new()
var _abbaglio: OmniLight3D = OmniLight3D.new()
var _sparato: float = -10.0
var _ora: float = 0.0


func _init() -> void:
	add_child(luci)
	for l: OmniLight3D in [_vampa, _abbaglio]:
		l.shadow_enabled = false
		l.visible = false
		l.top_level = true
		add_child(l)
	_vampa.light_color = Color(1.0, 0.55, 0.22)
	_vampa.omni_range = 6.5
	_vampa.light_specular = 0.4
	_abbaglio.light_color = Color(0.80, 0.90, 1.0)
	_abbaglio.omni_range = 34.0
	_abbaglio.omni_attenuation = 0.6
	_abbaglio.light_specular = 0.6


func imposta_profilo(p: ProfiloGrafico) -> void:
	var telefono: bool = p.leggero()
	_posti = 64 if telefono else 128
	luci.imposta_posti(_posti * (ADDOBBATE if navi.filo > 0 else 1))
	proiettori.massimo = 2 if telefono else 4


## che cosa si accende in questa partita
func prepara(p: Partita) -> void:
	navi.prepara(p)
	piste.prepara(p)
	var servono: int = _posti * (ADDOBBATE if navi.filo > 0 else 1)
	if luci.posti != servono:
		luci.imposta_posti(servono)


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func svuota() -> void:
	proiettori.svuota()
	navi.svuota()
	piste.piste.clear()
	luci.comincia()
	luci.finisci()
	_sparato = -10.0
	_vampa.visible = false
	_abbaglio.visible = false


func sparato() -> void:
	_sparato = Mondo.tempo


func fotogramma() -> void:
	luci.comincia()
	var dt: float = clampf(Mondo.tempo - _ora, 0.0, 0.1)
	_ora = Mondo.tempo
	_vampa.visible = false
	_abbaglio.visible = false
	if Mondo.buio() > BUIO and _camera != null and _camera.is_inside_tree():
		var occhio: Vector3 = Mondo.in_simulazione(_camera.global_position)
		_fasci(occhio)
		piste.fotogramma(occhio, luci)
		navi.fotogramma(viste, occhio, luci)
		for f: Node3D in fuochi:
			f.call(&"luci", luci)
		lampi.riflessi(luci)
		_scarichi(occhio)
		_vampe(dt)
	luci.finisci()


func _fasci(occhio: Vector3) -> void:
	proiettori.fotogramma(viste, occhio)
	for f: Proiettori.Fascio in proiettori.fasci.values():
		luci.fascio(f.pos, f.verso * Proiettori.LUNGO, Proiettori.LARGO, Proiettori.CHIARO * f.forza)
		# la lampada: un punto tenue; puntata verso chi guarda si allarga appena, senza velare lo schermo
		var a_me: Vector3 = occhio - f.pos
		var dritto: float = pow(maxf(f.verso.dot(a_me.normalized()), 0.0), 400.0)
		luci.alone(f.pos, 4.0 + minf(a_me.length() * 0.012, 16.0) * dritto, (0.4 + 0.2 * dritto) * f.forza, LuciNotte.LAMPADA)
		if f.preso and f.preda == giocatore and viste.has(giocatore):
			_abbaglio.visible = LuciLampo.vere
			_abbaglio.light_energy = 0.6 * f.forza * Mondo.buio()
			_abbaglio.global_position = Mondo.in_scena(viste[giocatore].mezzo.pos - f.verso * 13.0)


## le fiammelle dei motori: di notte un aereo buio si trova così
func _scarichi(occhio: Vector3) -> void:
	for chi: int in viste:
		var v: VistaMezzo = viste[chi]
		if not (v.mezzo is Aereo) or not v.mezzo.vivo or v.scheda == null or v.mezzo.pos.distance_to(occhio) > SCARICHI_FINO_A:
			continue
		var t: Transform3D = v.global_transform
		for i: int in mini((v.scheda.punti.get(&"scarichi", []) as Array).size(), 4):
			var da: Vector3 = Mondo.in_simulazione(t * v.scheda.punto(&"scarichi", i))
			luci.scarico(da, t.basis.z * 0.85, 0.11, 1.5)


func _vampe(dt: float) -> void:
	var accesa: bool = Mondo.tempo - _sparato < 0.14 and Mondo.tempo >= _sparato
	_vampa.light_energy = move_toward(_vampa.light_energy, 1.5 if accesa else 0.0, dt * (24.0 if accesa else 9.0))
	if _vampa.light_energy > 0.02 and viste.has(giocatore) and viste[giocatore].scheda != null:      # un aereo senza modello non ha canne
		_vampa.visible = LuciLampo.vere
		_vampa.global_position = viste[giocatore].global_transform * (viste[giocatore].scheda.punto(&"bocche") * Vector3(0.0, 1.0, 1.0) + Vector3(0.0, 1.0, 0.3))
