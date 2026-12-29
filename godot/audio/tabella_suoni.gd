class_name TabellaSuoni
extends RefCounted
## audio/suoni.json letto in classi tipizzate: quale file fa quale suono e quale evento fa quali suoni.

const VIA: String = "res://audio/suoni.json"

var grezza: Dictionary = {}
var schede: Dictionary[StringName, SchedaSuono] = {}
var eventi: Dictionary[StringName, Dictionary] = {}
var muti: Dictionary[StringName, String] = {}
var errori: PackedStringArray = PackedStringArray()

static var _unica: TabellaSuoni


static func unica() -> TabellaSuoni:
	if _unica == null:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(VIA))
		_unica = da_dizionario(d as Dictionary if d is Dictionary else {})
		for e: String in _unica.errori:
			push_error("suoni.json: " + e)
	return _unica


static func da_dizionario(d: Dictionary) -> TabellaSuoni:
	var t: TabellaSuoni = TabellaSuoni.new()
	t.grezza = d
	var cartella: String = d.get("cartella", "res://audio/suoni/")
	var suoni: Dictionary = d.get("suoni", {})
	for nome: String in suoni:
		t.schede[StringName(nome)] = SchedaSuono.da(StringName(nome), suoni[nome], cartella, t.errori)
	var righe: Dictionary = d.get("eventi", {})
	for nome: String in righe:
		var riga: Dictionary = righe[nome]
		t.eventi[StringName(nome)] = riga
		var chiavi: Array = riga.get("suoni", []) + riga.get("lontano", []) + riga.get("su_di_me", []) + riga.get("a_vuoto", []) + riga.get("da_me", []) + riga.get("ai_miei", []) + riga.get("scoppia", [])
		for per_nome: String in ["per_nome", "su_di_me_per_nome", "ai_miei_per_nome"] as Array[String]:
			for altre: Array in (riga.get(per_nome, {}) as Dictionary).values():
				chiavi += altre
		for k: String in chiavi:
			if not t.schede.has(StringName(k)):
				t.errori.append("evento %s: il suono «%s» non c'è" % [nome, k])
		if not riga.has("speciale") and chiavi.is_empty():
			t.errori.append("evento %s: riga vuota" % nome)
	var zitti: Dictionary = d.get("eventi_muti", {})
	for nome: String in zitti:
		t.muti[StringName(nome)] = zitti[nome]
	return t


## legge adesso tutti i file: prima di volare, così il primo sparo non aspetta il disco
func carica() -> void:
	for s: SchedaSuono in schede.values():
		s.flussi.size()


## i tipi di evento (i nomi di Evento.Tipo) che non hanno né un suono né la ragione per non averlo, o li hanno tutti e due
func mancanti(tipi: PackedStringArray) -> PackedStringArray:
	var fuori: PackedStringArray = PackedStringArray()
	for nome: String in tipi:
		if eventi.has(StringName(nome)) == muti.has(StringName(nome)):
			fuori.append(nome)
	return fuori


func scheda(nome: StringName) -> SchedaSuono:
	if not schede.has(nome):
		push_error("suono sconosciuto: " + nome)
		return null
	return schede[nome]
