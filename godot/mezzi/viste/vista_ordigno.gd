class_name VistaOrdigno
extends VistaMezzo
## Una bomba che cade o un siluro che corre. Lo stesso modello sta appeso sotto l'aereo finché non si stacca (VistaAereo).
## Un ordigno senza modello non si disegna: lo scoppio e lo spruzzo li mettono gli effetti.


static func modello(tipo: StringName, p: ProfiloGrafico) -> Node3D:
	var s: SchedaMezzo = SchedaMezzo.di(tipo, &"ordigno")
	if s == null or not ResourceLoader.exists(s.scena):
		return null
	var n: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
	Vestito.metti(n, s, p)
	return n


## appeso all'attacco dell'aereo, col dorso contro la pancia. Niente se l'aereo lo porta nella stiva, come l'Avenger: a portelli chiusi
## non si vede
static func sotto(aereo: SchedaMezzo, tipo: StringName, p: ProfiloGrafico) -> Node3D:
	var n: Node3D = null if aereo.grezza.get("stiva", false) else modello(tipo, p)
	if n != null:
		var s: SchedaMezzo = SchedaMezzo.di(tipo, &"ordigno")
		n.position = aereo.punto(&"carichi") + Vector3(0.0, s.centro.y - s.misure.y * 0.5, 0.0)
	return n


func categoria() -> StringName:
	return &"ordigno"
