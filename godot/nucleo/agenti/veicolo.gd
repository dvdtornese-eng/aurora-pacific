class_name Veicolo
extends Installazione
## Un agente di terra (carro, jeep, contraerea) o un mezzo da sbarco: sta nella partita come un bersaglio a terra, quindi bombe, razzi e raffiche lo colpiscono
## come ogni altro; in più si muove, sceglie un nemico e spara. Lo conduce Schiera.

var cosa: StringName = &""          ## carro, jeep, contraerea, sbarco
var squadra_agenti: StringName = &"" ## l'id della voce «agenti» della missione
var verso: Vector3 = Vector3.FORWARD
var meta: Vector3 = Vector3.ZERO
var velocita: float = 0.0           ## m/s di crociera; 0 = fermo al suo posto
var portata: float = 0.0            ## m: fin dove tira ai mezzi a terra; 0 = non tira a terra
var tenuta: int = 1                 ## quanti colpi dei mezzi di terra regge
var prossimo_tiro: float = 0.0
var morto_a: float = -1.0           ## s di partita in cui è caduto; -1 = in piedi
var fase: StringName = &""          ## mezzo da sbarco: corre, a_riva, torna (Sbarchi)
var fase_a: float = 0.0             ## s: da quando
var riva: Vector3 = Vector3.ZERO    ## la sua fetta di spiaggia
var nave: StringName = &""          ## la nave da cui è sceso
var batteria: Batteria = null       ## la sua arma contro gli aerei, se ne ha una
