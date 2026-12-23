class_name LuciPiste
extends RefCounted
## Le lampade lungo le piste di terra, per chi torna all'alba, al crepuscolo o di notte: due file calde, verdi dove la pista comincia e
## rosse dove finisce. Si accendono solo nelle missioni che lo dicono (`ambiente.luci`) e, come tutto EffettiNotte, mai di giorno.

const FILA := Color(1.0, 0.82, 0.55)
const TESTATA := Color(0.35, 1.0, 0.55)
const FONDO := Color(1.0, 0.18, 0.10)
const LAMPADE: int = 7                   ## per lato
const PISTE: int = 2                     ## insieme: le più vicine a chi guarda
const FINO_A: float = 9000.0             ## m

var piste: Array[Ponte] = []


func prepara(p: Partita) -> void:
	piste.clear()
	if p is Battaglia and p.ambiente.get("luci", false):
		piste.assign((p as Battaglia).ponti.filter(func(x: Ponte) -> bool: return x.nave == null))


func fotogramma(occhio: Vector3, luci: LuciNotte) -> void:
	if piste.is_empty():
		return
	piste.sort_custom(func(a: Ponte, b: Ponte) -> bool:
		return a.punto(0.0, 0.0).distance_squared_to(occhio) < b.punto(0.0, 0.0).distance_squared_to(occhio))
	for x: Ponte in piste.slice(0, PISTE):
		if x.punto(0.0, 0.0).distance_to(occhio) > FINO_A:
			return
		for i: int in LAMPADE:
			var z: float = lerpf(x.poppa, x.prua, float(i) / (LAMPADE - 1))
			var colore: Color = TESTATA if i == 0 else (FONDO if i == LAMPADE - 1 else FILA)
			for lato: float in [-1.0, 1.0]:
				luci.alone(x.punto(lato * (x.mezza + 2.0), z, 0.8), 2.4, 1.2, colore)
