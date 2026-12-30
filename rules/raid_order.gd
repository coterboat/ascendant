class_name RaidOrder
## Order (dens, 12-30; DenRules): the fighters of your den at `from` strike the province `to` next to it. They go out with the marches, fight whoever
## stands there, eat a little of the land if they win, and are home again the same turn; the den is empty until then. It costs nothing. Checked in the
## orders phase (DenRules.check_raid) and fought in the battles phase. The issuing faction is the key it is filed under in orders_by_faction.
## Saved as {"type": "raid", "from": province id, "to": province id}.

const TYPE := "raid"

var from: String
var to: String

func _init(p_from: String = "", p_to: String = "") -> void:
	from = p_from
	to = p_to

func to_dict() -> Dictionary:
	return {"type": TYPE, "from": from, "to": to}

func describe() -> String:
	return "raid %s from the den at %s" % [to, from]
