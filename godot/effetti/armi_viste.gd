class_name ArmiViste
extends RefCounted
## Come si vede ogni arma: il tracciante, la velocità e quanto il colpo rallenta, letti dagli stessi dati della simulazione
## (dati/armi/<id>.json), così la riga di luce arriva dove arriva il colpo. Un'arma che non c'è ha un aspetto ragionevole.

const CARTELLA: String = "res://dati/armi/"
const TIRO: String = "res://dati/volo/tiro.json"   ## «volo_colpi»: quanto il gioco riduce la resistenza dell'aria dei colpi (la stessa del nucleo)
## id dell'arma (o come comincia) -> tipo di tracciante
const ASPETTO: Dictionary[StringName, StringName] = {
	&"m2": &"usa_50", &"an_30": &"usa_30", &"hispano": &"usa_20", &"oerlikon": &"usa_20", &"tipo97": &"giappone_77", &"tipo92": &"giappone_77",
	&"tipo99": &"giappone_20", &"type5": &"giappone_20", &"ho103": &"giappone_77", &"type97": &"giappone_77", &"type99": &"giappone_20", &"bofors": &"contraerea_40", &"contraerea_40": &"contraerea_40",
	&"tipo96": &"contraerea_25", &"contraerea_25": &"contraerea_25",
}
const DI_BORDO: Dictionary[int, StringName] = {Mezzo.USA: &"usa_50", Mezzo.GIAPPONE: &"giappone_77"}

class Vista:
	var tipo: StringName
	var velocita: float = 800.0
	var resistenza: float = 0.0006
	var resistenza_tesa: float = 0.0006   ## quella dei colpi di chi gioca (tiro.json «volo_colpi»)
	var vita: float = 2.2
	var veri: int = 1                ## colpi veri dentro un colpo della simulazione: ognuno ha la sua vampa
	var intervallo: float = 0.1      ## secondi fra un colpo simulato e il successivo

var _viste: Dictionary[StringName, Vista] = {}


func di(arma: StringName, squadra: int) -> Vista:
	var chiave: StringName = arma if arma != &"" else DI_BORDO.get(squadra, &"usa_50")
	if not _viste.has(chiave):
		_viste[chiave] = _leggi(chiave, squadra)
	return _viste[chiave]


func _leggi(arma: StringName, squadra: int) -> Vista:
	var v := Vista.new()
	v.tipo = DI_BORDO.get(squadra, &"usa_50")
	for inizio: StringName in ASPETTO:
		if String(arma).begins_with(inizio):
			v.tipo = ASPETTO[inizio]
	var via: String = CARTELLA + arma + ".json"
	if FileAccess.file_exists(via):
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(via))
		v.velocita = d.get("velocita", v.velocita)
		v.resistenza = d.get("resistenza", v.resistenza)
		v.vita = d.get("vita", v.vita)
		v.veri = maxi(int(d.get("veri_per_colpo", 1)), 1)
		v.intervallo = 60.0 / maxf(float(d.get("cadenza_simulata", 600.0)), 1.0)
	v.resistenza /= volo_colpi("gittata")
	v.vita *= volo_colpi("gittata")
	v.resistenza_tesa = v.resistenza * volo_colpi("resistenza")
	return v


## i numeri con cui il nucleo ritocca ogni arma («resistenza», «gittata»): senza la voce nei dati è 1, l'arma com'è
static func volo_colpi(voce: String) -> float:
	var tiro: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TIRO))
	return float((tiro.get("volo_colpi", {}) as Dictionary).get(voce, 1.0))
