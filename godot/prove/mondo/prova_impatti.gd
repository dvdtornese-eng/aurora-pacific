extends Prova
## Il mare partecipa al combattimento: dagli eventi tiene i colpi caduti in acqua (anello, acqua smossa, schiuma, disegnati da
## oceano/impatti.gdshaderinc). Qui: chi lascia il segno e chi no, quanto grande, quanti insieme e per quanto.


func _mare(profilo: String = "web") -> Oceano:
	var mare: Oceano = (load("res://oceano/oceano.tscn") as PackedScene).instantiate() as Oceano
	radice.add_child(mare)
	mare.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	Mondo.tempo = 100.0
	return mare


func _evento(mare: Oceano, tipo: Evento.Tipo, nome: StringName = &"", forza: float = 1.0, pos: Vector3 = Vector3.ZERO) -> void:
	var e := Evento.new(tipo, pos)
	e.nome = nome
	e.forza = forza
	mare.evento(e)


func _raggi(mare: Oceano) -> Array:
	return mare._impatti.map(func(c: Vector4) -> float: return c.w)


func prova_ogni_colpo_in_acqua_lascia_il_segno_della_sua_misura() -> void:
	var mare: Oceano = _mare()
	_evento(mare, Evento.Tipo.COLPO_MARE, &"", 12.7, Vector3(0, 0, 0))
	_evento(mare, Evento.Tipo.SCOPPIO_BOMBA, &"mare", 1.0, Vector3(300, 0, 0))
	_evento(mare, Evento.Tipo.SILURO_A_SEGNO, &"", 1.2, Vector3(600, 0, 0))
	var r: Array = _raggi(mare)
	uguale(r.size(), 3, "raffica, bomba, siluro")
	verifica(r[0] < r[1] and r[1] < r[2], "il colpo piccolo meno della bomba, la bomba meno del siluro: %s" % [r])
	_evento(mare, Evento.Tipo.NAVE_AFFONDA, &"di_lato", 1.0, Vector3(900, 0, 0))
	verifica(mare._impatti.back().w < -20.0, "la nave che va giù fa ribollire il mare")
	_evento(mare, Evento.Tipo.NAVE_AFFONDA, &"esplosa", 1.0, Vector3(1500, 0, 0))
	verifica(mare._impatti.back().w > r[2], "e se salta in aria parte l'anello più grande")


func prova_senza_un_colpo_in_acqua_il_mare_resta_fermo() -> void:
	var mare: Oceano = _mare()
	_evento(mare, Evento.Tipo.SCOPPIO_BOMBA, &"terra")
	_evento(mare, Evento.Tipo.SCOPPIO_BOMBA, &"nave")
	_evento(mare, Evento.Tipo.SCOPPIO_BOMBA, &"mare", 0.0)
	_evento(mare, Evento.Tipo.RIMBALZO, &"nave")
	_evento(mare, Evento.Tipo.COLPO_TERRA)
	_evento(mare, Evento.Tipo.COLPO_NAVE)
	uguale(mare._impatti.size(), 0, "terra, nave e ordigni non scoppiati non toccano l'acqua")


func prova_la_raffica_non_toglie_il_posto_alla_bomba() -> void:
	var mare: Oceano = _mare()
	_evento(mare, Evento.Tipo.SCOPPIO_BOMBA, &"mare", 1.0, Vector3(0, 0, 500))
	for i: int in 80:
		Mondo.tempo += 0.02
		mare.impatto(Vector3(i * 9.0, 0, 0), 3.4)
	uguale(mare._impatti.size(), Oceano.IMPATTI_LEGGERO, "nel browser al più %d insieme" % Oceano.IMPATTI_LEGGERO)
	verifica(_raggi(mare).has(27.0), "la bomba c'è ancora")
	var prima: int = mare._impatti.size()
	var ultimo: Vector4 = mare._impatti.back()
	mare.impatto(Vector3(ultimo.x + 0.5, 0, ultimo.y), 3.4)
	uguale(mare._impatti.size(), prima, "due colpi nello stesso punto sono uno")


func prova_il_segno_finisce_e_non_torna() -> void:
	var mare: Oceano = _mare()
	mare.impatto(Vector3.ZERO, 27.0)
	Mondo.tempo += Oceano.durata_impatto(27.0) + 1.0
	mare.impatto(Vector3(400, 0, 0), 3.4)
	uguale(mare._impatti.size(), 1, "quello finito si butta")
	Mondo.tempo = 5.0
	mare.impatto(Vector3(800, 0, 0), 3.4)
	uguale(mare._impatti.size(), 1, "tempo tornato indietro: i vecchi non ricompaiono")
	mare.stacco(null)
	uguale(mare._impatti.size(), 0, "dopo un salto il mare è liscio")


## i numeri che stanno due volte (GDScript e shader) restano uguali
func prova_shader_e_mare_contano_uguale() -> void:
	var t: String = FileAccess.get_file_as_string("res://oceano/impatti.gdshaderinc")
	verifica(t.contains("const int IMPATTI_MAX = %d;" % Oceano.IMPATTI), "quanti colpi")
	verifica(t.contains("return raggio < 0.0 ? 80.0 : 3.5 + raggio * 0.3;"), "quanto durano")
	uguale(Oceano.durata_impatto(10.0), 6.5, "durata in GDScript")
	uguale(Oceano.durata_impatto(-10.0), 80.0, "durata del ribollio")
