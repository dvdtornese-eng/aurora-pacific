extends Prova
## Le frasi del gioco nelle sette lingue: dizionario, buchi, cambio in corsa, caratteri.

const CAMPAGNA: String = "res://dati/campagna/testi/"
const SENZA_NOME: Array[String] = ["io"]     ## i pensieri di chi vola: nei sottotitoli non serve dire chi è


func prova_frasi_e_buchi() -> void:
	Traduzioni.imposta("it")
	uguale(Traduzioni.t("Guns level {} of {}", [2, 4]).contains("{"), false, "nessun buco vuoto")
	verifica(Traduzioni.t("Guns level {} of {}", [2, 4]) != "Guns level 2 of 4", "la frase coi pezzi è tradotta")
	Traduzioni.imposta("en")
	uguale(Traduzioni.t("Guns level {} of {}", [2, 4]), "Guns level 2 of 4", "inglese coi pezzi")


func prova_ogni_lingua_ha_ogni_frase() -> void:
	var base: Translation = load("res://lingue/%s.en.translation" % "testi") as Translation
	var chiavi: PackedStringArray = base.get_message_list()
	verifica(chiavi.size() > 2000, "le frasi ci sono: %d" % chiavi.size())
	for g: String in Traduzioni.GRUPPI:
		if not ResourceLoader.exists("res://lingue/%s.en.translation" % g):
			continue
		var inglese: Translation = load("res://lingue/%s.en.translation" % g) as Translation
		verifica(inglese.get_message_list().size() > 0, "%s: elenco delle frasi vuoto (nel .csv.import serve compress=0)" % g)
		for l: String in Traduzioni.LINGUE:
			var t: Translation = load("res://lingue/%s.%s.translation" % [g, l]) as Translation
			for chiave: String in inglese.get_message_list():
				var frase: String = t.get_message(chiave)
				verifica(not frase.is_empty(), "%s, %s: manca «%s»" % [g, l, chiave.left(50)])
				for i: int in chiave.count("{}"):
					verifica(frase.contains("{%d}" % i), "%s, %s: manca il pezzo %d in «%s»" % [g, l, i, chiave.left(50)])


## 23/12: «OPEN BATTLE» stava in due elenchi, con due traduzioni, e nel menu la Battaglia aperta e quella libera avevano lo stesso nome
func prova_ogni_volo_ha_il_suo_nome() -> void:
	for l: String in Traduzioni.LINGUE:
		var viste: Dictionary[String, String] = {}
		for g: String in Traduzioni.GRUPPI:
			if not ResourceLoader.exists("res://lingue/%s.%s.translation" % [g, l]):
				continue
			var t: Translation = load("res://lingue/%s.%s.translation" % [g, l]) as Translation
			for chiave: String in t.get_message_list():
				var frase: String = t.get_message(chiave)
				verifica(viste.get(chiave, frase) == frase, "%s: «%s» ha due traduzioni, «%s» e «%s»" % [l, chiave.left(40), viste.get(chiave, ""), frase])
				viste[chiave] = frase
		var nomi: Dictionary[String, StringName] = {}
		for m: StringName in SceltaVolo.NOMI_MODALITA:
			var nome: String = viste.get(SceltaVolo.NOMI_MODALITA[m], "")
			verifica(not nome.is_empty(), "%s: manca il nome di «%s»" % [l, m])
			verifica(not nomi.has(nome), "%s: «%s» e «%s» si chiamano tutte e due «%s»" % [l, nomi.get(nome, &""), m, nome])
			nomi[nome] = m


func prova_cambio_in_corsa() -> void:
	Traduzioni.imposta("de")
	uguale(TranslationServer.get_locale(), "de", "la lingua di Godot segue")
	Traduzioni.imposta("en")
	uguale(Traduzioni.rosa(), "NESW", "rosa dei venti")


func prova_i_caratteri_ci_sono() -> void:
	for l: String in Traduzioni.LINGUE:
		Traduzioni.imposta(l)
		var mancano: Dictionary[String, bool] = {}
		for g: String in Traduzioni.GRUPPI:
			if not ResourceLoader.exists("res://lingue/%s.%s.translation" % [g, l]):
				continue
			var t: Translation = load("res://lingue/%s.%s.translation" % [g, l]) as Translation
			for frase: String in t.get_translated_message_list():
				for c: String in frase:
					if c != "\n" and not _ha(TemaUI.testo(), c.unicode_at(0)):
						mancano[c] = true
		# i testi delle missioni non passano dalle traduzioni: briefing, radio e debriefing si leggono dai file della campagna
		for f: String in DirAccess.get_files_at(CAMPAGNA):
			for c: String in _in_lingua(JSON.parse_string(FileAccess.get_file_as_string(CAMPAGNA + f)), l):
				if c != "\n" and not _ha(TemaUI.testo(), c.unicode_at(0)):
					mancano[c] = true
		verifica(mancano.is_empty(), "%s: caratteri senza disegno (strumenti/interfaccia/font_giapponese.py): %s" % [l, "".join(mancano.keys())])
	Traduzioni.imposta("en")


## tutto ciò che un file di testi dice in una lingua, a qualsiasi profondità
static func _in_lingua(x: Variant, l: String, dentro: bool = false) -> String:
	if x is String:
		return x if dentro else ""
	var t: String = ""
	if x is Dictionary:
		for k: String in x:
			t += _in_lingua(x[k], l, dentro or k == l)
	elif x is Array:
		for v: Variant in x:
			t += _in_lingua(v, l, dentro)
	return t


static func _ha(font: Font, codice: int) -> bool:
	if font.has_char(codice):
		return true
	for f: Font in font.fallbacks:
		if _ha(f, codice):
			return true
	return false


## nel browser i sottotitoli arrivano col loro pacchetto, dopo che il menu ha già scelto la lingua: appena ci sono si devono leggere
func prova_i_sottotitoli_arrivano_dopo() -> void:
	Traduzioni.prepara()
	var prima: String = Traduzioni.lingua
	Traduzioni.imposta("it")
	for l: String in Traduzioni.LINGUE:
		TranslationServer.remove_translation(load("res://lingue/voci.%s.translation" % l) as Translation)
	uguale(String(TranslationServer.translate(&"op3-m1_briefing_1")), "op3-m1_briefing_1", "senza pacchetto non c'è la frase")
	Traduzioni._voci.clear()
	Traduzioni.voci()
	verifica(String(TranslationServer.translate(&"op3-m1_briefing_1")).begins_with("Il radar"), "arrivato, la frase è in italiano")
	Traduzioni.imposta(prima)


## lingue/voci.csv si genera dalle battute (strumenti/personaggi/voci.py --csv); i nomi di chi parla sono righe
## aggiunte in fondo: rigenerandolo vanno rimesse
func prova_le_voci_sono_complete_in_sette_lingue() -> void:
	var battute: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://personaggi/voci/battute.json"))["battute"]
	var t: Dictionary[String, Translation] = {}
	for l: String in Traduzioni.LINGUE:
		t[l] = load("res://lingue/voci.%s.translation" % l) as Translation
	var mancate: PackedStringArray = PackedStringArray()
	var frasi: int = 0
	for nome: String in battute:
		var righe: Array = battute[nome].get("frasi", [])
		for i: int in righe.size():
			frasi += 1
			var chiave: String = "%s_%d" % [nome.replace(".", "_"), i + 1]
			for l: String in Traduzioni.LINGUE:
				if String(t[l].get_message(chiave)) != righe[i].get(l, ""):
					mancate.append("%s/%s" % [chiave, l])
	verifica(frasi > 80 and mancate.is_empty(), "%d frasi registrate; diverse dal json: %s" % [frasi, mancate.slice(0, 5)])
	var cfg: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/suoni.json"))["radio"]
	var nomi: Array = (cfg["nomi"] as Dictionary).values()
	for nome: String in nomi:
		for l: String in Traduzioni.LINGUE:
			Traduzioni.imposta(l)
			verifica(_nome_tradotto(nome), "%s: manca il nome «%s»" % [l, nome])
	Traduzioni.imposta("en")


## Davide (29/12): quota in piedi e velocità in nodi. Nessuna frase detta o scritta a chi gioca torna ai metri, ai chilometri
## o ai km/h: piedi, iarde, miglia e nodi. «storia» non va a schermo e resta com'è.
const METRICHE: Dictionary[String, String] = {
	"en": "metres?|meters?|kilometres?|kilometers?|km|km/h|miles an hour",
	"it": "metr[io]|chilometr[io]|km|km/h|all'ora(?! d)",
	"es": "metros?|kil[oó]metros?|km|km/h|por hora",
	"fr": "m[èe]tres?|kilom[èe]tres?|km|km/h",
	"de": "Meter[n]?|Kilometer[n]?|km|km/h",
	"pt": "metros?|quil[oô]metros?|km|km/h|por hora",
}
## in giapponese non ci sono spazi fra le parole; un'altezza («高度» e un numero) si dice sempre coi piedi
const METRICHE_JA: String = "メートル|キロ|時速|km|高度[〇一二三四五六七八九十百千万0-9]++(?!フィート)"
const PESI: Array[String] = ["op1-g1_radio_niente_radio_1"]     ## 17 chili di radio in meno: è un peso, non una distanza
const A_SCHERMO: Array[String] = ["titolo", "luogo", "briefing", "obiettivo", "stella", "debriefing", "fine", "radio", "scritta"]


func prova_niente_metri() -> void:
	var re: Dictionary[String, RegEx] = {}
	for l: String in METRICHE:
		re[l] = RegEx.create_from_string("(?i)(?<!\\p{L})(%s)(?!\\p{L})" % METRICHE[l])
	re["ja"] = RegEx.create_from_string(METRICHE_JA)
	var colpe: PackedStringArray = []
	var frasi: int = 0
	var battute: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://personaggi/voci/battute.json"))["battute"]
	for nome: String in battute:
		var righe: Array = battute[nome]["frasi"]
		for i: int in righe.size():
			var chiave: String = "%s_%d" % [nome, i + 1]
			frasi += 1
			for l: String in Traduzioni.LINGUE:
				if re[l].search(righe[i][l]) != null and not (l == "ja" and chiave in PESI):
					colpe.append("%s/%s" % [chiave, l])
	for file: String in DirAccess.get_files_at(CAMPAGNA):
		if not file.ends_with(".json"):
			continue
		var testi: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CAMPAGNA + file))["testi"]
		for chiave: String in testi:
			if not chiave.get_slice(".", 1) in A_SCHERMO:
				continue
			for r: Dictionary in testi[chiave].get("frasi", [testi[chiave]]):
				frasi += 1
				for l: String in ["en", "it"]:
					if re[l].search(r.get(l, "")) != null:
						colpe.append("%s/%s" % [chiave, l])
	verifica(frasi > 4000 and colpe.is_empty(), "%d frasi guardate; parlano in metri: %s" % [frasi, colpe.slice(0, 8)])
	verifica(re["it"].search("Sali a mille metri.") != null and re["ja"].search("高度二千。") != null, "il controllo vede i metri")
	verifica(re["it"].search("una mitragliera da venti millimetri") == null and re["es"].search("veinte milímetros") == null, "i calibri no")
	Traduzioni.imposta("it")
	uguale(Traduzioni.t("{} knots", [330]), "330 nodi", "la velocità massima dell'hangar è in nodi")
	Traduzioni.imposta("en")


## chi parla in una missione ha un nome nei sottotitoli: il suo («nome» fra le voci dei testi, sette lingue) o quello di sempre
func prova_chi_parla_ha_un_nome_in_ogni_missione() -> void:
	var soliti: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/suoni.json"))["radio"]["nomi"]
	var suoi: int = 0
	for id: StringName in Campagna.giocabili():
		var voci: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/testi/%s.json" % id))["voci"]
		for chi: String in voci:
			if not (voci[chi] as Dictionary).has("nome"):
				verifica(chi in soliti or chi in SENZA_NOME, "%s: «%s» parla senza un nome" % [id, chi])
				continue
			suoi += 1
			for l: String in Traduzioni.LINGUE:
				verifica(not String(voci[chi]["nome"].get(l, "")).is_empty(), "%s: il nome di «%s» manca in %s" % [id, chi, l])
	uguale(Campagna.nome_alla_radio(&"op2-m3", &"silurante", &"it"), "CAPO SILURANTI", "nome di missione")
	uguale(Campagna.nome_alla_radio(&"op3-m1", &"capo", &"it"), "", "senza un nome suo vale quello di sempre")
	verifica(suoi >= 9, "%d nomi di missione" % suoi)


## il nome sta in una delle tabelle del gioco, nella lingua attiva
static func _nome_tradotto(nome: String) -> bool:
	for g: String in Traduzioni.GRUPPI:
		var t: Translation = load("res://lingue/%s.%s.translation" % [g, Traduzioni.lingua]) as Translation
		if t != null and not String(t.get_message(nome)).is_empty():
			return true
	return false
