class_name InterniAereo
extends Node3D
## Sedile, mensole, pedaliera, cloche e manetta di un aereo: un file accanto al modello (<id>_interni.glb), per gli aerei che nella scheda
## hanno «interni» (la nazione, che sceglie le immagini). Tutti portano la versione leggera; quella piena la prende l'aereo dove ci si siede.

const PIENI: String = "%s/%s_interni.glb"
const LEGGERI: String = "%s/%s_interni_leggeri.glb"
## m dal perno alla mano di chi tiene la cloche o la manetta
const LEVA_CLOCHE: float = 0.36
const LEVA_MANETTA: float = 0.13
## m: più in là attraverso il vetro non si distinguono
const VISTI_FINO_A: float = 70.0

var _cloche: Node3D
var _manetta: Node3D
var _scheda: SchedaMezzo


## null se l'aereo non li ha, o se le loro immagini non sono ancora arrivate: nel browser menu e primo hangar si aprono con la partenza sola
static func di(scheda: SchedaMezzo, profilo: ProfiloGrafico, in_mostra: bool = false) -> InterniAereo:
	if scheda == null or not scheda.grezza.has("interni") or not ResourceLoader.exists(Vestito.base_immagini(scheda, "interni") + "_colore.webp"):
		return null
	var n: InterniAereo = InterniAereo.new()
	n.name = "Interni"
	n._scheda = scheda
	var modello: Node = (load((PIENI if in_mostra else LEGGERI) % [scheda.scena.get_base_dir(), scheda.id]) as PackedScene).instantiate()
	n.add_child(modello)
	Vestito.metti_interni(modello, scheda, profilo, in_mostra)
	n._cloche = modello.get_node(^"Cloche") as Node3D
	n._manetta = modello.get_node(^"Manetta") as Node3D
	for m: MeshInstance3D in Vestito._maglie(modello):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if not in_mostra:
			m.visibility_range_end = VISTI_FINO_A
	return n


## qui dentro ci si siede: i pezzi prendono la forma piena
func pieni() -> void:
	if has_meta(&"pieni"):
		return
	set_meta(&"pieni", true)
	var modello: Node = (load(PIENI % [_scheda.scena.get_base_dir(), _scheda.id]) as PackedScene).instantiate()
	for m: MeshInstance3D in Vestito._maglie(modello):
		var mio: MeshInstance3D = get_child(0).get_node(NodePath(m.name)) as MeshInstance3D
		var suo: Material = mio.get_surface_override_material(0)
		mio.mesh = m.mesh
		mio.set_surface_override_material(0, suo)
	modello.free()


## cloche e manetta seguono le mani del pilota (PilotaInCabina.mani: di lato, avanti e indietro, manetta, in metri)
func segui(mani: Vector3) -> void:
	_cloche.basis = Basis(Vector3.BACK, -mani.x / LEVA_CLOCHE) * Basis(Vector3.RIGHT, mani.y / LEVA_CLOCHE)
	_manetta.basis = Basis(Vector3.RIGHT, mani.z / LEVA_MANETTA)
