class_name SediciBit
extends RefCounted
## Nel browser (renderer Compatibility) colore e dati liberi di un'istanza di MultiMesh arrivano alla scheda grafica a 16 bit: undici cifre
## binarie, cioè interi esatti fino a 2048 e, per un'ora del mondo di mezz'ora, scatti di un secondo. Qui sta il modo di scriverci lo
## stesso le cose giuste; lo shader le rilegge con sedici_bit.gdshaderinc. La trasformazione dell'istanza invece resta a 32 bit.

const PASSO: float = 8.0          ## s: l'ora è «quanti passi» più «quanto avanza»
const FINEZZA: float = 256.0      ## parti di secondo


## un'ora del mondo in due numeri che a 16 bit restano esatti, fino a quattro ore e mezza di gioco
static func ora(t: float) -> Vector2:
	var passi: float = floorf(t / PASSO)
	return Vector2(passi, floorf((t - passi * PASSO) * FINEZZA) / FINEZZA)


## la stessa ora arrotondata nello stesso modo, in un numero solo (per chi la scrive nella trasformazione)
static func ora_tonda(t: float) -> float:
	return floorf(t * FINEZZA) / FINEZZA


## come arriva alla scheda grafica (per le prove)
static func arriva(c: Color) -> Color:
	var b := PackedByteArray()
	b.resize(8)
	for i: int in 4:
		b.encode_half(i * 2, c[i])
	return Color(b.decode_half(0), b.decode_half(2), b.decode_half(4), b.decode_half(6))
