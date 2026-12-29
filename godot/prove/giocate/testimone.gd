extends RefCounted
## Chi guarda se la battaglia che non finisce si fa scoprire: a ogni passo confronta chi c'è con chi c'era, e dice chi è comparso o sparito
## dentro lo schermo di chi gioca. Le misure sono sue, non quelle di Riserve: se quelle si sbagliano, qui si vede.

const SCHERMO: float = 0.45                ## coseno: dal muso all'angolo del quadro di un iPhone di lato, col grandangolo di partenza
const ARIA_M: float = 3000.0               ## m: un aereo più lontano è meno di tre punti sullo schermo
const NAVE_M: float = 8000.0
const TERRA_M: float = 5000.0
const MEZZO_M: float = 1500.0
const COLONNA_M: float = 14000.0           ## m: il fumo di una nave che brucia si vede da qui
const APRE_S: float = 2.0                  ## s: il volo si sta aprendo, chi c'è c'è già

var _chi: Dictionary[int, Mezzo] = {}
var _nomi: Dictionary[int, String] = {}    ## chi viene tolto non ha più un gruppo: il nome si segna quando c'è


## righe «COMPARE akagi a 3200 m» e «SPARISCE …» da quando si è guardato l'ultima volta
func guarda(b: Battaglia) -> PackedStringArray:
	var r: PackedStringArray = []
	var ora: Dictionary[int, Mezzo] = {}
	for elenco: Array in [b.aerei, b.navi, b.installazioni.values()]:
		for m: Mezzo in elenco:
			ora[m.id] = m
			_nomi[m.id] = _nome(b, m)
			if not _chi.has(m.id) and m.vivo and b.secondi() > APRE_S and not _scende_dai_mezzi(b, m) and _in_vista(b, m):
				r.append("COMPARE %s a %d m" % [_nomi[m.id], roundi(m.pos.distance_to(b.giocatore.pos))])
	for id: int in _chi:
		if not ora.has(id) and _in_vista(b, _chi[id]):
			r.append("SPARISCE %s a %d m%s" % [_nomi[id], roundi(_chi[id].pos.distance_to(b.giocatore.pos)), _come(_chi[id])])
	_chi = ora
	return r


## com'è finito chi non c'è più: chi scoppia in aria o tocca l'acqua ha tutto il diritto di sparire
static func _come(m: Mezzo) -> String:
	if m.vivo:
		return ""
	var a: Aereo = m as Aereo
	return " (caduto%s)" % ("" if a == null or a.pos.y < 15.0 or (a.danni as Danni).stato in [Danni.Stato.ESPLOSO, Danni.Stato.SCHIANTATO] else " da %d m di quota, %s" % [roundi(a.pos.y), Danni.Stato.keys()[(a.danni as Danni).stato]])


static func _in_vista(b: Battaglia, m: Mezzo) -> bool:
	var d: Vector3 = m.pos - b.giocatore.pos
	var l: float = d.length()
	var fin_dove: float = ARIA_M if m is Aereo else (NAVE_M if m is Nave else (MEZZO_M if m is Veicolo else TERRA_M))
	return l < fin_dove and b.giocatore.avanti().dot(d / maxf(l, 1.0)) > SCHERMO


## chi tocca la spiaggia esce da un mezzo da sbarco: si vede arrivare
static func _scende_dai_mezzi(b: Battaglia, m: Mezzo) -> bool:
	return m is Veicolo and String(b.gruppo_di(m.id)).begins_with("sbarcati")


static func _nome(b: Battaglia, m: Mezzo) -> String:
	return "%s %s" % ["aereo" if m is Aereo else ("nave" if m is Nave else ("mezzo" if m is Veicolo else "edificio")), b.gruppo_di(m.id)]
