class_name Nave
extends Mezzo
## Lo stato di una nave. La sua posa (rollio, beccheggio e sussulto sull'onda lunga compresi) la decide la simulazione con
## numeri deterministici, perché sul ponte si atterra: il mare in scena si disegna attorno alla nave, non la sposta.

var classe: StringName = &"cacciatorpediniere"  ## portaerei, corazzata, incrociatore, cacciatorpediniere, trasporto…
var rotta: float = 0.0             ## rad, 0 = nord (-z), + = verso est
var nodi: float = 0.0
var timone: float = 0.0            ## -1..1, per la scia
var integrita: float = 1.0         ## 0..1
var allagamento: float = 0.0       ## 0..1: quanto è già sott'acqua
var affonda: bool = false
var torri: PackedFloat32Array = PackedFloat32Array()   ## brandeggio di ogni torre, rad rispetto alla prua
