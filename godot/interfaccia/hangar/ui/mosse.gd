class_name MosseUI
extends RefCounted
## I pezzi del menu che entrano ed escono. Si sposta solo il disegno (`offset_transform_*`): posto, fuoco e tocco restano quelli
## definitivi dal primo istante, così si può già toccare mentre arrivano. Con «meno movimento» compaiono e basta.

const ARRIVO: float = 0.42       ## secondi
const FILA: float = 0.045        ## secondi fra un pezzo e il successivo

## le prove della disposizione lo spengono: lì contano i posti, non il percorso
static var attive: bool = true


static func vive() -> bool:
	return attive and not is_zero_approx(Impostazioni.leggi("accesso/scossa_camera"))


## `da` è lo scostamento di partenza, in unità dell'interfaccia
static func entra(c: Control, da: Vector2, ritardo: float = 0.0, secondi: float = ARRIVO) -> void:
	_ferma(c)
	if not vive() or not c.is_inside_tree():
		_a_posto(c)
		return
	c.offset_transform_enabled = true
	c.offset_transform_position = da
	c.modulate.a = 0.0
	var t: Tween = c.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	t.tween_property(c, ^"offset_transform_position", Vector2.ZERO, secondi).set_delay(ritardo)
	t.tween_property(c, ^"modulate:a", 1.0, secondi * 0.6).set_delay(ritardo).set_trans(Tween.TRANS_SINE)
	t.chain().tween_callback(_a_posto.bind(c))
	c.set_meta(&"mossa", t)


## esce verso `verso`; alla fine chiama `poi`. Senza movimento `poi` parte subito
static func esce(c: Control, verso: Vector2, secondi: float = 0.24, poi: Callable = Callable()) -> void:
	_ferma(c)
	if not vive() or not c.is_inside_tree():
		if poi.is_valid():
			poi.call()
		return
	c.offset_transform_enabled = true
	var t: Tween = c.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	t.tween_property(c, ^"offset_transform_position", verso, secondi)
	t.tween_property(c, ^"modulate:a", 0.0, secondi)
	if poi.is_valid():
		t.chain().tween_callback(poi)
	c.set_meta(&"mossa", t)


static func in_corso(c: Control) -> bool:
	return c.has_meta(&"mossa") and (c.get_meta(&"mossa") as Tween).is_running()


static func _ferma(c: Control) -> void:
	if c.has_meta(&"mossa"):
		(c.get_meta(&"mossa") as Tween).kill()
		c.remove_meta(&"mossa")


static func _a_posto(c: Control) -> void:
	c.offset_transform_position = Vector2.ZERO
	c.offset_transform_enabled = false
	c.modulate.a = 1.0
