class_name Quadro
extends RefCounted
## Di un mezzo si muovono solo le cose che si possono vedere: fuori dall'inquadratura, o troppo lontano perché siano più di un punto,
## restano dove sono. Nella Battaglia aperta, con trenta aerei in aria, è lavoro del processore risparmiato a ogni fotogramma, che
## sul telefono conta. La posizione e l'assetto si aggiornano sempre: qui si sceglie solo per eliche, superfici, piloti e torrette.

const OGNI: int = 6                      ## fotogrammi fra una scelta e l'altra: un decimo di secondo
const MARGINE: float = 0.17              ## rad oltre l'angolo dello schermo: quanto la camera può girare in quel decimo
const MINUTA_ENTRO: float = 350.0        ## m: oltre, alettoni, pilota e torrette di un aereo sono meno di un punto dello schermo
const ELICHE_ENTRO: float = 2500.0       ## m: oltre, anche le eliche
const INGOMBRO_AEREO: float = 30.0       ## m attorno al centro, largo: un aereo a cavallo del bordo conta come visto
const INGOMBRO_ALTRI: float = 300.0      ## navi e mezzi di terra: una portaerei è lunga 270 m


## per la camera com'è adesso: vale fino alla scelta dopo. Chi gioca si anima sempre
static func scegli(viste: Array, giocatore: Mezzo, camera: Camera3D) -> void:
	var occhio: Vector3 = camera.global_position
	var avanti: Vector3 = -camera.global_basis.z
	# fino all'angolo dello schermo, il punto più largo, e un poco oltre
	var coseno: float = cos(acos(clampf(camera.project_ray_normal(Vector2.ZERO).dot(avanti), -1.0, 1.0)) + MARGINE)
	for v: VistaMezzo in viste:
		if v.mezzo == giocatore:
			v.animata = true
			v.minuta = true
			continue
		var verso: Vector3 = v.global_position - occhio
		var d: float = verso.length()
		if v is VistaAereo:
			v.animata = d < ELICHE_ENTRO and visto(verso, d, avanti, coseno, INGOMBRO_AEREO)
			v.minuta = d < MINUTA_ENTRO
		else:
			v.animata = visto(verso, d, avanti, coseno, INGOMBRO_ALTRI)


## dentro il cono dell'inquadratura, largo quanto serve perché entri ciò che ha quell'ingombro
static func visto(verso: Vector3, d: float, avanti: Vector3, coseno: float, ingombro: float) -> bool:
	return verso.dot(avanti) > coseno * d - ingombro
