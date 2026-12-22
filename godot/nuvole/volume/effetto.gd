extends CompositorEffect
## La marcia delle nuvole come effetto in calcolo (solo Forward+): gira dopo i solidi e il cielo, prima dei trasparenti,
## legge la profondità della scena e scrive due texture piccole che componi.gdshader rimette sullo schermo.
## Due passate: marcia.comp (con la grana che cambia a ogni fotogramma) e accumula.comp (fonde con i fotogrammi di prima).

const MARCIA := "res://nuvole/volume/marcia.comp"
const ACCUMULA := "res://nuvole/volume/accumula.comp"
## oltre questi salti fra due fotogrammi la storia non vale più
const SALTO_METRI := 300.0
const SALTO_COSENO := 0.75

var fuori := Texture2DRD.new()          # sole, cielo alto, cielo basso, copertura
var fuori_dist := Texture2DRD.new()     # per ogni punto ridotto: fin dove si è marciato, distanza media e prima distanza della nuvola
# scritti da nuvole.gd (RID di RenderingDevice)
var rid_mappa := RID()
var rid_distanze := RID()
var rid_forme := RID()
var rid_base := RID()
var rid_fine := RID()
var rid_blu := RID()
var scala: float = 0.5
var passi: int = 64
var passi_luce: int = 6
var spostamento := Vector2.ZERO
var strato: float = 0.0
var sole := Vector3.UP
var cima: float = 3000.0

## chiamata (sul filo principale) quando le uscite cambiano: il materiale va ricollegato
var al_cambio := Callable()

var _dati := PackedByteArray()
var _dati_nuovi: bool = false
var _rd: RenderingDevice
var _shader := RID()
var _shader_b := RID()
var _tubo := RID()
var _tubo_b := RID()
var _ubo := RID()
var _ubo_b := RID()
var _nuvole := RID()
var _vicino := RID()
var _ripeti := RID()
var _ferma := RID()                     # lineare, senza ripetizione
var _grezzo := RID()
var _immagine := RID()
var _storia := RID()
var _distanza := RID()
var _misura := Vector2i.ZERO
# il fotogramma di prima
var _accumulati: int = 0
var _prima_vp := Projection.IDENTITY
var _prima_dove := Vector3.ZERO         # posizione della camera nelle coordinate del vento (non salta con l'origine)
var _prima_avanti := Vector3.ZERO
var _prima_vento := Vector2.ZERO


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
	access_resolved_depth = true
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	_shader = _compila(MARCIA)
	_shader_b = _compila(ACCUMULA)
	if not _shader.is_valid() or not _shader_b.is_valid():
		return
	_tubo = _rd.compute_pipeline_create(_shader)
	_tubo_b = _rd.compute_pipeline_create(_shader_b)
	_ubo = _rd.uniform_buffer_create(208)
	_ubo_b = _rd.uniform_buffer_create(224)
	_vicino = _campionatore(RenderingDevice.SAMPLER_FILTER_NEAREST, RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT)
	_ripeti = _campionatore(RenderingDevice.SAMPLER_FILTER_LINEAR, RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT)
	_ferma = _campionatore(RenderingDevice.SAMPLER_FILTER_LINEAR, RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE)


## l'elenco delle nuvole per la scheda video (8 numeri a nuvola) e la cima più alta
func metti_nuvole(dati: PackedByteArray, cima_massima: float) -> void:
	_dati = dati
	_dati_nuovi = true
	cima = cima_massima
	_accumulati = 0


func _compila(via: String) -> RID:
	var sorgente := RDShaderSource.new()
	sorgente.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	sorgente.source_compute = FileAccess.get_file_as_string(via)
	var spirv: RDShaderSPIRV = _rd.shader_compile_spirv_from_source(sorgente)
	if spirv.compile_error_compute != "":
		push_error("SHADER ERROR nuvole %s: %s" % [via, spirv.compile_error_compute])
		return RID()
	return _rd.shader_create_from_spirv(spirv)


func _campionatore(filtro: RenderingDevice.SamplerFilter, ripete: RenderingDevice.SamplerRepeatMode) -> RID:
	var s := RDSamplerState.new()
	s.min_filter = filtro
	s.mag_filter = filtro
	s.mip_filter = filtro
	s.repeat_u = ripete
	s.repeat_v = ripete
	s.repeat_w = ripete
	return _rd.sampler_create(s)


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_PREDELETE and _rd != null:
		fuori.texture_rd_rid = RID()
		fuori_dist.texture_rd_rid = RID()
		for r: RID in [_grezzo, _immagine, _storia, _distanza, _nuvole, _ubo, _ubo_b, _vicino, _ripeti, _ferma, _shader, _shader_b]:
			if r.is_valid():
				_rd.free_rid(r)


func _crea_uscite(misura: Vector2i) -> void:
	fuori.texture_rd_rid = RID()
	fuori_dist.texture_rd_rid = RID()
	for r: RID in [_grezzo, _immagine, _storia, _distanza]:
		if r.is_valid():
			_rd.free_rid(r)
	_misura = misura
	_grezzo = _texture(misura, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
	_immagine = _texture(misura, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
	_storia = _texture(misura, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
	_distanza = _texture(misura, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
	fuori.texture_rd_rid = _immagine
	fuori_dist.texture_rd_rid = _distanza
	_accumulati = 0
	if al_cambio.is_valid():
		al_cambio.call_deferred()


func _texture(misura: Vector2i, formato: RenderingDevice.DataFormat) -> RID:
	var f := RDTextureFormat.new()
	f.width = misura.x
	f.height = misura.y
	f.format = formato
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT \
		| RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	return _rd.texture_create(f, RDTextureView.new())


## il punto n della sequenza di Halton in base b (sparge bene i campioni nel tempo)
static func _halton(n: int, b: int) -> float:
	var f: float = 1.0
	var r: float = 0.0
	while n > 0:
		f /= b
		r += f * (n % b)
		n /= b
	return r


static func _matrice(v: PackedFloat32Array, m: Projection) -> void:
	for c: int in 4:
		var col: Vector4 = m[c]
		v.append_array([col.x, col.y, col.z, col.w])


func _render_callback(_tipo: int, dati: RenderData) -> void:
	if _rd == null or not _tubo_b.is_valid() or not rid_mappa.is_valid():
		return
	var buffer := dati.get_render_scene_buffers() as RenderSceneBuffersRD
	var scena := dati.get_render_scene_data() as RenderSceneDataRD
	if buffer == null or scena == null:
		return
	var pieno: Vector2i = buffer.get_internal_size()
	if pieno.x <= 0 or pieno.y <= 0:
		return
	var ridotto := Vector2i(maxi(8, ceili(pieno.x * scala)), maxi(8, ceili(pieno.y * scala)))
	if ridotto != _misura:
		_crea_uscite(ridotto)
	if _dati_nuovi:
		_dati_nuovi = false
		if _nuvole.is_valid():
			_rd.free_rid(_nuvole)
		_nuvole = _rd.storage_buffer_create(_dati.size(), _dati)

	var camera: Transform3D = scena.get_cam_transform()
	# la proiezione arriva già con Y capovolta, profondità rovesciata e tremolio del TAA: si inverte e basta
	var proiezione: Projection = scena.get_cam_projection()
	var inv: Projection = proiezione.inverse()
	var dove: Vector3 = camera.origin - Vector3(spostamento.x, 0.0, spostamento.y)
	var avanti: Vector3 = -camera.basis.z
	if dove.distance_to(_prima_dove) > SALTO_METRI or avanti.dot(_prima_avanti) < SALTO_COSENO:
		_accumulati = 0
	var fase: int = _accumulati % 8 + 1
	var scarto := Vector2(_halton(fase, 2) - 0.5, _halton(fase, 3) - 0.5) * Vector2(pieno) / Vector2(ridotto)

	var v := PackedFloat32Array()
	_matrice(v, inv)
	var mondo := Projection(camera)
	_matrice(v, mondo)
	v.append_array([sole.x, sole.y, sole.z, 0.0, spostamento.x, spostamento.y, strato, cima,
		pieno.x, pieno.y, ridotto.x, ridotto.y, passi * 4.0, passi_luce, 50000.0, sqrt(56.0 / maxf(passi, 16.0)),
		scarto.x, scarto.y, fposmod(_accumulati * 0.618034, 1.0), 0.0])
	var byte: PackedByteArray = v.to_byte_array()
	_rd.buffer_update(_ubo, 0, byte.size(), byte)

	var b := PackedFloat32Array()
	_matrice(b, inv)
	_matrice(b, mondo)
	_matrice(b, _prima_vp)
	var peso: float = maxf(1.0 / (_accumulati + 1.0), 0.1)
	b.append_array([ridotto.x, ridotto.y, peso, 0.0, spostamento.x, spostamento.y, _prima_vento.x, _prima_vento.y])
	var byte_b: PackedByteArray = b.to_byte_array()
	_rd.buffer_update(_ubo_b, 0, byte_b.size(), byte_b)

	var u: Array[RDUniform] = []
	u.append(_u(0, RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, [_ubo]))
	u.append(_u(1, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_vicino, buffer.get_depth_layer(0)]))
	u.append(_u(2, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_vicino, rid_mappa]))
	u.append(_u(3, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_ripeti, rid_distanze]))
	u.append(_u(4, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_ferma, rid_forme]))
	u.append(_u(5, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_ripeti, rid_base]))
	u.append(_u(6, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_ripeti, rid_fine]))
	u.append(_u(7, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_vicino, rid_blu]))
	u.append(_u(8, RenderingDevice.UNIFORM_TYPE_IMAGE, [_grezzo]))
	u.append(_u(9, RenderingDevice.UNIFORM_TYPE_IMAGE, [_distanza]))
	u.append(_u(10, RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER, [_nuvole]))
	_esegui(_shader, _tubo, u, ridotto)

	var w: Array[RDUniform] = []
	w.append(_u(0, RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, [_ubo_b]))
	w.append(_u(1, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_vicino, _grezzo]))
	w.append(_u(2, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_vicino, _distanza]))
	w.append(_u(3, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_ferma, _storia]))
	w.append(_u(4, RenderingDevice.UNIFORM_TYPE_IMAGE, [_immagine]))
	_esegui(_shader_b, _tubo_b, w, ridotto)
	_rd.texture_copy(_immagine, _storia, Vector3.ZERO, Vector3.ZERO, Vector3(ridotto.x, ridotto.y, 1), 0, 0, 0, 0)

	_accumulati += 1
	_prima_vp = proiezione * Projection(camera.affine_inverse())
	_prima_dove = dove
	_prima_avanti = avanti
	_prima_vento = spostamento


func _esegui(shader: RID, tubo: RID, u: Array[RDUniform], misura: Vector2i) -> void:
	var insieme: RID = UniformSetCacheRD.get_cache(shader, 0, u)
	var lista: int = _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(lista, tubo)
	_rd.compute_list_bind_uniform_set(lista, insieme, 0)
	_rd.compute_list_dispatch(lista, ceili(misura.x / 8.0), ceili(misura.y / 8.0), 1)
	_rd.compute_list_end()


func _u(posto: int, tipo: RenderingDevice.UniformType, rid: Array) -> RDUniform:
	var u := RDUniform.new()
	u.binding = posto
	u.uniform_type = tipo
	for r: RID in rid:
		u.add_id(r)
	return u
