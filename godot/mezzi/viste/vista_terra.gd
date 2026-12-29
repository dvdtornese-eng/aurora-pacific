class_name VistaTerra
extends VistaMezzo
## Ciò che sta a terra: edifici, batterie, veicoli. Il modello sta in mezzi/edifici/ o in mezzi/terra/, dove c'è.
## Un edificio che può cadere ha nella sua scena un nodo Rovina: finché regge è nascosto, quando la simulazione lo dà per perso
## (`vivo` falso) prende il posto di tutto il resto. Fuoco e fumo li mettono gli effetti, qui si cambia solo la forma.

const ROVINA: NodePath = ^"Rovina"

var _in_piedi: bool = true
var _modello: Node3D


func categoria() -> StringName:
	var cat: StringName = cartella(mezzo.tipo)
	return cat if cat != &"" else &"edificio"


## in quale cartella sta il modello; «» se manca, e non c'è nemmeno chi ne faccia le veci
static func cartella(tipo: StringName) -> StringName:
	for cat: StringName in [&"edificio", &"terra"]:
		if SchedaMezzo.di(tipo, cat) != null:
			return cat
	return &""


func _montato() -> void:
	_modello = get_child(0) as Node3D if get_child_count() > 0 else null
	if _modello != null and mezzo is Installazione:
		_modello.scale = Vector3.ONE * (mezzo as Installazione).grandezza
	_in_piedi = mezzo.vivo
	_mostra()


func passo_fatto() -> void:
	super.passo_fatto()
	if mezzo.vivo != _in_piedi:
		_in_piedi = mezzo.vivo
		_mostra()


func _mostra() -> void:
	if _modello == null or not _modello.has_node(ROVINA):
		return
	for n: Node in _modello.get_children():
		if n is Node3D:
			(n as Node3D).visible = (n.name == String(ROVINA)) != _in_piedi
