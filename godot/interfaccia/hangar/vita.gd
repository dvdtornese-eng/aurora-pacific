class_name VitaHangar
extends Node3D
## La vita della sala sulla prima schermata: le riprese di regia quando nessuno tocca e gli aerei amici che passano fuori dal
## portone; qui stanno anche i suoni della scena. Non sveglia mai l'hangar: si muove solo mentre è già acceso, così a riposo
## non consuma niente. Con «meno movimento» non fa nulla.

const ATTESA: float = 8.0             ## secondi senza tocchi prima della regia
## ripresa (HangarScena.PRESE) e secondi per arrivarci: l'elica, il fianco, la cabina, poi si torna a casa
const REGIA: Array[Array] = [[&"regia1", 1.8], [&"regia2", 4.2], [&"regia3", 1.8], [&"regia4", 4.2], [&"regia5", 1.8], [&"regia6", 3.6], [&"casa", 2.2]]
const PRIMO_PASSAGGIO: float = 1.2    ## il primo mentre la camera si allontana dall'elica, all'apertura
const OGNI: Vector2 = Vector2(13.0, 19.0)
const DURATA_PASSAGGIO: float = 6.0
const LONTANO: float = 30.0           ## metri oltre il portone
const LARGO: float = 60.0             ## metri percorsi per parte
## dietro, di fianco, in alto rispetto al primo: una V larga
const FORMAZIONE: Array[Vector3] = [Vector3(0.0, 0.0, 0.0), Vector3(11.0, 7.0, -1.6), Vector3(17.0, -8.0, 1.2)]

var passo: int = -1                   ## a che punto è la regia; -1 = ferma
var passaggi: int = 0                 ## quanti passaggi finora
var stormo: Array[Node3D] = []        ## gli aerei che passano (ognuno col suo AereoHangar dentro)

var _hangar: HangarScena
var _resta: float = 0.0
var _mia: StringName
var _girata: bool = false             ## la regia si fa una volta: la prossima dopo un altro tocco
var _al_prossimo: float = PRIMO_PASSAGGIO
var _volo: float = -1.0
var _di: StringName                   ## di quale aereo è lo stormo
var _da: Vector3
var _a: Vector3
var _suono: AudioStreamPlayer = null


func _init(hangar: HangarScena) -> void:
	name = "Vita"
	_hangar = hangar


## si è sulla prima schermata, senza niente sopra e senza «meno movimento»
func _libera() -> bool:
	return MosseUI.vive() and not _hangar.vicino and _hangar.comandi_attivi and _hangar.aereo != null and _hangar.avviamento < 0.0


func avanza(dt: float, fermo: float) -> void:
	_regia(dt, fermo)
	_passaggi(dt, fermo)


func _regia(dt: float, fermo: float) -> void:
	if fermo < 0.5:
		_girata = false
	if passo >= 0:
		var toccato: bool = fermo < 0.5
		if toccato or not _libera() or _hangar.ripresa != _mia:
			passo = -1
			if _hangar.ripresa == _mia:          # nessuno l'ha mandata altrove: torna a casa
				_hangar.carrella(&"casa", 0.8)
			return
		_resta -= dt
		if _resta <= 0.0:
			_scena(passo + 1)
	elif not _girata and fermo >= ATTESA and _hangar.ripresa == &"casa" and _libera():
		_scena(0)


func _scena(n: int) -> void:
	if n >= REGIA.size():
		passo = -1
		return
	passo = n
	_girata = true
	_mia = REGIA[n][0]
	_resta = REGIA[n][1]
	_hangar.carrella(_mia, _resta)


func _passaggi(dt: float, fermo: float) -> void:
	if _volo >= 0.0:
		_vola(dt)
		return
	_al_prossimo -= dt
	if _al_prossimo > 0.0 or not MosseUI.vive() or not _hangar.comandi_attivi or _hangar.aereo == null or _hangar.vicino:
		return
	# a scena che sta per riposare non se ne fanno partire: resterebbero appesi a metà cielo
	if _hangar.leggera and fermo > HangarScena.RIPOSO - DURATA_PASSAGGIO - 1.0:
		return
	_parti()


## gli aerei amici sono quello in mostra, senza carrello: il modello è già in memoria, non si scarica niente
func _prepara_stormo() -> void:
	var id: StringName = _hangar.aereo.id
	if _di == id and not stormo.is_empty():
		return
	for n: Node3D in stormo:
		n.queue_free()
	stormo.clear()
	_di = id
	var s: SchedaMezzo = _hangar.aereo.scheda
	var scena: PackedScene = load(s.scena) as PackedScene
	for i: int in 2 if _hangar.leggera else 3:
		var perno: Node3D = Node3D.new()
		var a: AereoHangar = AereoHangar.new()
		perno.add_child(a)
		add_child(perno)
		a.prepara(s, scena, 0.0)
		a.name = "Aereo"
		a.basis = Basis(Vector3.RIGHT, -a.assetto)     # in volo non sta appoggiato sulle ruote
		for n: Node in a.find_children("*", "AnimationPlayer", true, false):
			var an: AnimationPlayer = n as AnimationPlayer
			if an.has_animation(&"carrello"):
				an.play(&"carrello")
				an.seek(0.0, true)
				an.pause()
		for n: Node in a.find_children("*", "GeometryInstance3D", true, false):
			(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		a.prepara_elica()
		perno.visible = false
		stormo.append(perno)


## attraversano il cielo dentro il portone, di traverso a dove guarda la camera, una volta da sinistra e una da destra
func _parti() -> void:
	_prepara_stormo()
	var cam: Camera3D = _hangar.camera
	var avanti: Vector3 = -cam.basis.z
	var destra: Vector3 = cam.basis.x
	avanti.y = 0.0
	destra.y = 0.0
	avanti = avanti.normalized()
	destra = destra.normalized() * (1.0 if passaggi % 2 == 0 else -1.0)
	var al_portone: float = maxf(10.0, (_hangar.sala.porta_z() - cam.position.z) / maxf(0.3, avanti.z))
	var lontano: float = al_portone + LONTANO
	var cima: float = _hangar.sala.dimensioni.y * _hangar.sala.scala * 0.78
	var alto: float = cam.position.y + maxf(2.0, cima - cam.position.y) * lontano / al_portone * 0.55
	var mezzo: Vector3 = cam.position + avanti * lontano
	mezzo.y = alto
	_da = mezzo - destra * LARGO
	_a = mezzo + destra * LARGO
	passaggi += 1
	_volo = 0.0
	_vola(0.0)


func _vola(dt: float) -> void:
	_volo += dt
	var k: float = _volo / DURATA_PASSAGGIO
	if k >= 1.0 or _hangar.aereo == null or _hangar.aereo.id != _di:
		_volo = -1.0
		_al_prossimo = randf_range(OGNI.x, OGNI.y)
		for n: Node3D in stormo:
			n.visible = false
		return
	var verso: Vector3 = (_a - _da).normalized()
	var fianco: Vector3 = verso.cross(Vector3.UP)
	for i: int in stormo.size():
		var f: Vector3 = FORMAZIONE[i]
		var n: Node3D = stormo[i]
		n.visible = true
		var dove: Vector3 = _da.lerp(_a, k) - verso * f.x + fianco * f.y + Vector3.UP * (f.z + sin(_volo * 1.7 + i * 2.1) * 0.35)
		n.transform = Transform3D(Basis(Vector3.UP, atan2(-verso.x, -verso.z)) * Basis(Vector3.BACK, sin(_volo * 1.3 + i) * 0.09), dove)
		(n.get_child(0) as AereoHangar).gira_elica(2.0 + _volo, dt)
	# il rombo arriva un attimo prima che passino nel mezzo, sale e se ne va
	if _suono == null and _volo > 1.3 and _volo < 2.0:
		_suono = suona(self, &"ui_passaggio", 0.92)
	if is_instance_valid(_suono):
		_suono.volume_db = lerpf(-24.0, TabellaSuoni.unica().scheda(&"ui_passaggio").db, sin(PI * clampf((_volo - 1.3) / 3.2, 0.0, 1.0)))
	elif _volo > 2.0:
		_suono = null


## un suono solo, che poi se ne va
static func suona(padre: Node, nome: StringName, tono: float = 1.0) -> AudioStreamPlayer:
	BusAudio.prepara()
	var s: SchedaSuono = TabellaSuoni.unica().scheda(nome)
	if s == null or not padre.is_inside_tree():
		return null
	var l: AudioStreamPlayer = AudioStreamPlayer.new()
	l.stream = s.flussi[0]
	l.bus = s.bus
	l.volume_db = s.db
	l.pitch_scale = tono
	l.autoplay = true
	BusAudio.adatta(l)
	l.finished.connect(l.queue_free)
	padre.add_child(l)
	return l


## il motore che si avvia e sale di giri: tiene `secondi`, poi si spegne piano
static func rombo(padre: Node, secondi: float, piu_db: float = 0.0) -> AudioStreamPlayer:
	BusAudio.prepara()
	var scheda: SchedaSuono = TabellaSuoni.unica().scheda(&"ui_motore")
	if scheda == null or not padre.is_inside_tree():
		return null
	var forte: float = scheda.db + piu_db
	var l: AudioStreamPlayer = AudioStreamPlayer.new()
	l.name = "Rombo"
	var s: AudioStreamOggVorbis = (scheda.flussi[0] as AudioStreamOggVorbis).duplicate() as AudioStreamOggVorbis
	s.loop = true
	l.stream = s
	l.bus = scheda.bus
	l.volume_db = -26.0
	l.pitch_scale = 0.45
	l.autoplay = true
	BusAudio.adatta(l)
	padre.add_child(l)
	var sale: float = minf(0.95, secondi * 0.5)
	var su: Tween = l.create_tween().set_parallel(true)
	su.tween_property(l, ^"pitch_scale", 1.0, sale).set_trans(Tween.TRANS_QUAD)
	su.tween_property(l, ^"volume_db", forte, sale * 0.7)
	var giu: Tween = l.create_tween()
	giu.tween_interval(secondi)
	giu.tween_property(l, ^"volume_db", -40.0, 0.8)
	giu.parallel().tween_property(l, ^"pitch_scale", 0.5, 0.8)
	giu.tween_callback(l.queue_free)
	return l
