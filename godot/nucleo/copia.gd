class_name Copia
extends RefCounted
## Il ritratto di una partita in un istante: una copia intera, che da lì va avanti identica. Serve ai punti di ripresa.
## Copia ogni oggetto del nucleo campo per campo, tenendo i legami (chi insegue chi). Le tabelle che nessuno cambia in volo si
## condividono. Regola che ne segue: nel nucleo ogni costruttore si può chiamare senza argomenti, e un Dictionary senza tipi è
## un dato letto da un file (si condivide), quello con i tipi è stato di gioco (si copia).

## i tipi che non si copiano da soli: oggetti, elenchi, tabelle e file di numeri
const COMPOSTI: int = 1 << TYPE_OBJECT | 1 << TYPE_ARRAY | 1 << TYPE_DICTIONARY | 1 << TYPE_PACKED_BYTE_ARRAY | 1 << TYPE_PACKED_INT32_ARRAY | 1 << TYPE_PACKED_INT64_ARRAY \
		| 1 << TYPE_PACKED_FLOAT32_ARRAY | 1 << TYPE_PACKED_FLOAT64_ARRAY | 1 << TYPE_PACKED_STRING_ARRAY | 1 << TYPE_PACKED_VECTOR2_ARRAY | 1 << TYPE_PACKED_VECTOR3_ARRAY
const LEGATI: int = 1 << TYPE_OBJECT | 1 << TYPE_ARRAY | 1 << TYPE_DICTIONARY      ## quelli che dentro possono averne altri

static var _campi: Dictionary[Script, Array] = {}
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
	for campo: StringName in _campi_di(s, o):
		var v: Variant = o.get(campo)
		if (COMPOSTI >> typeof(v)) & 1:              # numeri, vettori e nomi si copiano da soli: chiamare una funzione per ognuno costerebbe il doppio
			v = _valore(v, fatti)
		n.set(campo, v)
	return n


static func _campi_di(s: Script, o: RefCounted) -> Array:
	if not _campi.has(s):
		var t: Array[StringName] = []
		for p: Dictionary in o.get_property_list():
			if (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
				t.append(StringName(p["name"]))
		_campi[s] = t
	return _campi[s]


static func _valore(v: Variant, fatti: Dictionary[int, RefCounted]) -> Variant:
	match typeof(v):
		TYPE_OBJECT:
			return _oggetto(v as RefCounted, fatti)
		TYPE_ARRAY:
			var a: Array = (v as Array).duplicate()
			if a.is_typed() and not (LEGATI >> a.get_typed_builtin()) & 1:
				return a
			for i: int in a.size():
				if (LEGATI >> typeof(a[i])) & 1:
					a[i] = _valore(a[i], fatti)
			return a
		TYPE_DICTIONARY:
			var d: Dictionary = v
			if not d.is_typed():
				return d
			d = d.duplicate()
			for k: Variant in d:
				if (LEGATI >> typeof(d[k])) & 1:
					d[k] = _valore(d[k], fatti)
			return d
		TYPE_PACKED_BYTE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, \
				TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY:
			@warning_ignore("unsafe_method_access")
			return v.duplicate()
	return v
