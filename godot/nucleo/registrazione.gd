class_name Registrazione
extends RefCounted
## I comandi di una partita, passo per passo. Con seme, missione e VERSIONE_REGOLE bastano a rifarla uguale: replay, kill cam,
## punteggi controllabili dal server. 7 byte a passo, circa 1,5 MB per un'ora prima della compressione.
## I comandi si arrotondano PRIMA di entrare nella simulazione, così la partita dal vivo e il replay leggono gli stessi numeri.

const BYTE_PASSO: int = 7

var missione: StringName = &""
var seme: int = 0
var regole: int = Partita.VERSIONE_REGOLE
var dati: PackedByteArray = PackedByteArray()


static func arrotonda(c: ComandiVolo) -> void:
	c.rollio = roundf(clampf(c.rollio, -1.0, 1.0) * 127.0) / 127.0
	c.beccheggio = roundf(clampf(c.beccheggio, -1.0, 1.0) * 127.0) / 127.0
	c.imbardata = roundf(clampf(c.imbardata, -1.0, 1.0) * 127.0) / 127.0
	c.manetta = roundf(clampf(c.manetta, 0.0, 1.0) * 255.0) / 255.0
	c.flap = roundf(clampf(c.flap, 0.0, 1.0) * 15.0) / 15.0


func passi() -> int:
	return dati.size() / BYTE_PASSO


func aggiungi(c: ComandiVolo) -> void:
	arrotonda(c)
	dati.append(int(roundf(c.rollio * 127.0)) + 128)
	dati.append(int(roundf(c.beccheggio * 127.0)) + 128)
	dati.append(int(roundf(c.imbardata * 127.0)) + 128)
	dati.append(int(roundf(c.manetta * 255.0)))
	dati.append(int(c.emergenza) | int(c.freno) << 1 | int(c.carrello) << 2 | int(c.fuoco) << 3 | int(c.fuoco_cannone) << 4 | int(c.sgancio) << 5 | int(c.freni_picchiata) << 6 | int(c.automatico) << 7)
	dati.append(int(roundf(c.flap * 15.0)) | (c.ordine & 7) << 4 | int(c.fuoco_automatico) << 7)
	dati.append(c.postazione & 15 | int(c.manovra) << 4)


func leggi(passo: int, c: ComandiVolo) -> void:
	var i: int = passo * BYTE_PASSO
	if i < 0 or i + BYTE_PASSO > dati.size():
		c.azzera()
		return
	c.rollio = (dati[i] - 128) / 127.0
	c.beccheggio = (dati[i + 1] - 128) / 127.0
	c.imbardata = (dati[i + 2] - 128) / 127.0
	c.manetta = dati[i + 3] / 255.0
	var b: int = dati[i + 4]
	c.emergenza = b & 1 != 0
	c.freno = b & 2 != 0
	c.carrello = b & 4 != 0
	c.fuoco = b & 8 != 0
	c.fuoco_cannone = b & 16 != 0
	c.sgancio = b & 32 != 0
	c.freni_picchiata = b & 64 != 0
	c.automatico = b & 128 != 0
	c.flap = (dati[i + 5] & 15) / 15.0
	c.ordine = dati[i + 5] >> 4 & 7
	c.fuoco_automatico = dati[i + 5] & 128 != 0
	c.postazione = dati[i + 6] & 15
	c.manovra = dati[i + 6] & 16 != 0
