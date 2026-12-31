class_name WaxWords
extends Translation
## 12-31 (WaxRules): for a player who lives by wax, every "gold" the screens show reads "wax". Their treasury is wax, and the screens' hundred
## sentences about prices and income are written once, in gold. A translation the engine asks for every label, button and hover as it draws them: the
## texts themselves, the rules and the saves never change. On only while such a player's game is shown (GameScreen).

static var _shown: WaxWords = null
static var _word: RegEx = null


## Turns the words on or off for the screens under `root`.
static func show_for(on: bool, root: Node = null) -> void:
	if on == (_shown != null):
		return
	if on:
		_shown = WaxWords.new()
		_shown.locale = TranslationServer.get_locale()
		TranslationServer.add_translation(_shown)
	else:
		TranslationServer.remove_translation(_shown)
		_shown = null
	if root != null:
		root.propagate_notification(MainLoop.NOTIFICATION_TRANSLATION_CHANGED)


static func shown() -> bool:
	return _shown != null


func _get_message(src: StringName, _context: StringName) -> StringName:
	var text := String(src)
	if text.findn("gold") < 0 or text.contains(WaxRules.ONLY_WAX):  # the codex page that speaks of both
		return &""
	return StringName(in_wax(text))


static func in_wax(text: String) -> String:
	if _word == null:
		_word = RegEx.create_from_string("\\b([Gg])old\\b")
	var out := ""
	var at := 0
	for m in _word.search_all(text):
		out += text.substr(at, m.get_start() - at) + ("Wax" if m.get_string(1) == "G" else "wax")
		at = m.get_end()
	return out + text.substr(at)
