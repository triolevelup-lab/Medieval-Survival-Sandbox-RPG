extends SceneTree
## 0.8.0: linha de comando do recortador de folhas de árvores (a lógica está em tree_sheet_slicer.gd).
##
##   godot --headless --path . --import          (só na primeira vez, para o Godot importar o PNG novo)
##   godot --headless --path . --script res://tools/world_authoring/slice_tree_sheet.gd -- --test-saves --manifest=res://tools/world_authoring/tree_sheet.json
## Opções: --dry-run  (só analisa e gera a imagem de conferência; não grava nada)
## "--test-saves" é obrigatório: qualquer script de linha de comando inicia o autoload Game, que poderia criar um save;
## com ele, o Game usa a pasta de teste (user://test_sandbox/) e nunca toca no save de verdade.

const Slicer = preload("res://tools/world_authoring/tree_sheet_slicer.gd")


func _initialize() -> void:
	if not OS.get_cmdline_user_args().has("--test-saves"):
		push_error("Use -- --test-saves (veja o cabeçalho deste arquivo).")
		quit(99)
		return
	var manifest := "res://tools/world_authoring/tree_sheet.json"
	var dry := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--manifest="):
			manifest = a.substr(11)
		elif a == "--dry-run":
			dry = true
	var s: RefCounted = Slicer.new()
	var ok: bool = s.call("run_manifest", manifest, dry)
	s.call("print_summary")
	print("[Árvores] %s" % ("OK" + (" (só análise, nada gravado)" if dry else "") if ok else "FALHOU — nada foi gravado"))
	quit(0 if ok else 1)
