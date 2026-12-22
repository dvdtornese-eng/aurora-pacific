class_name Copia
extends RefCounted
## Il ritratto di una partita in un istante: una copia intera, che da lì va avanti identica. Serve ai punti di ripresa.
## Copia ogni oggetto del nucleo campo per campo, tenendo i legami (chi insegue chi). Le tabelle che nessuno cambia in volo si
## condividono. Regola che ne segue: nel nucleo ogni costruttore si può chiamare senza argomenti, e un Dictionary senza tipi è
## un dato letto da un file (si condivide), quello con i tipi è stato di gioco (si copia).

static var _campi: Dictionary[Script, PackedStringArray] = {}
static var _condivisi: Array[Script] = [MondoSim, GrigliaQuote, Armi, Armi.Arma, Sagome, Sagome.Sagoma, SchedeVolo.Scheda]


static func di(o: RefCounted) -> RefCounted:
	var fatti: Dictionary[int, RefCounted] = {}
	return _oggetto(o, fatti)


static func _oggetto(o: RefCounted, fatti: Dictionary[int, RefCounted]) -> RefCounted:
	if o == null:
		return null
	var id: int = o.get_instance_id()
	if fatti.has(id):
		return fatti[id]
	var s: GDScript = o.get_script() as GDScript
	if s in _condivisi:
		return o
	var n: RefCounted = s.new() as RefCounted
	fatti[id] = n
	for campo: String in _campi_di(s, o):
		n.set(campo, _valore(o.get(campo), fatti))
	return n


static func _campi_di(s: Script, o: RefCounted) -> PackedStringArray:
	if not _campi.has(s):
		var t: PackedStringArray = PackedStringArray()
		for p: Dictionary in o.get_property_list():
			if (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
				t.append(p["name"])
		_campi[s] = t
	return _campi[s]


static func _valore(v: Variant, fatti: Dictionary[int, RefCounted]) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			return _oggetto(v as RefCounted, fatti)
		TYPE_ARRAY:
			var a: Array = (v as Array).duplicate()
			for i: int in a.size():
				if typeof(a[i]) in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
					a[i] = _valore(a[i], fatti)
			return a
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if not d.is_typed():
				return d
			d = d.duplicate()
			for k: Variant in d:
				if typeof(d[k]) in [TYPE_OBJECT, TYPE_ARRAY, TYPE_DICTIONARY]:
					d[k] = _valore(d[k], fatti)
			return d
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, \
				TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY:
			@warning_ignore("unsafe_method_access")
			return v.duplicate()
	return v
