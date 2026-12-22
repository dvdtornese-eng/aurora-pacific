class_name Taglio
extends RefCounted
## In quale pacchetto del browser sta ogni file del progetto: PARTENZA, VOLO, MAI o un nome (aerei-f4f, livrea-f4f_wake-1941,
## navi-akagi, mappa-midway, voci-op3-m1). La usano il gioco (Pacchetti) e lo strumento che taglia (strumenti/pacchetti/dividi.gd), che gira da solo: per questo
## qui non si nomina nessun'altra classe.

const PARTENZA: StringName = &""
## ciò che menu e hangar non usano e ogni missione sì: mare, cielo, nuvole, scoppi, suoni di battaglia, piloti. Arriva mentre si guarda
## il menu (Pacchetti.anticipa): chi apre il gioco aspetta solo ciò che vede
const VOLO: StringName = &"volo"
const SOLO_IN_VOLO: Array[String] = ["oceano/", "nuvole/", "cielo/", "effetti/", "isole/", "personaggi/", "mezzi/ordigni/", "audio/suoni/"]
## di quelle cartelle viaggia ciò che pesa; script, scene, shader e tabelle restano in partenza, perché il gioco li cita dappertutto
const PESANTI: Array[String] = ["png", "webp", "jpg", "bin", "glb", "res", "ogg", "wav"]
## i suoni del menu
const SUONI_DEL_MENU: Array[String] = ["musica_menu", "ui_"]
## ciò che nel browser non serve mai: gli strumenti che filmano il trailer e quelli che cuociono i dati, e le versioni piene di ciò
## che lì si usa sempre in quella leggera (rottami)
const MAI: StringName = &"mai"

## gli aerei che stanno già nel pacchetto di partenza: il menu si apre nell'hangar e almeno uno lì dentro ci deve essere
const IN_CASA: Array[StringName] = [&"f6f"]
const VOLTI: Array[String] = ["pilota-usa", "pilota-giap"]
## e nel browser l'attesa la copre la pagina, col video di presentazione: il suo fondo non lo vedrebbe nessuno
const FUORI: Array[String] = ["effetti/trailer/", "strumenti/", "prove/", "isole/cuoci/", "oceano/cuoci/", "interfaccia/attesa/fondo_"]


## il pacchetto con i colori di una livrea storica. L'aereo viaggia con quella di serie, le altre le scarica solo chi le indossa: con le
## sue quattro livree addosso il Wildcat pesava quasi il doppio (22/12)
static func livrea(aereo: String, quale: String) -> StringName:
	return StringName("livrea-%s_%s" % [aereo, quale])


## il pacchetto di un file del progetto: PARTENZA, VOLO, MAI o un nome (aerei-f4f, navi-akagi, mappa-midway, voci-op3-m1, volti-pilota-usa)
static func di(via: String) -> StringName:
	var v: String = via.trim_prefix("res://")
	var n: StringName = _di(v)
	return VOLO if n == PARTENZA and _solo_in_volo(v) else n


static func _solo_in_volo(v: String) -> bool:
	if v == "personaggi/voci/battute.json":
		return true
	if not v.get_extension() in PESANTI or not SOLO_IN_VOLO.any(func(c: String) -> bool: return v.begins_with(c)):
		return false
	return not v.begins_with("audio/") or not SUONI_DEL_MENU.any(func(c: String) -> bool: return v.get_file().begins_with(c))


static func _di(v: String) -> StringName:
	for c: String in FUORI:
		if v.begins_with(c):
			return MAI
	var p: PackedStringArray = v.split("/")
	match p[0]:
		"mezzi":
			# schede e licenze restano in partenza: menu e nucleo leggono quelle di tutti
			if p.size() > 3 and not p[3].ends_with(".json") and p[1] != "ordigni":
				# f4f_lontano_wake-1941_colore_telefono.webp: le livree storiche hanno l'anno nel nome
				var nome: PackedStringArray = p[3].get_basename().trim_suffix("_telefono").split("_")
				if p[1] == "aerei" and nome[-1] == "colore" and nome[-2].contains("-"):
					return livrea(p[2], nome[-2])
				return _mezzo(p[1], StringName(p[2]))
		"effetti":
			if v.begins_with("effetti/rottami/maglie/"):
				if not p[3].get_basename().ends_with("_telefono"):
					return MAI
				return _mezzo("aerei", StringName(p[3].get_basename().trim_suffix("_telefono")))
		"dati":
			if p[1] == "mappe" and v.get_extension() == "bin":
				return StringName("mappa-" + p[2].get_basename())
		"isole":
			if p[1] == "dati" and p.size() > 3:
				return StringName("mappa-" + p[2])
		"personaggi":
			if p[1] == "voci" and p.size() > 3 and p[3].begins_with("op"):
				return StringName("voci-" + p[3].get_slice("_", 0))
			# chi parla al briefing: due volti da 7 MB, e a ogni missione ne serve uno (Scorta.volto)
			if p.size() > 2 and p[1] in VOLTI:
				return StringName("volti-" + p[1])
	return PARTENZA


static func _mezzo(cartella: String, id: StringName) -> StringName:
	return PARTENZA if cartella == "aerei" and id in IN_CASA else StringName("%s-%s" % [cartella, id])
