class_name PilotaScuola
extends PilotaModi
## Chi fa la lezione: esegue il passo che la missione gli sta chiedendo, come farebbe una persona che guarda il segno. A dito, come su iPhone.

var pigro: StringName = &""       ## questo passo non lo fa: serve a provare che non ci si resta fermi
var _da: int = 0                  ## passi dall'inizio di questo passo della lezione


func decidi(b: Battaglia) -> ComandiVolo:
	var ora: Dictionary = ModoScuola.a_che_punto(b.storia.scattati)
	var io: Aereo = b.giocatore
	comandi.azzera()
	comandi.automatico = true
	comandi.fuoco_automatico = true
	_da = 0 if ora["fatto"] else _da + 1
	if ora["passo"] < 0 or ora["fatto"]:
		comandi.beccheggio = clampf(-io.avanti().y * 2.0, -0.6, 0.6)     # fra un passo e l'altro si rimette in piano, come chiunque
		return comandi
	var id: String = ModoScuola.PASSI[ora["passo"]]["id"]
	if StringName(id) == pigro:
		return comandi
	match id:
		"sinistra": comandi.rollio = -0.7
		"destra": comandi.rollio = 0.7
		"su": comandi.beccheggio = 0.6
		"giu": comandi.beccheggio = -0.6
		"turbo": comandi.emergenza = true
		"schivata":
			comandi.rollio = 1.0
			comandi.beccheggio = 1.0 if _da > ComandiGiocatore.SCHIVATA_TIRA else 0.0
			comandi.emergenza = true
		"casa": _in_piano(b, io, comandi, b.luogo(&"pista"), 160.0)
		_: super.decidi(b)
	comandi.automatico = true
	comandi.fuoco_automatico = true
	return comandi
