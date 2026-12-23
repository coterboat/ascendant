class_name DefendOrder
## Order (province defense, 12-22; DefenseRules): pay DefenseData.COST gold to raise the levy of a province you own by one
## level. Only in a game with province defense. Checked in the orders phase (DefenseRules.check_raise) and paid in the
## recruitment phase, in the order given with that faction's recruits, from the same gold (TurnResolver.price_recruits), so
## it stands from the next turn. The issuing faction is the key it is filed under in orders_by_faction.
## Saved as {"type": "defend", "province": province id}.

const TYPE := "defend"

var province: String  # the province id whose levy is raised

func _init(p_province: String = "") -> void:
	province = p_province

func to_dict() -> Dictionary:
	return {"type": TYPE, "province": province}

func describe() -> String:
	return "raise defense at %s" % province
