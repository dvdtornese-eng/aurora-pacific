class_name Eventi
extends RefCounted
## Coda degli eventi del combattimento, a capienza fissa: VFX, audio, scossa della camera e radio la leggono e la svuotano
## una volta per passo (o per fotogramma). Se si riempie si perde il più vecchio (contato in `persi`).

enum Tipo {
	SPARO, TRACCIANTE, IMPATTO, SCINTILLE, PEZZO_STACCATO, FUMO, INCENDIO, INCENDIO_SPENTO,
	ESPLOSIONE, SPLASH, IMPATTO_TERRA, PILOTA_COLPITO, GRIPPAGGIO, COLLISIONE, FUORI_COMBATTIMENTO, PERDITA
}
enum Materiale { NESSUNO, METALLO, TELA, VETRO, ACQUA, TERRA, CARNE }

const CAPIENZA: int = 1024

var tipo: PackedInt32Array = PackedInt32Array()
var posizione: PackedVector3Array = PackedVector3Array()
var direzione: PackedVector3Array = PackedVector3Array()   ## verso del colpo o dello sparo, versore nel mondo
var normale: PackedVector3Array = PackedVector3Array()     ## normale della superficie colpita, versore (zero se non c'è)
var velocita: PackedVector3Array = PackedVector3Array()    ## velocità ereditata dalle particelle, m/s
var aereo: PackedInt32Array = PackedInt32Array()           ## id di chi subisce (o di chi spara), -1 nessuno
var altro: PackedInt32Array = PackedInt32Array()           ## id dell'altro aereo (chi ha colpito), -1 nessuno
var parte: PackedInt32Array = PackedInt32Array()           ## Sagome.Parte; per SPARO l'indice dell'arma; -1 nessuna
var lato: PackedInt32Array = PackedInt32Array()            ## -1 sinistra, 0 centro, +1 destra
var materiale: PackedInt32Array = PackedInt32Array()
var intensita: PackedFloat32Array = PackedFloat32Array()   ## 0..1
var persi: int = 0

var _testa: int = 0
var _quanti: int = 0


func _init() -> void:
	tipo.resize(CAPIENZA)
	posizione.resize(CAPIENZA)
	direzione.resize(CAPIENZA)
	normale.resize(CAPIENZA)
	velocita.resize(CAPIENZA)
	aereo.resize(CAPIENZA)
	altro.resize(CAPIENZA)
	parte.resize(CAPIENZA)
	lato.resize(CAPIENZA)
	materiale.resize(CAPIENZA)
	intensita.resize(CAPIENZA)


func quanti() -> int:
	return _quanti


## indice nelle tabelle dell'evento i-esimo (0 = il più vecchio)
func indice(i: int) -> int:
	return (_testa + i) % CAPIENZA


func svuota() -> void:
	_testa = 0
	_quanti = 0


func aggiungi(t: Tipo, p: Vector3, d: Vector3, v: Vector3, id_aereo: int, forza: float, id_parte: int = -1, il_lato: int = 0,
		mat: Materiale = Materiale.NESSUNO, id_altro: int = -1, n: Vector3 = Vector3.ZERO) -> void:
	var k: int = (_testa + _quanti) % CAPIENZA
	if _quanti == CAPIENZA:
		_testa = (_testa + 1) % CAPIENZA
		persi += 1
	else:
		_quanti += 1
	tipo[k] = t
	posizione[k] = p
	direzione[k] = d
	normale[k] = n
	velocita[k] = v
	aereo[k] = id_aereo
	altro[k] = id_altro
	parte[k] = id_parte
	lato[k] = il_lato
	materiale[k] = mat
	intensita[k] = clampf(forza, 0.0, 1.0)


## quanti eventi di un tipo ci sono in coda (per prove e radio)
func conta(t: Tipo) -> int:
	var n: int = 0
	for i: int in _quanti:
		if tipo[indice(i)] == t:
			n += 1
	return n
