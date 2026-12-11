@tool
extends EditorScript
## 0.8.0: recortador de folhas de árvores pelo EDITOR do Godot.
## Como usar: edite res://tools/world_authoring/tree_sheet.json (copie de tree_sheet.example.json), abra ESTE
## arquivo no editor de scripts e use Arquivo > Executar (Ctrl+Shift+X). O resultado aparece na aba Saída.

const Slicer = preload("res://tools/world_authoring/tree_sheet_slicer.gd")
const MANIFEST := "res://tools/world_authoring/tree_sheet.json"
## true = só analisa e gera a imagem de conferência (nada é gravado).
const DRY_RUN := false


func _run() -> void:
	var s: RefCounted = Slicer.new()
	var ok: bool = s.call("run_manifest", MANIFEST, DRY_RUN)
	s.call("print_summary")
	print("[Árvores] %s" % ("OK" if ok else "FALHOU — nada foi gravado"))
	if ok and not DRY_RUN:
		EditorInterface.get_resource_filesystem().scan()
