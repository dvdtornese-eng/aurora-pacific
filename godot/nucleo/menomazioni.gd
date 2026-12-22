class_name Menomazioni
extends RefCounted
## L'unico ponte fra danni e volo: i danni scrivono questi numeri, il modello di volo li legge. 1 = intatto.

var portanza_sx: float = 1.0        ## ala sinistra: 0 = staccata
var portanza_dx: float = 1.0
var spinta: float = 1.0             ## motore
var rollio: float = 1.0             ## autorità degli alettoni
var beccheggio: float = 1.0         ## autorità dell'equilibratore
var imbardata: float = 1.0          ## autorità del timone
var resistenza: float = 1.0         ## moltiplica la resistenza parassita: 1 = pulito, 1,8 = lamiere aperte
var pilota: float = 1.0             ## 0 = pilota perso: nessun comando arriva alle superfici
