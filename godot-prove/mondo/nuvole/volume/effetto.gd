extends CompositorEffect
## La marcia delle nuvole come effetto in calcolo (solo Forward+): gira dopo i solidi e il cielo, prima dei trasparenti,
## legge la profondità della scena e scrive due texture piccole che componi.gdshader rimette sullo schermo.

const SHADER := "res://nuvole/volume/marcia.comp"

var fuori := Texture2DRD.new()          # sole, cielo, distanza, copertura
var fuori_dist := Texture2DRD.new()     # distanza della scena usata da ogni pixel ridotto
# scritti da nuvole.gd (RID di RenderingDevice)
var rid_meteo := RID()
var rid_base := RID()
var rid_fine := RID()
var rid_blu := RID()
var scala: float = 0.5
var passi: int = 64
var passi_luce: int = 6
var spostamento := Vector2.ZERO
var strato: float = 0.0
var sole := Vector3.UP

## chiamata (sul filo principale) quando le uscite cambiano: il materiale va ricollegato
var al_cambio := Callable()

var _rd: RenderingDevice
var _shader := RID()
var _tubo := RID()
var _ubo := RID()
var _vicino := RID()
var _ripeti := RID()
var _immagine := RID()
var _distanza := RID()
var _misura := Vector2i.ZERO


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_PRE_TRANSPARENT
	access_resolved_depth = true
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	var sorgente := RDShaderSource.new()
	sorgente.language = RenderingDevice.SHADER_LANGUAGE_GLSL
	sorgente.source_compute = FileAccess.get_file_as_string(SHADER)
	var spirv: RDShaderSPIRV = _rd.shader_compile_spirv_from_source(sorgente)
	if spirv.compile_error_compute != "":
		push_error("SHADER ERROR nuvole: " + spirv.compile_error_compute)
		return
	_shader = _rd.shader_create_from_spirv(spirv)
	_tubo = _rd.compute_pipeline_create(_shader)
	_ubo = _rd.uniform_buffer_create(192)
	_vicino = _campionatore(RenderingDevice.SAMPLER_FILTER_NEAREST, RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT)
	_ripeti = _campionatore(RenderingDevice.SAMPLER_FILTER_LINEAR, RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT)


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
		for r: RID in [_immagine, _distanza, _ubo, _vicino, _ripeti, _shader]:
			if r.is_valid():
				_rd.free_rid(r)


func _crea_uscite(misura: Vector2i) -> void:
	fuori.texture_rd_rid = RID()
	fuori_dist.texture_rd_rid = RID()
	if _immagine.is_valid():
		_rd.free_rid(_immagine)
		_rd.free_rid(_distanza)
	_misura = misura
	_immagine = _texture(misura, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
	_distanza = _texture(misura, RenderingDevice.DATA_FORMAT_R32_SFLOAT)
	fuori.texture_rd_rid = _immagine
	fuori_dist.texture_rd_rid = _distanza
	if al_cambio.is_valid():
		al_cambio.call_deferred()


func _texture(misura: Vector2i, formato: RenderingDevice.DataFormat) -> RID:
	var f := RDTextureFormat.new()
	f.width = misura.x
	f.height = misura.y
	f.format = formato
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT
	var t: RID = _rd.texture_create(f, RDTextureView.new())
	return t


func _render_callback(_tipo: int, dati: RenderData) -> void:
	if _rd == null or not _tubo.is_valid() or not rid_meteo.is_valid():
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

	var camera: Transform3D = scena.get_cam_transform()
	# la proiezione arriva già con Y capovolta, profondità rovesciata e tremolio del TAA: si inverte e basta
	var inv: Projection = scena.get_cam_projection().inverse()
	var v := PackedFloat32Array()
	for c: int in 4:
		var col: Vector4 = inv[c]
		v.append_array([col.x, col.y, col.z, col.w])
	var b: Basis = camera.basis
	v.append_array([b.x.x, b.x.y, b.x.z, 0.0, b.y.x, b.y.y, b.y.z, 0.0, b.z.x, b.z.y, b.z.z, 0.0,
		camera.origin.x, camera.origin.y, camera.origin.z, 1.0])
	v.append_array([sole.x, sole.y, sole.z, 0.0, spostamento.x, spostamento.y, strato, 0.0,
		pieno.x, pieno.y, ridotto.x, ridotto.y, passi * 4.0, passi_luce, 42000.0, sqrt(56.0 / maxf(passi, 16.0))])
	var byte: PackedByteArray = v.to_byte_array()
	_rd.buffer_update(_ubo, 0, byte.size(), byte)

	var u: Array[RDUniform] = []
	u.append(_u(0, RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER, [_ubo]))
	u.append(_u(1, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_vicino, buffer.get_depth_layer(0)]))
	u.append(_u(2, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_ripeti, rid_meteo]))
	u.append(_u(3, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_ripeti, rid_base]))
	u.append(_u(4, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_ripeti, rid_fine]))
	u.append(_u(5, RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE, [_vicino, rid_blu]))
	u.append(_u(6, RenderingDevice.UNIFORM_TYPE_IMAGE, [_immagine]))
	u.append(_u(7, RenderingDevice.UNIFORM_TYPE_IMAGE, [_distanza]))
	var insieme: RID = UniformSetCacheRD.get_cache(_shader, 0, u)

	var lista: int = _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(lista, _tubo)
	_rd.compute_list_bind_uniform_set(lista, insieme, 0)
	_rd.compute_list_dispatch(lista, ceili(ridotto.x / 8.0), ceili(ridotto.y / 8.0), 1)
	_rd.compute_list_end()


func _u(posto: int, tipo: RenderingDevice.UniformType, rid: Array) -> RDUniform:
	var u := RDUniform.new()
	u.binding = posto
	u.uniform_type = tipo
	for r: RID in rid:
		u.add_id(r)
	return u
