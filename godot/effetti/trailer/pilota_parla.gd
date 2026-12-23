extends Node3D
## Il pilota del primo piano che parla. Quello in cabina non ha la bocca che si muove: al suo posto siede il pilota dei briefing
## (stesso personaggio, con le forme della bocca), che gira la testa come lui e dice una sua frase già registrata.
## Tutto dipende solo dall'istante della ripresa, così il filmato viene sempre uguale.

const SCENA := "res://personaggi/pilota-usa/pilota-usa.tscn"
const GIRATO := Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1))   # il busto guarda +Z, chi vola -Z

var da: float = 0.0                        ## s dall'inizio della ripresa: quando apre bocca
var _cabina: PilotaInCabina
var _busto: Personaggio
var _battuta: Battuta
var _frase: int = 0


static func siedi(cabina: PilotaInCabina, battuta: StringName, frase: int, quando: float) -> Node3D:
	var n: Node3D = load("res://effetti/trailer/pilota_parla.gd").new()
	n.da = quando
	n._cabina = cabina
	n._frase = frase
	n._battuta = Battuta.carica(battuta)
	n._busto = (load(SCENA) as PackedScene).instantiate()
	n.add_child(n._busto)
	cabina.get_parent().add_child(n)
	n._busto.set_process(false)
	cabina.visible = false
	return n


## quanto dura la frase detta
func lunga() -> float:
	var fine: float = _battuta.frasi[_frase + 1] if _frase + 1 < _battuta.frasi.size() else _battuta.durata
	return fine - _battuta.frasi[_frase]


func aggiorna(t: float) -> void:
	transform = _cabina.transform
	_busto.transform = Transform3D(GIRATO, -(GIRATO * _busto.fra_gli_occhi))
	# la testa gira quanto quella del pilota in cabina
	var sk: Skeleton3D = _cabina._ossa
	var lui: int = _cabina._osso[&"Testa"]
	var giro: Basis = (sk.get_bone_global_pose(lui).basis * sk.get_bone_global_rest(lui).basis.inverse()).orthonormalized()
	var mio: Skeleton3D = _busto._ossa
	var testa: int = _busto._testa
	var riposo: Transform3D = mio.get_bone_global_rest(testa)
	var posa: Transform3D = mio.get_bone_global_pose(testa)
	mio.set_bone_global_pose(testa, Transform3D((GIRATO.inverse() * giro * GIRATO) * riposo.basis, posa.origin))
	var detto: float = t - da
	var parla: bool = detto >= 0.0 and detto < lunga()
	var quando: float = _battuta.frasi[_frase] + clampf(detto, 0.0, lunga())
	var m: Animation = _battuta.movimenti
	for i: int in m.get_track_count():
		if m.track_get_type(i) == Animation.TYPE_BLEND_SHAPE:
			var quale: int = _busto._volto.find_blend_shape_by_name(m.track_get_path(i).get_subname(0))
			if quale >= 0:
				_busto._volto.set_blend_shape_value(quale, m.blend_shape_track_interpolate(i, quando) if parla else 0.0)
	var aperta: float = _busto._volto.get_blend_shape_value(_busto._forme[&"jawOpen"])
	for s: ShaderMaterial in _busto._dentro:
		s.set_shader_parameter(&"aperta", smoothstep(0.05, 0.5, aperta))
	var batte: float = clampf(1.0 - absf(t - 1.45) / 0.09, 0.0, 1.0)
	_busto._forma(&"eyeBlink", batte)
	_busto._pelle.set_shader_parameter(&"chiusura", batte)
	var t_testa: Basis = (mio.global_transform * mio.get_bone_global_pose(testa) * _busto._testa_a_riposo).basis
	_busto._mostra_sguardo(t_testa, mio.global_transform.basis.orthonormalized())
