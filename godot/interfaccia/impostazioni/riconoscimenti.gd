class_name Riconoscimenti
extends RefCounted
## La scheda dei riconoscimenti: chi ha fatto che cosa, per autore e licenza, senza nomi di file né note di lavoro.
## Il registro completo restano i RISORSE.json: qui sta ciò che chi gioca deve poter leggere. Un autore o un lavoro
## CC BY nuovo va aggiunto alle tabelle qui sotto, altrimenti prova_impostazioni si ferma.

const SALTA: Array[String] = ["res://.godot", "res://uscite"]
## le licenze Creative Commons chiedono il collegamento al testo (CC BY) e conviene anche per CC0; OFL, Apache: lo stesso
const LICENZE: Array = [
	["CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"],
	["CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"],
	["SIL OFL 1.1", "https://openfontlicense.org"],
	["Apache 2.0", "https://www.apache.org/licenses/LICENSE-2.0"],
]
const SF: String = "https://sketchfab.com/3d-models/"
## [autore, [[titolo, pagina], …]]: CC BY chiede autore, titolo, licenza, collegamento e se è stato modificato
const MODELLI_BY: Array = [
	["helijah", [["Grumman F6F Hellcat", SF + "42881a522d6a4e6396e8318bba70165d"],
		["Douglas TBD Devastator", SF + "douglas-tbd-devastator-5e8ae7e285d74f59b77fcbbd6a351f96"],
		["Aichi D3A 'Val'", SF + "aichi-d3a-val-6f47d38de28b4a879481850b68bca501"],
		["Nakajima B5N \"Kate\"", SF + "030b98bbffd6481ebc86f6133e42ebcd"],
		["Grumman TBM Avenger", SF + "4db814ed356a498cabe4badafd06ff6c"],
		["Vought Corsair IV / FG-1A", SF + "2ef3b38bdaad481295c7ef05910188f2"]]],
	["Kohl 3D (rojatsu)", [["Grumman F4F Wildcat Airplane", SF + "grumman-f4f-wildcat-airplane-ac26b8bf6be44ba7b903ca7fbdedf7e4"]]],
	["Swonky55", [["LVT-4 Water Buffalo", SF + "lvt-4-water-buffalo-e1fcd16d71d54923b6761f9495e7353b"]]],
	["jokesforboats", [["Tiny Tim Rocket", SF + "tiny-tim-rocket-79ce5209fb184708b21d92a91a7eee02"]]],
	["abhinab.das000", [["Nakajima B5N 'Kate' Bomber", SF + "nakajima-b5n-kate-bomber-4841dee6b37b430baa82ee9229daec59"]]],
	["snrnsrk5", [["Type 97 Chi-Ha", SF + "type-97-chi-ha-d3568f32ec4440848e243e4b893a8ba6"]]],
	["JesperLandin", [["Type 95 Ha-Go", SF + "9ebd80d2ea12441dae8e41ad695d939d"]]],
	["Dezryelle", [["Low Poly M4A3(75)W Sherman Tank", SF + "0d5533e114bf4849bc8c9213e4ee9cf9"]]],
	["BedoyaCamilo", [["Willys MB Jeep Low Poly", SF + "1320959ea88c445fbe3add44e02411d3"]]],
	["Celezt", [["North American T-28 Trojan", SF + "north-american-t-28-trojan-edde4f8b63164e4fa1138fde42619234"]]],
	["jkillgore", [["Shinden fighter airplane", SF + "shinden-fighter-airplane-0265d202c69f4c5d85c79f7d8a7a38cf"]]],
	["GoldbergR", [["M2 Browning (Low-Poly)", SF + "m2-browning-low-poly-b3ccf9641d474e7fa928cce6dcfc30ae"]]],
	["JZHU", [["Fletcher", SF + "5cddc3309139413e8c08462c8741b884"]]],
	["kikuzukikai", [["IJN Destroyer Kikuzuki", SF + "8fbabfa8525f44b185980d26bd3c9475"]]],
	["everlasting17th", [["Type 92 (Lewis) aircraft machine gun", SF + "16fa605f24334ff3803a73a5e984d6d8"]]],
]
const MAC: String = "https://incompetech.com/music/royalty-free/index.html?isrc="
const MUSICHE: Array = [["At Launch", MAC + "USUAN1100539"], ["Americana", MAC + "USUAN1200092"],
	["Exciting Trailer", MAC + "USUAN1100494"], ["Five Armies", MAC + "USUAN1100875"], ["For the Fallen", MAC + "USUAN1100704"],
	["Heroic Age", MAC + "USUAN1100848"], ["The Escalation", MAC + "USUAN1400041"], ["Thaxted (Holst)", MAC + "USUAN1100051"]]
## CC0: nessun obbligo, li ringraziamo lo stesso
const MODELLI_CC0: Array[String] = ["mgg8", "Ghostface", "theanh75", "dom111", "ibanezhcu", "rg6166328", "SonicBadger796",
	"brave_thistle598", "lucasmedeirosanjo", "quyngaihotran", "humble_fern904", "rtbill2770", "A1einater", "Marlowe Barlow",
	"Fiona Ford", "federic20", "msbsbkdjmkhshsowk", "hogemin", "Rob Tuytel", "Rico Cilliers", "Poly Haven"]
const SUONI: Array[String] = ["USC Optical Sound Effects Library", "Craig Smith", "craigsmith", "squashy555"]
## il codice e i programmi di altri, con la loro riga di diritti
const ALTRI: Array[String] = ["ez-tree © Daniel Greenheck · MIT", "AgX © Benjamin Wrensch · MIT",
	"Godot Engine © Juan Linietsky, Ariel Manzur & contributors · MIT",
	"Jolt Physics © Jorrit Rouwe · MIT", "FreeType © The FreeType Project · FTL"]
const MAPPE: String = "United States 3DEP (formerly NED) and global GMTED2010 and SRTM terrain data courtesy of the U.S. Geological Survey; Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration."


## ogni voce di ogni RISORSE.json, con la cartella da cui viene
static func risorse(cartella: String = "res://") -> Array[Dictionary]:
	var t: Array[Dictionary] = []
	if cartella.trim_suffix("/") in SALTA:
		return t
	var via: String = cartella.path_join("RISORSE.json")
	if FileAccess.file_exists(via):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(via))
		if d is Dictionary:
			for r: Variant in (d as Dictionary).get("risorse", []):
				if r is Dictionary and (r as Dictionary).has("file"):
					var v: Dictionary = (r as Dictionary).duplicate()
					v["cartella"] = cartella.trim_prefix("res://")
					t.append(v)
	for sotto: String in DirAccess.get_directories_at(cartella):
		if not sotto.begins_with("."):
			t.append_array(risorse(cartella.path_join(sotto)))
	return t


## chi è accreditato nella scheda: la prova controlla che ogni autore dei RISORSE.json sia fra questi
static func nomi() -> PackedStringArray:
	var t: PackedStringArray = ["Kevin MacLeod", "Davide Tornese", "Meshy", "Qwen3-TTS", "Paweł Kuna", "Project Authors",
		"Vernon Adams", "Benjamin Wrensch", "Juan Linietsky", "U.S. Geological Survey", "ez-tree", "Aurora Pacific"]
	for g: Array in MODELLI_BY:
		t.append(str(g[0]).get_slice(" (", 0))
	t.append_array(PackedStringArray(MODELLI_CC0))
	t.append_array(PackedStringArray(SUONI))
	return t


static func _pulito(s: String) -> String:
	return s.replace("[", "[lb]")   # le parentesi quadre del testo non sono comandi di formattazione


static func _link(pagina: String, testo: String) -> String:
	return "[url=%s]%s[/url]" % [pagina, _pulito(testo)]


static func _titolo(chiave: String) -> String:
	return "[color=#%s]%s[/color]" % [TemaUI.AMBRA.to_html(false), _pulito(Traduzioni.t(chiave).to_upper())]


static func testo_risorse() -> String:
	var modificato: String = Traduzioni.t("Modified for this game")
	var t: PackedStringArray = [_titolo("3D models"), "CC BY 4.0 · %s" % modificato]
	for g: Array in MODELLI_BY:
		var lavori: PackedStringArray = []
		for l: Array in g[1]:
			lavori.append(_link(str(l[1]), str(l[0])))
		t.append("%s: %s" % [str(g[0]), " · ".join(lavori)])
	t.append("CC0 · %s\n%s" % [Traduzioni.t("Free works, with thanks"), ", ".join(PackedStringArray(MODELLI_CC0))])
	t.append("Davide Tornese\nModels created with Meshy – CC BY 4.0 License")

	var brani: PackedStringArray = []
	for b: Array in MUSICHE:
		brani.append(_link(str(b[1]), str(b[0])))
	t.append_array(PackedStringArray(["\n" + _titolo("Music"), "Kevin MacLeod (incompetech.com) · CC BY 4.0 · %s" % modificato, " · ".join(brani)]))

	t.append_array(PackedStringArray(["\n" + _titolo("Sound and voices"), "USC Optical Sound Effects Library (Craig Smith), craigsmith, squashy555 · CC0",
		"Qwen3-TTS · Apache 2.0"]))

	t.append("\n" + _titolo("Fonts and icons"))
	var avvisi: Dictionary[String, String] = {}   # la riga di diritti di ogni carattere e icona, una volta sola
	for r: Dictionary in risorse():
		if r.has("avviso"):
			avvisi[str(r["avviso"])] = str(r.get("licenza", "")).replace("OFL-1.1", "SIL OFL 1.1")
	for a: String in avvisi:
		t.append("%s · %s" % [_pulito(a), avvisi[a]])

	t.append_array(PackedStringArray(["\n" + _titolo("Maps"), _pulito(MAPPE)]))

	t.append("\n" + _titolo("Licenses"))
	for l: Array in LICENZE:
		t.append("%s: %s" % [str(l[0]), _link(str(l[1]), str(l[1]).trim_prefix("https://").trim_prefix("www.").trim_suffix("/"))])
	t.append("\n".join(PackedStringArray(ALTRI)))
	t.append(Traduzioni.t("Everything else was made for this game."))
	return "\n\n".join(t)


static func testo_motore() -> String:
	var righe: PackedStringArray = ["Godot Engine", "", Engine.get_license_text().strip_edges()]
	for c: Dictionary in Engine.get_copyright_info():
		var licenze: Dictionary[String, bool] = {}
		var diritti: Dictionary[String, bool] = {}
		for parte: Dictionary in c["parts"]:
			licenze[str(parte["license"])] = true
			for d: String in parte["copyright"]:
				diritti[d] = true
		righe.append("\n%s · %s\n© %s" % [c["name"], ", ".join(licenze.keys()), "\n© ".join(diritti.keys())])
	var testi: Dictionary = Engine.get_license_info()
	for nome: String in testi:
		righe.append("\n—— %s ——\n%s" % [nome, str(testi[nome]).strip_edges()])
	return _pulito("\n".join(righe))


static func tutto() -> String:
	return "%s\n\n\n%s\n\n%s" % [testo_risorse(), _titolo("Game engine"), testo_motore()]
