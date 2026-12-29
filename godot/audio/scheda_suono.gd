class_name SchedaSuono
extends RefCounted
## Una riga di «suoni» in audio/suoni.json.

var chiave: StringName = &""
var vie: PackedStringArray = []
## i file, letti la prima volta che servono: la tabella si apre già nel menu (il clic dei tasti), e nel browser i suoni della battaglia
## arrivano dopo. Chi vola li chiama tutti insieme (TabellaSuoni.carica)
var flussi: Array[AudioStream] = []:
	get:
		if flussi.is_empty():
			flussi = _leggi()
		return flussi
var bus: StringName = &"Effetti"
var db: float = 0.0
var db_var: float = 0.0
var tono: float = 1.0       ## altezza di partenza
var tono_var: float = 0.0
var unit: float = 60.0      ## m: distanza di riferimento
var max_m: float = 5000.0   ## m: oltre non si sente
var priorita: int = 50
var insieme: int = 8        ## copie al massimo nello stesso momento
var pausa: float = 0.0      ## s minimi fra due partenze
var pausa_var: float = 0.0  ## s in più, a caso ogni volta
var anello: bool = false
var chiaro: bool = false     ## un allarme: l'aria non gli toglie gli acuti, si sente da lontano
var sempre: bool = false     ## l'allarme dei tuoi: si sente a ogni distanza, dalla sua direzione, e la distanza lo abbassa poco


static func da(nome: StringName, d: Dictionary, cartella: String, errori: PackedStringArray) -> SchedaSuono:
	var s: SchedaSuono = SchedaSuono.new()
	s.chiave = nome
	s.bus = StringName(d.get("bus", "Effetti"))
	s.db = d.get("db", 0.0)
	s.db_var = d.get("db_var", 0.0)
	s.tono = d.get("tono", 1.0)
	s.tono_var = d.get("tono_var", 0.0)
	s.unit = d.get("unit", 60.0)
	s.max_m = d.get("max", 5000.0)
	s.priorita = int(d.get("priorita", 50))
	s.insieme = int(d.get("insieme", 8))
	s.pausa = d.get("pausa", 0.0)
	s.pausa_var = d.get("pausa_var", 0.0)
	s.anello = d.get("anello", false)
	s.chiaro = d.get("chiaro", false)
	s.sempre = d.get("sempre", false)
	if not BusAudio.NOMI.has(s.bus):
		errori.append("%s: bus sconosciuto «%s»" % [nome, s.bus])
	for f: String in d.get("file", []):
		var via: String = cartella + (f if f.get_extension() != "" else f + ".ogg")
		if not ResourceLoader.exists(via) and not Pacchetti.deve_arrivare(via):
			errori.append("%s: manca %s" % [nome, via])
			continue
		s.vie.append(via)
	if s.vie.is_empty():
		errori.append("%s: nessun file" % nome)
	return s


func _leggi() -> Array[AudioStream]:
	var letti: Array[AudioStream] = []
	for via: String in vie:
		var flusso: AudioStream = null if Pacchetti.deve_arrivare(via) else load(via) as AudioStream
		if flusso == null:
			continue
		if anello and flusso is AudioStreamWAV:
			var w: AudioStreamWAV = flusso as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = int(roundf(w.get_length() * w.mix_rate))
		elif anello:
			flusso.set(&"loop", true)
		letti.append(flusso)
	return letti


func duplicate_scheda() -> SchedaSuono:
	var s: SchedaSuono = SchedaSuono.new()
	for p: Dictionary in get_property_list():
		if p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			s.set(p["name"], get(p["name"]))
	return s
