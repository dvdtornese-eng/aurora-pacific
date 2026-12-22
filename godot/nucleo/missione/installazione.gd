class_name Installazione
extends Mezzo
## Un bersaglio a terra di una missione: hangar, serbatoi, centrale. Ferma, regge un certo numero di bombe, poi `vivo` diventa falso
## (VistaTerra mostra la rovina, gli effetti il fuoco).

var nome: StringName = &""          ## l'id nella missione
var raggio: float = 50.0            ## m: una bomba che scoppia entro questa distanza conta
var bombe_per_cadere: int = 2
var raffiche_per_cadere: int = 0    ## 0 = non si può mitragliare
var brucia: StringName = &""        ## che fuoco fa: grande, medio, nero, piccolo
var colpi: int = 0
var raffiche: int = 0


func in_piedi() -> bool:
	return vivo


## una bomba a segno. Vero se l'ha fatta cadere adesso
func colpita() -> bool:
	colpi += 1
	return _controlla()


func mitragliata() -> bool:
	raffiche += 1
	return _controlla()


func _controlla() -> bool:
	if vivo and (colpi >= bombe_per_cadere or (raffiche_per_cadere > 0 and raffiche >= raffiche_per_cadere)):
		vivo = false
		return true
	return false
