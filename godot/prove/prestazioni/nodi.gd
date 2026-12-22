extends RefCounted
## Chi fa salire il numero dei nodi in volo: righe «COLLAUDO NODI» nel diario, un ramo per riga, dal più grosso. (nodi.json)

const MINIMO: int = 25


func pesa(_misura: Callable, _assesta: int) -> Array[Dictionary]:
	var radice: Node = (Engine.get_main_loop() as SceneTree).root
	var righe: Array[Array] = []
	_conta(radice, "", righe)
	righe.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in righe:
		print("COLLAUDO NODI %5d  %s" % r)
	return []


func _conta(n: Node, via: String, righe: Array[Array]) -> int:
	var tutti: int = 1
	for f: Node in n.get_children(true):
		tutti += _conta(f, via + "/" + String(f.name), righe)
	if tutti >= MINIMO:
		righe.append([tutti, via])
	return tutti
