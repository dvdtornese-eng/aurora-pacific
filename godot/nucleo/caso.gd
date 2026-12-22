class_name Caso
extends RefCounted
## Il caso con seme (mulberry32), uguale a casuale(s) di nemici.js: lo stato è un intero a 32 bit e si salva con la partita.

var stato: int = 1


func _init(seme: int = 1) -> void:
	stato = seme & Numeri.M32


func numero() -> float:
	stato = (stato + 0x6d2b79f5) & Numeri.M32
	return float(Numeri.mulberry(stato)) / 4294967296.0


func tra(a: float, b: float) -> float:
	return a + (b - a) * numero()
