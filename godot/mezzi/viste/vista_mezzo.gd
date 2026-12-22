class_name VistaMezzo
extends Node3D
## Un mezzo della simulazione visto in scena. Legge lo stato e lo disegna morbido fra un passo e l'altro (gli schermi vanno a
## 60 o 120, la simulazione sempre a 60). Non scrive mai nella simulazione. Sta sotto il Palcoscenico: qui dentro la posizione è
## quella della simulazione, lo spostamento dell'origine lo fa il Palcoscenico.

var mezzo: Mezzo
var scheda: SchedaMezzo
var profilo: ProfiloGrafico
var _pos_a: Vector3
var _pos_b: Vector3
var _ass_a: Quaternion
var _ass_b: Quaternion


func prepara(m: Mezzo, p: ProfiloGrafico) -> void:
	mezzo = m
	profilo = p
	name = "%s_%d" % [m.tipo, m.id]
	scheda = SchedaMezzo.di(m.tipo, categoria())
	if scheda != null and ResourceLoader.exists(scheda.scena):
		add_child((load(scheda.scena) as PackedScene).instantiate())
	else:
		push_warning("manca il modello di «%s»" % m.tipo)
	_pos_a = m.pos
	_pos_b = m.pos
	_ass_a = m.assetto
	_ass_b = m.assetto
	_montato()


func categoria() -> StringName:
	return &"terra"


## agganci per le viste particolari
func _montato() -> void:
	pass


func _anima(_delta: float) -> void:
	pass


## dopo ogni passo della simulazione
func passo_fatto() -> void:
	_pos_a = _pos_b
	_ass_a = _ass_b
	_pos_b = mezzo.pos
	_ass_b = mezzo.assetto


## una volta per fotogramma, prima della camera. f = quanto manca al passo dopo, 0..1
func disegna(f: float, delta: float) -> void:
	transform = Transform3D(Basis(_ass_a.slerp(_ass_b, f)), _pos_a.lerp(_pos_b, f))
	_anima(delta)
