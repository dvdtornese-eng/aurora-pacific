class_name Installazione
extends Mezzo
## Un bersaglio a terra di una missione: hangar, serbatoi, centrale. Ferma, regge un certo numero di bombe, poi `vivo` diventa falso
## (VistaTerra mostra la rovina, gli effetti il fuoco).

var nome: StringName = &""          ## l'id nella missione
var raggio: float = 50.0            ## m: una bomba che scoppia entro questa distanza conta
var grandezza: float = 1.0          ## quante volte mezzi e cannoni sono disegnati, e larghi da colpire (`Battaglia.scala_terra`)
var bombe_per_cadere: int = 2
var raffiche_per_cadere: int = 0    ## 0 = non si può mitragliare
var brucia: StringName = &""        ## che fuoco fa: grande, medio, nero, piccolo
var colpi: int = 0
var raffiche: int = 0

const COLPI_A_RAFFICA: int = 4      ## pallottole a segno perché una passata conti
const PAUSA: int = 180              ## passi di silenzio dopo i quali comincia una passata nuova

var _pallottole: Dictionary[int, int] = {}   ## chi spara → pallottole a segno in questa passata
var _ultima: Dictionary[int, int] = {}       ## chi spara → passo dell'ultima


func in_piedi() -> bool:
	return vivo


## una bomba a segno. Vero se l'ha fatta cadere adesso. `puo_cadere` falso: la segna ma si ferma a un colpo dalla fine (Battaglia.bot_puo_finire),
## così la barra della vita non è mai vuota su una cosa in piedi
func colpita(puo_cadere: bool = true) -> bool:
	if not puo_cadere and colpi >= bombe_per_cadere - 1:
		return false
	colpi += 1
	return _controlla()


## una pallottola a segno. Vero se è quella che chiude la passata decisiva: conta la passata, non il numero di colpi
func mitragliata(da: int, passo: int, puo_cadere: bool = true) -> bool:
	if raffiche_per_cadere <= 0 or not vivo:
		return false
	if passo - _ultima.get(da, -PAUSA) >= PAUSA:
		_pallottole[da] = 0
	_ultima[da] = passo
	_pallottole[da] = _pallottole.get(da, 0) + 1
	if _pallottole[da] != COLPI_A_RAFFICA:
		return false
	if not puo_cadere and raffiche >= raffiche_per_cadere - 1:
		return false
	raffiche += 1
	return _controlla()


func _controlla() -> bool:
	if vivo and (colpi >= bombe_per_cadere or (raffiche_per_cadere > 0 and raffiche >= raffiche_per_cadere)):
		vivo = false
		return true
	return false
