extends RefCounted
## 0.8.0: onde os arquivos de save ficam. Em jogo normal é exatamente "user://" (os MESMOS caminhos da 0.7.1:
## user://save_game.json e user://world_save.json). Só os testes automáticos, executados com o argumento
## "-- --test-saves", usam uma pasta separada (user://test_sandbox/) para NUNCA tocar no save de verdade.

const NORMAL_ROOT := "user://"
const TEST_ROOT := "user://test_sandbox/"

static var _root: String = ""


static func root() -> String:
	if _root == "":
		_root = NORMAL_ROOT
		if OS.get_cmdline_user_args().has("--test-saves"):
			_root = TEST_ROOT
			DirAccess.make_dir_recursive_absolute(_root)
	return _root


static func is_test_mode() -> bool:
	return root() == TEST_ROOT


## Converte um caminho escrito como "user://arquivo" para a pasta em uso (igual em jogo normal).
static func resolve(user_path: String) -> String:
	var r: String = root()
	if r == NORMAL_ROOT or not user_path.begins_with(NORMAL_ROOT):
		return user_path
	return r + user_path.substr(NORMAL_ROOT.length())
