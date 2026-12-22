class_name PartitaPercorso
extends PartitaFinta
## La partita finta della base, che in più finisce da sola con l'esito chiesto e ha il resoconto che il debriefing legge.

var finisce_a: int = 30
var come: StringName = &"vittoria"
var fatto: Dictionary = {"stelle": [true, true, false], "abbattuti": 9, "bombardieri": 6, "colpi_a_segno": 143,
	"compagni": [{"gruppo": "rosso3", "posto": 0, "abbattuti": 3, "vivo": false, "salvo": false},
		{"gruppo": "rosso4", "posto": 0, "abbattuti": 1, "vivo": false, "salvo": true}]}


func resoconto() -> Dictionary:
	return fatto


func passo(c: ComandiVolo) -> void:
	super(c)
	if passo_n >= finisce_a and not finita:
		finita = true
		esito = come


## una partita già finita, per provare il debriefing da solo
static func finita_cosi(esito_finale: StringName) -> PartitaPercorso:
	var p: PartitaPercorso = PartitaPercorso.new()
	p.prepara({}, 1)
	p.passo_n = 12840
	p.finita = true
	p.come = esito_finale
	p.esito = esito_finale
	return p
