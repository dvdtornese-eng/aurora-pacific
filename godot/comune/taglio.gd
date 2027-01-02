class_name Taglio
extends RefCounted
## In quale pacchetto del browser sta ogni file del progetto: PARTENZA, VOLO, MAI o un nome (aerei-f4f, livrea-f4f_wake-1941,
## navi-akagi, mappa-midway, voci-op3-m1). Le immagini di un mezzo stanno a parte, in due misure (aerei-f4f-piene, aerei-f4f-ridotte). La usano il gioco (Pacchetti) e lo strumento che taglia (strumenti/pacchetti/dividi.gd), che gira da solo: per questo
## qui non si nomina nessun'altra classe.

const PARTENZA: StringName = &""
## ciò che menu e hangar non usano e ogni missione sì: mare, cielo, nuvole, scoppi, suoni di battaglia, piloti. Arriva mentre si guarda
## il menu (Pacchetti.anticipa): chi apre il gioco aspetta solo ciò che vede
const VOLO: StringName = &"volo"
## lo stesso, in pezzi per argomento: un aggiornamento che tocca un suono o un effetto fa riscaricare quel pezzo, non tutti i 24 MB
const PARTI_DEL_VOLO: Array[StringName] = [VOLO, &"volo-mare", &"volo-cielo", &"volo-effetti", &"volo-suoni", &"volo-piloti"]
## cartella → pezzo; ciò che non è elencato sta nel primo
const PEZZI: Dictionary[String, StringName] = {"oceano/": &"volo-mare", "nuvole/": &"volo-cielo", "cielo/": &"volo-cielo",
		"effetti/": &"volo-effetti", "audio/": &"volo-suoni", "personaggi/": &"volo-piloti"}
## le battute recitate che valgono per tutte le missioni esistono in inglese e in giapponese: si sente solo la parte di chi vola
const COMUNI: Array[String] = ["radio_", "comune_"]
## ciò che serve solo alle missioni di campagna (le frasi dei briefing, la radio di Honolulu): una battaglia libera non lo scarica
const CAMPAGNA: StringName = &"campagna"
const SOLO_CAMPAGNA: Array[String] = ["personaggi/voci/battute.json", "audio/suoni/radio_honolulu.ogg"]
## i sottotitoli della radio e dei briefing: un pacchetto per lingua, e scende solo quella di chi gioca (li aggiunge Traduzioni.voci
## appena il pacchetto c'è)
const SOTTOTITOLI: String = "lingue/voci."
const SOLO_IN_VOLO: Array[String] = ["oceano/", "nuvole/", "cielo/", "effetti/", "isole/", "personaggi/", "mezzi/ordigni/", "audio/suoni/", "mezzi/materiali/abitacolo_", "mezzi/armi/"]
## di quelle cartelle viaggia ciò che pesa; script, scene, shader e tabelle restano in partenza, perché il gioco li cita dappertutto
const PESANTI: Array[String] = ["png", "webp", "jpg", "bin", "glb", "res", "ogg", "wav"]
## i suoni del menu
const SUONI_DEL_MENU: Array[String] = ["musica_menu", "ui_"]
## ciò che nel browser non serve mai: gli strumenti che filmano il trailer e quelli che cuociono i dati, e le versioni piene di ciò
## che lì si usa sempre in quella leggera (rottami)
const MAI: StringName = &"mai"

## le immagini dei mezzi («…_telefono.webp» e il gemello ridotto che scrive strumenti/pacchetti/ridotte.mjs) viaggiano in un pacchetto
## a parte dai modelli: piene per il proprio aereo e per computer e tablet, ridotte (metà lato) sul telefono per tutti gli altri
const PIENE: String = "-piene"
const RIDOTTE: String = "-ridotte"
## anche il modello da lontano di un mezzo (la sagoma, coi suoi colori) sta da solo: è piccolo e arriva prima del decollo, così chi non
## ha ancora quello intero si vede comunque e si colpisce (avvio/rifornimento.gd fa arrivare il resto in volo)
const LONTANO: String = "-lontano"
const CON_IMMAGINI: Array[String] = ["aerei", "navi", "edifici", "terra"]

## gli aerei che stanno già nel pacchetto di partenza: il menu si apre nell'hangar e almeno uno lì dentro ci deve essere
const IN_CASA: Array[StringName] = [&"f6f"]
const VOLTI: Array[String] = ["pilota-usa", "pilota-giap"]
## e nel browser l'attesa la copre la pagina, col video di presentazione: il suo fondo non lo vedrebbe nessuno
const FUORI: Array[String] = ["effetti/trailer/", "strumenti/", "prove/", "isole/cuoci/", "oceano/cuoci/", "interfaccia/attesa/fondo_"]


## il pacchetto con i colori di una livrea storica. L'aereo viaggia con quella di serie, le altre le scarica solo chi le indossa: con le
## sue quattro livree addosso il Wildcat pesava quasi il doppio (22/12)
static func livrea(aereo: String, quale: String) -> StringName:
	return StringName("livrea-%s_%s" % [aereo, quale])


## un pacchetto e, se è di un mezzo, quelli che gli servono per vederlo: la sagoma (le livree hanno la loro dentro) e le immagini
## nella misura chiesta
static func con_immagini(n: StringName, ridotte: bool = false) -> Array[StringName]:
	var t: Array[StringName] = [n]
	var s: String = n
	if s.ends_with(LONTANO) or s.ends_with(PIENE) or s.ends_with(RIDOTTE):
		return t
	var mezzo: bool = CON_IMMAGINI.any(func(c: String) -> bool: return s.begins_with(c + "-"))
	if mezzo:
		t.append(StringName(s + LONTANO))
	if mezzo or s.begins_with("livrea-"):
		t.append(StringName(s + (RIDOTTE if ridotte else PIENE)))
	return t


## il pacchetto di un file del progetto: PARTENZA, VOLO, MAI o un nome (aerei-f4f, navi-akagi, mappa-midway, voci-op3-m1, volti-pilota-usa)
static func di(via: String) -> StringName:
	var v: String = via.trim_prefix("res://")
	if v in SOLO_CAMPAGNA:
		return CAMPAGNA
	if v.begins_with(SOTTOTITOLI):
		return StringName("lingua-" + v.get_slice(".", 1))
	var n: StringName = _di(v)
	return _parte_del_volo(v) if n == PARTENZA and _solo_in_volo(v) else n


static func _parte_del_volo(v: String) -> StringName:
	var p: PackedStringArray = v.split("/")
	if p.size() == 4 and p[1] == "voci" and COMUNI.any(func(c: String) -> bool: return p[3].begins_with(c)):
		return StringName("comuni-" + p[2])
	for c: String in PEZZI:
		if v.begins_with(c):
			return PEZZI[c]
	return VOLO


static func _solo_in_volo(v: String) -> bool:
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
				var base: String = p[3].get_basename()
				var nome: PackedStringArray = base.trim_suffix("_telefono").trim_suffix("_ridotte").split("_")
				var n: StringName = livrea(p[2], nome[-2]) if p[1] == "aerei" and nome[-1] == "colore" and nome[-2].contains("-") else _mezzo(p[1], StringName(p[2]))
				var misura: String = PIENE if base.ends_with("_telefono") else RIDOTTE if base.ends_with("_ridotte") else ""
				if base == p[2] + "_lontano" or base == p[2] + "_lontano_colore":
					misura = LONTANO
				if misura == "" or not p[1] in CON_IMMAGINI:
					return n
				# chi sta già in partenza ha tutto con sé: il gemello ridotto non lo scarica nessuno
				if n == PARTENZA:
					return MAI if misura == RIDOTTE else PARTENZA
				return StringName(n + misura)
			# sedili, mensole e comandi di una nazione: stesse immagini per tutti i suoi aerei (InterniAereo), li chiede Scorta con l'aereo
			if p[1] == "materiali" and p.size() == 3 and p[2].begins_with("interni_"):
				return StringName("interni-" + p[2].get_slice("_", 1))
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
