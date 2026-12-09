extends SceneTree
## DEMO (b) para la defensa: 20 jugadores que entran YA ORDENADOS (el peor caso
## para un arbol binario de busqueda). Se compara la altura de un BST simple
## contra la del AVL.
##   godot --headless --path . --script res://tests/demos/demo_bst_vs_avl.gd

class NodoBST:
	var clave: int
	var izq: NodoBST = null
	var der: NodoBST = null
	func _init(k: int) -> void:
		clave = k


func _insertar_bst(n: NodoBST, k: int) -> NodoBST:
	if n == null:
		return NodoBST.new(k)
	if k < n.clave:
		n.izq = _insertar_bst(n.izq, k)
	else:
		n.der = _insertar_bst(n.der, k)
	return n


func _altura_bst(n: NodoBST) -> int:
	return 0 if n == null else 1 + maxi(_altura_bst(n.izq), _altura_bst(n.der))


func _init() -> void:
	var raiz_bst: NodoBST = null
	var avl := ArbolAVL.new()
	print("Insertando 20 jugadores en orden creciente de victorias (1..20):\n")
	print("  n   altura BST   altura AVL")
	for k in range(1, 21):
		raiz_bst = _insertar_bst(raiz_bst, k)
		avl.insertar(k, 20, "jugador%02d" % k)
		print("  %2d  %9d  %11d" % [k, _altura_bst(raiz_bst), avl.altura()])
	print("\nBST: altura 20 (una lista: buscar cuesta hasta 20 pasos).")
	print("AVL: altura %d (cota teorica ~1.44*log2(n) = %.1f), %d rotaciones." % [
		avl.altura(), 1.44 * log(20.0) / log(2.0), avl.rotaciones])
	print("¿AVL valido? ", avl.es_valido())
	quit()
