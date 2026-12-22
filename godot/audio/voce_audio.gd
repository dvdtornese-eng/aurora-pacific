class_name VoceAudio
extends RefCounted
## Un suono che sta suonando nel gruppo di voci. Quando finisce o viene rubato, `viva` diventa falso.

var scheda: SchedaSuono
var lettore: Node                 ## AudioStreamPlayer o AudioStreamPlayer3D
var posizionale: bool = false
var pos: Vector3 = Vector3.ZERO   ## coordinate della SIMULAZIONE
var priorita: int = 50
var db: float = 0.0
var tono: float = 1.0
var viva: bool = true
