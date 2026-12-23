class_name FactionSkin
extends Node
## 12-22 faction looks (docs/cloud-run-1222-factionui.md): the one place that makes the interface a faction's. It runs as the `Skin`
## autoload; while none runs (tests, tools) the static calls do nothing and the interface is today's.
##
## Whose look: `source` (the game screen, while it is in the tree) answers skin_faction() every frame: the faction of the person at
## the controls, "" behind the handoff cover, on the title and setup screens and in watch mode. So a hot-seat game changes look with
## the seat, the cover between two players is neutral, and a look says nothing but whose turn it is (which the cover has just said).
##
## How: a look (SkinData) is applied in two ways, and both are undone when the look goes.
##   - The project theme's flat boxes (buttons, tooltips, dividers, the scroll bar) are swapped for SkinBox / SkinLine wrappers in the
##     project theme itself (_wear_theme), so every plain button on every layer follows.
##   - Every Control in the tree that carries its own flat box (the panels, cards, chips and tags the screens build by hand from
##     UiPalette) has that box wrapped where it stands, as it enters the tree and whenever its theme changes. The original is kept on
##     the control (meta "skin_<name>") and put back when the look goes. A control, or any parent of it, with the meta "skin_off"
##     is left alone (the new game screen's faction pickers, which each preview their faction's look: wear_preview); so is every colour that isn't one of the interface's indigo neutrals (seat and state colours stay).
## No size, margin or text colour changes (SkinBox). The switch is GameSettings.faction_looks (Settings: "Faction looks"), on by
## default; off, nothing here runs.

const BOX_NAMES: Array[StringName] = [&"panel", &"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus", &"read_only",
	&"tab_selected", &"tab_unselected", &"tab_hovered", &"grabber", &"grabber_highlight", &"grabber_pressed", &"scroll", &"separator"]
const OFF_META := &"skin_off"

static var current: FactionSkin = null
## Off: no look is ever applied (the settings panel sets it from GameSettings.faction_looks; tests may too).
static var enabled := true

var source: Node = null  # answers skin_faction() -> String
var faction := ""  # the look applied now ("" for today's interface)
var themes := {}  # faction id -> Theme (the project theme with that faction's boxes)
var _plain: Theme = null  # the project theme's own boxes, kept while a look wears it


func _init() -> void:
	name = "Skin"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	_wear_theme("")  # the project theme outlives this node: leave it as it shipped
	if current == self:
		current = null


func _ready() -> void:
	enabled = GameSettings.load_from().faction_looks
	get_tree().node_added.connect(_on_node_added)


func _process(_delta: float) -> void:
	var want := ""
	if enabled and source != null and is_instance_valid(source) and source.is_inside_tree():
		want = String(source.call(&"skin_faction"))
	if want != faction:
		apply(want)


# --- static shortcuts (what screens call) ---------------------------------------------------------

## The screen that says whose look to wear: anything with skin_faction() -> String. The game screen registers as it enters the tree.
static func set_source(node: Node) -> void:
	if current != null:
		current.source = node


static func clear_source(node: Node) -> void:
	if current != null and current.source == node:
		current.source = null
		current.apply("")


## The look on screen now ("" for today's interface, and always while no Skin node runs).
static func shown() -> String:
	return current.faction if current != null else ""


## The audio event a button press plays under the look on screen ("" for the game's own click).
static func click_event() -> String:
	return String(SkinData.look(shown()).get("click", ""))


## Switches every look on or off at once (Settings). Off puts today's interface back on the next frame.
static func set_enabled(on: bool) -> void:
	enabled = on


## Shows a faction's look on one button, whatever look is on screen (the new game screen's faction pickers, before any game): its
## normal, hover and pressed boxes become the theme's buttons as `faction_id` draws them. "" or a faction without a look, or looks
## switched off, gives the button back its own boxes. The button is marked "skin_off", so the layer itself leaves it alone.
static func wear_preview(button: Control, faction_id: String) -> void:
	button.set_meta(OFF_META, true)
	var base := ThemeDB.get_project_theme()
	for box_name in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var flat := SkinBox.flat_of(base.get_stylebox(box_name, &"Button")) if base != null else null
		if enabled and flat != null and SkinData.has_look(faction_id):
			button.add_theme_stylebox_override(box_name, SkinBox.wrap(flat, faction_id))
		elif button.has_theme_stylebox_override(box_name):
			button.remove_theme_stylebox_override(box_name)


# --- applying a look ------------------------------------------------------------------------------

## Makes the whole interface `faction_id`'s ("" or a faction without a look: today's interface).
func apply(faction_id: String) -> void:
	faction = faction_id if SkinData.has_look(faction_id) else ""
	_wear_theme(faction)
	if is_inside_tree():
		_walk(get_tree().root)


## The project theme as a faction draws it (null for today's: the project theme as it ships).
func theme_for(faction_id: String) -> Theme:
	if not SkinData.has_look(faction_id):
		return null
	if not themes.has(faction_id):
		themes[faction_id] = build_theme(_plain_theme(), faction_id)
	return themes[faction_id]


## The project theme's boxes are swapped where they stand, in the project theme itself: it is the one theme every control falls
## back to, whatever layer or window it is on (a theme set on the root window does not reach through a CanvasLayer, where the game
## keeps its menus and reports). The boxes it shipped with are kept in `_plain` and put back when the look goes.
func _wear_theme(faction_id: String) -> void:
	var live := ThemeDB.get_project_theme()
	if live == null:
		return
	var plain := _plain_theme()
	var worn := theme_for(faction_id)
	for type in plain.get_stylebox_type_list():
		for box_name in plain.get_stylebox_list(type):
			var box := (worn if worn != null else plain).get_stylebox(box_name, type)
			if live.get_stylebox(box_name, type) != box:
				live.set_stylebox(box_name, type, box)


## The project theme's boxes as they shipped (a copy taken before any look touched it).
func _plain_theme() -> Theme:
	if _plain == null:
		_plain = Theme.new()
		var live := ThemeDB.get_project_theme()
		if live != null:
			_plain.merge_with(live)
	return _plain


## A copy of `base` with every flat box and line a look touches wrapped for `faction_id`.
static func build_theme(base: Theme, faction_id: String) -> Theme:
	var out := Theme.new()
	if base == null:
		return out
	out.merge_with(base)
	for type in base.get_stylebox_type_list():
		for box_name in base.get_stylebox_list(type):
			var box := base.get_stylebox(box_name, type)
			if box is StyleBoxFlat and SkinBox.wants(box):
				out.set_stylebox(box_name, type, SkinBox.wrap(box, faction_id))
			elif box is StyleBoxLine and SkinData.is_neutral((box as StyleBoxLine).color):
				out.set_stylebox(box_name, type, SkinLine.wrap(box, faction_id))
	return out


func _on_node_added(node: Node) -> void:
	if node is Control:
		if not node.theme_changed.is_connected(_on_theme_changed):
			node.theme_changed.connect(_on_theme_changed.bind(node))
		if not faction.is_empty():
			dress(node)


func _on_theme_changed(c: Control) -> void:
	if not faction.is_empty() and is_instance_valid(c) and c.is_inside_tree():
		dress(c)


func _walk(node: Node) -> void:
	if node is Control:
		if not node.theme_changed.is_connected(_on_theme_changed):
			node.theme_changed.connect(_on_theme_changed.bind(node))
		dress(node)
	for child in node.get_children(true):
		_walk(child)


## Puts `c`'s own flat boxes into the look on screen, or back as the screen made them when there is none.
func dress(c: Control) -> void:
	if _is_off(c):
		return
	var off := faction.is_empty()
	for box_name in BOX_NAMES:
		var key := StringName("skin_" + box_name)
		if not c.has_theme_stylebox_override(box_name):
			if c.has_meta(key):
				c.remove_meta(key)
			continue
		var box := c.get_theme_stylebox(box_name)
		if box is SkinBox:
			var worn := box as SkinBox
			if off:
				c.remove_meta(key)
				c.add_theme_stylebox_override(box_name, worn.flat)
			elif worn.faction != faction:
				c.add_theme_stylebox_override(box_name, SkinBox.wrap(worn.flat, faction, worn.edged))
		elif box is StyleBoxFlat and not off and SkinBox.wants(box):
			c.set_meta(key, box)
			# A text tag (a Label with a box) gets the face but no edge ornament: its letters fill the box.
			c.add_theme_stylebox_override(box_name, SkinBox.wrap(box, faction, not (c is Label or c is RichTextLabel)))


static func _is_off(c: Node) -> bool:
	var n := c
	while n != null:
		if bool(n.get_meta(OFF_META, false)):
			return true
		n = n.get_parent()
	return false
