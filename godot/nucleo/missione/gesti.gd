class_name Gesti
extends RefCounted
## Parlarsi con le ali, dove la radio non c'è (formato 5). Un aereo del computer fa un segno con `muovi`, sopra l'intento che gli hanno
## appena scritto: tiene posto e compito, cambia solo l'inclinazione. Di chi vola si contano i colpi d'ala con `guarda`.

const COLPO: float = 0.95                          ## s per ogni colpo d'ala
const PIEGA: float = 40.0 * Numeri.GRADI           ## quanto si inclina chi saluta
const CAPOVOLTO: float = 8.0                       ## s da quando si gira a quando si raddrizza: sei a testa in giù
const CONTA_DA: float = 38.0 * Numeri.GRADI        ## da qui un'inclinazione è un colpo d'ala: le correzioni restano sotto
const TRA_COLPI: float = 1.8                       ## s fra un colpo e quello opposto: chi ci mette di più sta virando
const RICORDA: float = 20.0                        ## s: più indietro non si guarda

## colpi d'ala di un aereo: secondo, e da che parte (-1 sinistra, 1 destra)
var colpi: Array[Vector2] = []
var _parte: int = 0


func guarda(a: Aereo, t: float) -> void:
	# con gli alettoni feriti la leva a fondo inclina meno: si conta in proporzione, ma mai sotto la metà
	var conta_da: float = CONTA_DA * clampf(a.menomazioni.rollio, 0.5, 1.0)
	var parte: int = 0 if absf(a.bancata) < conta_da else (1 if a.bancata > 0.0 else -1)
	if parte != _parte and parte != 0:
		colpi.append(Vector2(t, parte))
		while t - colpi[0].x > RICORDA:
			colpi.remove_at(0)
	_parte = parte


## quanti colpi di fila, uno di qua e uno di là, negli ultimi secondi
func contati(t: float, entro_s: float) -> int:
	var meglio: int = 0
	var n: int = 0
	for i: int in colpi.size():
		if t - colpi[i].x > entro_s:
			continue
		n = n + 1 if n > 0 and colpi[i].y != colpi[i - 1].y and colpi[i].x - colpi[i - 1].x <= TRA_COLPI else 1
		meglio = maxi(meglio, n)
	return meglio


## scrive l'inclinazione del segno negli intenti del gruppo; chi combatte, chi è ferito e chi cade non saluta
static func muovi(g: GruppoMissione, t: float) -> void:
	if g.gesto == &"":
		return
	var da: float = t - g.gesto_da
	var dura: float = 2.0 * COLPO if g.gesto == &"ali" else CAPOVOLTO
	for i: int in g.sq.membri.size():
		var a: Aereo = g.sq.membri[i]
		a.intento.segno = da < dura and g.sq.libero[i] == 0 and a.salute > 0.5
		if a.intento.segno:
			a.intento.ali_livellate = false
			a.intento.bancata = PI if g.gesto == &"rovescio" else (PIEGA if da < COLPO else -PIEGA)
	if da >= dura:
		g.gesto = &""
