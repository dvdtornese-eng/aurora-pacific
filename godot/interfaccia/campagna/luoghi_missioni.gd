class_name LuoghiMissioni
extends RefCounted
## Dove sta ogni missione sulla carta del Pacifico (gradi est, gradi nord). Sono i luoghi scritti nei testi delle missioni; quelle in mare
## aperto stanno nella zona di cui parla il testo, non in una posizione di bordo. Una missione che qui non c'è prende il posto della sua operazione.

const DOVE: Dictionary[StringName, Vector2] = {
	&"op1-m1": Vector2(202.0, 21.5), &"op1-s1": Vector2(201.7, 21.4), &"op1-m2": Vector2(166.6, 19.3), &"op1-g2": Vector2(166.6, 19.3),
	&"op1-m3": Vector2(167.5, 9.4), &"op1-m4": Vector2(157.0, -3.6), &"op1-s2": Vector2(170.2, 10.2), &"op1-g1": Vector2(120.6, 15.2),
	&"op2-m1": Vector2(141.5, 35.5), &"op2-m2": Vector2(160.2, -9.1), &"op2-m3": Vector2(152.9, -10.5), &"op2-g1": Vector2(152.9, -10.3),
	&"op2-m4": Vector2(154.5, -14.4), &"op2-g2": Vector2(154.5, -14.4), &"op2-s1": Vector2(153.2, -10.2), &"op2-s2": Vector2(154.8, -13.8),
	&"op3-m1": Vector2(182.4, 28.4), &"op3-g1": Vector2(182.4, 28.4), &"op3-m2": Vector2(180.6, 30.3), &"op3-m3": Vector2(180.8, 30.6),
	&"op3-g2": Vector2(180.6, 30.3), &"op3-m4": Vector2(183.0, 30.6), &"op3-s1": Vector2(181.0, 31.2), &"op3-s2": Vector2(177.0, 29.6),
	&"op4-m1": Vector2(163.0, -8.6), &"op4-m2": Vector2(160.1, -9.4), &"op4-m3": Vector2(165.8, -8.6), &"op4-m4": Vector2(159.0, -8.6),
	&"op4-s1": Vector2(159.8, -9.3), &"op4-s2": Vector2(157.4, -9.2), &"op4-g1": Vector2(160.1, -9.2), &"op4-g2": Vector2(158.4, -8.3),
	&"op5-m1": Vector2(148.4, -8.7), &"op6-m2": Vector2(155.6, -6.8), &"op6-s1": Vector2(157.3, -8.3), &"op6-s2": Vector2(155.0, -6.2),
	&"op6-g2": Vector2(152.2, -4.2), &"op7-m1": Vector2(172.4, 1.4), &"op7-m3": Vector2(167.5, 9.4), &"op7-m4": Vector2(151.8, 7.4),
	&"op7-g2": Vector2(151.8, 7.4), &"op8-m1": Vector2(145.7, 15.1), &"op8-m2": Vector2(143.0, 14.6), &"op8-g1": Vector2(142.6, 14.8),
	&"op9-m1": Vector2(123.4, 15.4), &"op9-s1": Vector2(125.0, 11.2), &"op9-s2": Vector2(125.2, 11.0), &"op9-g2": Vector2(120.6, 15.2),
	&"op10-m4": Vector2(127.0, 27.2), &"op10-s2": Vector2(130.8, 31.4), &"op10-g1": Vector2(140.3, 35.4),
}


## Vector2.INF se non è una missione della campagna
static func di(missione: StringName) -> Vector2:
	if DOVE.has(missione):
		return DOVE[missione]
	var numero: int = String(missione).get_slice("-", 0).trim_prefix("op").to_int()
	if not String(missione).begins_with("op") or numero < 1 or numero > StatoCampagna.OPERAZIONI.size():
		return Vector2.INF
	return StatoCampagna.OPERAZIONI[numero - 1]["punto"]
