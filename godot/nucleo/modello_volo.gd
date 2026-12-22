@abstract
class_name ModelloVolo
extends RefCounted
## Interfaccia dei modelli di volo. Tre realizzazioni: VoloArcade (il volo di oggi, copiato bit per bit), VoloFisico (forze e
## momenti, con gli aiuti regolabili) e VoloLontano (cinematico, per gli aerei del computer lontani).

## Fa avanzare l'aereo di dt secondi leggendo a.comandi (VoloArcade, VoloFisico) o a.intento (VoloLontano) e a.menomazioni.
@abstract func passo(a: Aereo, dt: float, mondo: MondoSim) -> void


## porta l'aereo un po' più in là senza che se ne accorga: stessa velocità, stesso assetto (Strada). Chi tiene un conto suo della posizione
## lo aggiorna qui
func sposta(a: Aereo, di: Vector3) -> void:
	a.pos += di
