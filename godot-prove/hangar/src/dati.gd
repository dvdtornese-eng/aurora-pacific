class_name Dati
extends RefCounted
## Numeri presi dal gioco (PAC): schede src/aerei/*.js, sim/aerei-dati.js (ruote), sim/pista.js (assetto, asse),
## onori.js (livree), sim/armi.js (carichi). Se cambiano là, vanno ricopiati qui.

# apertura = preparazione.misura della scheda; lunghezza_vera: NASM (F4U-1D), US Navy (F6F-5, A6M2), [vedi LEGGIMI]
const AEREI: Array[Dictionary] = [
	{"id": "f4u", "nome": "F4U CORSAIR", "apertura": 12.5, "lunghezza_vera": 10.2, "ruote": 2.22, "asse": -2.51, "riposo": 0.249, "giapponese": false},
	{"id": "f6f", "nome": "F6F HELLCAT", "apertura": 13.05, "lunghezza_vera": 10.24, "ruote": 2.53, "asse": -3.09, "riposo": 0.176, "giapponese": false},
	{"id": "a6m", "nome": "A6M ZERO", "apertura": 12.0, "lunghezza_vera": 9.06, "ruote": 2.06, "asse": -3.01, "riposo": 0.188, "giapponese": true},
]

const LIVREE: Array[Dictionary] = [
	{"id": "std", "nome": "STANDARD", "tinta": "", "campione": "d9d3c1"},
	{"id": "mare", "nome": "GLOSSY SEA BLUE", "tinta": "7d93b8", "campione": "7d93b8"},
	{"id": "notte", "nome": "NIGHT RAIDER", "tinta": "4c5258", "campione": "4c5258"},
	{"id": "oro", "nome": "VICTORY GOLD", "tinta": "e8c76a", "campione": "e8c76a"},
]
const LIVREE_GIAP: Dictionary = {
	"mare": {"nome": "DEEP GREEN", "tinta": "8aa088", "campione": "8aa088"},
	"oro": {"nome": "AKAGI RED", "tinta": "d98a7a", "campione": "d98a7a"},
}

const CARICHI: PackedStringArray = ["CLEAN", "STANDARD STRIKE", "HEAVY BOMBS", "CLUSTER RUN", "ROCKET ATTACK", "BOMBS ONLY"]

static func livrea(indice: int, giapponese: bool) -> Dictionary:
	var l: Dictionary = LIVREE[indice].duplicate()
	if giapponese and LIVREE_GIAP.has(l["id"]):
		l.merge(LIVREE_GIAP[l["id"]] as Dictionary, true)
	return l
