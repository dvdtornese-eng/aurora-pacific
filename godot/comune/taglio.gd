class_name Taglio
extends RefCounted
## In quale pacchetto del browser sta ogni file del progetto: PARTENZA, MAI o un nome (aerei-f4f, navi-akagi, mappa-midway,
## voci-op3-m1). La usano il gioco (Pacchetti) e lo strumento che taglia (strumenti/pacchetti/dividi.gd), che gira da solo: per questo
## qui non si nomina nessun'altra classe.

const PARTENZA: StringName = &""
## ciò che nel browser non serve mai: gli strumenti che filmano il trailer e quelli che cuociono i dati, e le versioni piene di ciò
## che lì si usa sempre in quella leggera (volti, rottami)
const MAI: StringName = &"mai"

## gli aerei che stanno già nel pacchetto di partenza: il menu si apre nell'hangar e almeno uno lì dentro ci deve essere
const IN_CASA: Array[StringName] = [&"f6f"]
const VOLTI: Array[String] = ["pilota-usa", "pilota-giap"]
const FUORI: Array[String] = ["effetti/trailer/", "strumenti/", "prove/", "isole/cuoci/", "oceano/cuoci/"]


## il pacchetto di un file del progetto: PARTENZA, MAI o un nome (aerei-f4f, navi-akagi, mappa-midway, voci-op3-m1)
static func di(via: String) -> StringName:
	var v: String = via.trim_prefix("res://")
	for c: String in FUORI:
		if v.begins_with(c):
			return MAI
	var p: PackedStringArray = v.split("/")
	match p[0]:
		"mezzi":
			# schede e licenze restano in partenza: menu e nucleo leggono quelle di tutti
			if p[1] == "citta" and p.size() > 3:      # le case di una città stanno con la sua mappa
				return StringName("mappa-" + p[2])
			if p.size() > 3 and not p[3].ends_with(".json") and p[1] != "ordigni":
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
			if p.size() == 3 and p[1] in VOLTI and p[2].trim_prefix(p[1]) in [".glb", "_colore.webp", "_normali.webp", "_orm.webp"]:
				return MAI
	return PARTENZA


static func _mezzo(cartella: String, id: StringName) -> StringName:
	return PARTENZA if cartella == "aerei" and id in IN_CASA else StringName("%s-%s" % [cartella, id])
