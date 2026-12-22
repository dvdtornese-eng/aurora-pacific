class_name Paracadutista
extends Node3D
## Chi si lancia da un aereo abbattuto: cade un secondo e mezzo annaspando, la calotta si apre e lo frena, poi scende a 6,5 m/s
## oscillando come un pendolo e portato dal vento, finché tocca l'acqua o la terra. È solo da vedere: la simulazione non lo sa.
##   var p: Paracadutista = Paracadutista.new()
##   palcoscenico.add_child(p); p.prepara(Mezzo.USA, evento.pos, evento.vel, profilo)
##   p.avanza(delta, vento, suolo)      a ogni fotogramma, in secondi della partita
## Il nodo sta dove sono le sue mani quando non oscilla; `position` è in coordinate della simulazione.
## La calotta ha due pezzi, «Cupola» e «Funi»: mentre si apre si allargano insieme, ma le funi restano lunghe fino alle mani.

signal arrivato(pos: Vector3)

enum Fase { CADE, APRE, SCENDE, ARRIVATO }

const MODELLI: Dictionary[int, String] = { Mezzo.USA: "res://personaggi/paracadute/usa.glb", Mezzo.GIAPPONE: "res://personaggi/paracadute/giap.glb" }
const LONTANI: Dictionary[int, String] = { Mezzo.USA: "res://personaggi/paracadute/usa_lontano.glb", Mezzo.GIAPPONE: "res://personaggi/paracadute/giap_lontano.glb" }
const CALOTTA: String = "res://personaggi/paracadute/calotta.tscn"   ## zero al centro della bocca; «Cupola» e «Funi», lunghe FUNI
const G: float = 9.80665
const SECONDI_CADE: float = 1.5
const SECONDI_APRE: float = 1.7
const V_CADUTA: float = 54.0            ## m/s, velocità limite di un uomo in caduta
const V_CALOTTA: float = 6.5            ## m/s, un uomo sotto una calotta rotonda da 7,3 m (24 piedi)
const FRENATA_MAX: float = 60.0         ## m/s²: lo strappo dell'apertura, circa 6 g
const FUNI: float = 7.0                 ## m dalle mani alla bocca della calotta
const PIEDI: float = 1.95               ## m sotto le mani
const DONDOLO_MAX: float = 0.6          ## rad
const DURA_A_TERRA: float = 5.0         ## s, dopo l'arrivo: la calotta si affloscia, poi si toglie tutto
const LONTANO_DA: float = 100.0         ## m, per profilo.mezzi_dettaglio: da qui la versione da 292 triangoli
const VISTO_FINO_A: float = 700.0       ## m: un uomo di due punti dello schermo

var fase: Fase = Fase.CADE
var vel: Vector3 = Vector3.ZERO
var aperta: float = 0.0                 ## 0 = calotta chiusa, 1 = gonfia
var tempo: float = 0.0
var dondolo: Vector2 = Vector2.ZERO     ## rad: x = verso destra della calotta (attorno a z), y = in avanti (attorno a x)

var _dondola: Vector2 = Vector2.ZERO    ## rad/s
var _nella_fase: float = 0.0
var _seme: float = 0.0
var _perno: Node3D = Node3D.new()       ## il centro della calotta: tutto quello che sta sotto oscilla attorno a lui
var _uomo: Node3D = Node3D.new()
var _calotta: Node3D = (load(CALOTTA) as PackedScene).instantiate() as Node3D
var _cupola: Node3D = _calotta.get_node(^"Cupola") as Node3D
var _funi: Node3D = _calotta.get_node(^"Funi") as Node3D
var _ossa: Skeleton3D
var _osso: Dictionary[StringName, int] = {}
var _capriola: Vector3 = Vector3.ZERO   ## come gira cadendo, rad/s


func prepara(squadra: int, pos: Vector3, v: Vector3, profilo: ProfiloGrafico) -> void:
	position = pos
	vel = v
	_seme = fposmod(pos.x * 0.713 + pos.z * 0.377 + pos.y * 0.139, 97.0)
	_capriola = Vector3(1.9, 0.7, -1.1) * (0.6 + 0.8 * _sorte(1.0))
	rotation.y = atan2(-v.x, -v.z)
	add_child(_perno)
	_perno.add_child(_uomo)
	var cambio: float = maxf(35.0, LONTANO_DA * profilo.mezzi_dettaglio)
	_ossa = _monta(MODELLI[squadra], 0.0, cambio).find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for i: int in _ossa.get_bone_count():
		_osso[StringName(_ossa.get_bone_name(i))] = i
	_monta(LONTANI[squadra], cambio, VISTO_FINO_A)
	_perno.add_child(_calotta)
	_mostra()


func _monta(via: String, da: float, a: float) -> Node3D:
	var n: Node3D = (load(via) as PackedScene).instantiate() as Node3D
	_uomo.add_child(n)
	for m: Node in n.find_children("*", "MeshInstance3D", true, false):
		var g: MeshInstance3D = m as MeshInstance3D
		g.visibility_range_begin = da
		g.visibility_range_end = a
		if da > 0.0:                    # un uomo appeso in aria non fa ombra su niente: un disegno in meno
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.custom_aabb = AABB(Vector3(-1.1, -2.1, -1.1), Vector3(2.2, 2.7, 2.2))
	return n


## `vento` in m/s; `suolo` = quota del mare o della terra sotto di lui
func avanza(delta: float, vento: Vector3, suolo: float) -> void:
	if delta <= 0.0:
		return
	var passi: int = clampi(ceili(delta * 60.0), 1, 30)
	for i: int in passi:
		_passo(delta / passi, vento, suolo)
	_mostra()


func finito() -> bool:
	return fase == Fase.ARRIVATO and _nella_fase > DURA_A_TERRA


func _passo(dt: float, vento: Vector3, suolo: float) -> void:
	tempo += dt
	_nella_fase += dt
	match fase:
		Fase.CADE:
			if _nella_fase >= SECONDI_CADE:
				_vai(Fase.APRE)
		Fase.APRE:
			# prima si sfila allungata e poi si gonfia di colpo
			aperta = pow(clampf(_nella_fase / SECONDI_APRE, 0.0, 1.0), 2.2)
			if _nella_fase >= SECONDI_APRE:
				_vai(Fase.SCENDE)
		Fase.ARRIVATO:
			return
	var aria: Vector3 = vel - vento
	var limite: float = 1.0 / sqrt(lerpf(1.0 / (V_CADUTA * V_CADUTA), 1.0 / (V_CALOTTA * V_CALOTTA), aperta))
	var frena: float = minf(G * aria.length_squared() / (limite * limite), FRENATA_MAX)
	var acc: Vector3 = Vector3.DOWN * G - aria.normalized() * frena
	vel += acc * dt
	position += vel * dt
	# il pendolo: se la calotta rallenta l'uomo tira dritto e le passa davanti; poi il vento gli dà una spinta ogni tanto
	var qui: Basis = Basis(Vector3.UP, rotation.y)
	var spinta: Vector3 = (qui.inverse() * acc).limit_length(12.0) * aperta
	var folata: Vector2 = Vector2(sin((tempo + _seme) * 0.83) + sin((tempo + _seme) * 0.31), cos((tempo + _seme) * 0.67)) * 0.55 * aperta
	var richiamo: float = G / (FUNI + 1.0)
	var tira: Vector2 = Vector2(-spinta.x, spinta.z) * 0.35 + folata
	_dondola += (tira / FUNI - dondolo * richiamo - _dondola * 0.22) * dt
	dondolo = (dondolo + _dondola * dt).limit_length(DONDOLO_MAX)
	rotation.y += sin((tempo + _seme) * 0.21) * 0.12 * aperta * dt
	if position.y - PIEDI <= suolo:
		position.y = suolo + PIEDI
		vel = Vector3.ZERO
		_vai(Fase.ARRIVATO)
		arrivato.emit(Vector3(position.x, suolo, position.z))


func _vai(f: Fase) -> void:
	fase = f
	_nella_fase = 0.0
	if f == Fase.SCENDE:
		aperta = 1.0


## mette ossa, pendolo e calotta dove dice il conto
func _mostra() -> void:
	var su: float = FUNI * smoothstep(0.0, 0.35, aperta)
	_perno.position.y = su
	_uomo.position.y = -su
	_perno.rotation = Vector3(dondolo.y, 0.0, dondolo.x)
	# cadendo fa le capriole; quando le funi si tendono lo raddrizzano
	var dritto: float = smoothstep(0.02, 0.4, aperta)
	var caduta: Quaternion = Quaternion.from_euler(_capriola * minf(tempo, SECONDI_CADE + SECONDI_APRE) + Vector3(0.9, 0.0, 0.3))
	_uomo.quaternion = caduta.slerp(Quaternion.IDENTITY, dritto)
	if fase == Fase.ARRIVATO:
		_uomo.visible = false          # va sotto o si butta a terra: il tuffo lo fanno gli effetti
	_muovi(1.0 - dritto)
	_calotta.visible = aperta > 0.0
	var respira: float = 1.0 + 0.025 * sin(tempo * 2.7 + _seme) * aperta
	var larga: float = lerpf(0.1, 1.0, aperta) * respira
	var alta: float = lerpf(1.35, 1.0, aperta) / respira
	var tese: float = su                # le funi vanno sempre dall'orlo alle mani, anche mentre si sfilano
	if fase == Fase.ARRIVATO:           # la calotta si posa sull'acqua dove lui è sparito
		var giu: float = clampf(_nella_fase / DURA_A_TERRA, 0.0, 1.0)
		alta *= 1.0 - 0.93 * smoothstep(0.0, 0.8, giu)
		_perno.position.y = lerpf(FUNI, 0.1 - PIEDI, smoothstep(0.0, 0.7, giu))
		tese = _perno.position.y + PIEDI * smoothstep(0.0, 0.2, giu)
	_cupola.scale = Vector3(larga, alta, larga)
	_funi.scale = Vector3(larga, maxf(tese / FUNI, 0.01), larga)


## `panico` 1 = in caduta, braccia e gambe larghe che annaspano; 0 = appeso, mani sulle bretelle e gambe che dondolano
func _muovi(panico: float) -> void:
	var t: float = tempo * 7.0 + _seme
	for l: String in ["Dx", "Sx"]:
		var verso: float = 1.0 if l == "Dx" else -1.0      # il braccio destro scende girando verso destra
		var f: float = t + (0.0 if l == "Dx" else 2.1)
		var appeso: float = 1.0 - panico
		_piega(StringName("Braccio" + l), Vector3(0.35 * sin(f), 0.0, -verso * (1.15 + 0.3 * sin(f * 0.8))) * panico)
		_piega(StringName("Avambraccio" + l), Vector3(0.0, 0.0, -verso * (0.5 + 0.25 * cos(f))) * panico)
		var penzola: float = -_dondola.y * 0.5 + 0.06 * sin((tempo + _seme) * 1.3 + verso)
		_piega(StringName("Coscia" + l), Vector3(0.45 + 0.4 * sin(f * 0.7), 0.0, verso * 0.25) * panico + Vector3(penzola, 0.0, _dondola.x * 0.35) * appeso)
		_piega(StringName("Gamba" + l), Vector3(-0.5 - 0.35 * cos(f * 0.7), 0.0, 0.0) * panico + Vector3(penzola * 0.8 - 0.05, 0.0, 0.0) * appeso)
	var guarda: float = sin((tempo + _seme) * 0.37) * sin((tempo + _seme) * 0.9)
	_piega(&"Testa", Vector3(-0.12, guarda * 0.8, 0.0) * (1.0 - panico) + Vector3(0.3, 0.0, 0.0) * panico)


func _piega(osso: StringName, angoli: Vector3) -> void:
	_ossa.set_bone_pose_rotation(_osso[osso], Basis.from_euler(angoli, EULER_ORDER_YXZ).get_rotation_quaternion())


## dove sta un osso adesso, in coordinate del nodo (per camere e prove)
func posto(osso: StringName) -> Vector3:
	var t: Transform3D = _ossa.get_bone_global_pose(_osso[osso])
	var n: Node3D = _ossa
	while n != self:
		t = n.transform * t
		n = n.get_parent() as Node3D
	return t.origin


func _sorte(n: float) -> float:
	return fposmod(sin((n + _seme) * 127.1 + 311.7) * 43758.5453, 1.0)
