@abstract
class_name Mezzo
extends RefCounted
## Tutto ciò che ha un posto nella simulazione e si vede in scena: aerei, navi, veicoli, installazioni, siluri.
## La scena ne legge posizione e assetto; non li scrive mai. Nessun nodo di Godot qui dentro.

const GIAPPONE: int = 0
const USA: int = 1

var id: int = 0                    ## unico in tutta la partita, anche fra aerei e navi
var squadra: int = USA
var tipo: StringName = &""         ## chiave comune a tutte le cartelle: mezzi/, dati/, audio/. Es. f4u, a6m, fletcher
var livrea: StringName = &""       ## vuoto = quella della scheda
var versione: StringName = &""     ## armamento diverso dal solito (dati/aerei/<id>.json, armamento.versioni); vuoto = quello di sempre
var scritte: Dictionary = {}       ## solo per chi gioca: nome, numero, emblema, fascia, casco (officina). Solo la grafica le legge
var vivo: bool = true
var agente: bool = false            ## vive per conto suo (chiave «agenti»): non decide l'esito e, lontano da chi gioca, ragiona più di rado
var riservato: bool = false         ## la missione lo nomina (vittoria o obiettivi): gli agenti non lo scelgono come bersaglio
var visto_come: StringName = &""   ## chi nessuno ha ancora riconosciuto: «amico» = l'HUD lo segna dei nostri, «niente» = non lo segna, «ignoto» = un
								   ## segno ambra, né nemico né amico: vale anche per uno dei nostri. Chi combatte lo sa lo stesso
var pos: Vector3 = Vector3.ZERO
var assetto: Quaternion = Quaternion.IDENTITY
var vel: Vector3 = Vector3.ZERO


## lo segnano da nemico l'HUD e la carta di chi guarda
func pare_nemico(a: Mezzo) -> bool:
	return squadra != a.squadra and visto_come == &""


func avanti() -> Vector3:
	return assetto * Vector3.FORWARD


func sopra() -> Vector3:
	return assetto * Vector3.UP


func destra() -> Vector3:
	return assetto * Vector3.RIGHT
