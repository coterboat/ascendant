class_name WaxOrder
## An order of the wax economy (12-31, WaxRules), one of four:
##   carry    from this turn on, an army of the Candlewake's gathers up the dead it stands among to carry them home. `army`
##   raise    from this turn on it raises them where they lie again, as every army does unless told to carry. `army`
##   pillar   the caster with an army begins to raise a pillar where it stands: the wax is paid now, and it has to stay for the turns it takes. `army`
##   snuff    a rival pays to push the Wake back in a province next to its own. `province`
## Checked by WaxRules.check and carried out with the rituals, before anyone moves. Saved as {"type": "wax", "action", "army", "province"}.

const TYPE := "wax"
const CARRY := "carry"
const RAISE := "raise"
const PILLAR := "pillar"
const SNUFF := "snuff"

var action: String
var army_id: String
var province: String


func _init(p_action: String = "", p_army: String = "", p_province: String = "") -> void:
	action = p_action
	army_id = p_army
	province = p_province


func to_dict() -> Dictionary:
	return {"type": TYPE, "action": action, "army": army_id, "province": province}


func describe() -> String:
	return {CARRY: "carry the dead home", RAISE: "raise the dead where they lie", PILLAR: "raise a pillar", SNUFF: "snuff the Wake at %s" % province}.get(action, "an unknown order")
