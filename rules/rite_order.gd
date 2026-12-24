class_name RiteOrder
## Order (the Ascension, 12-23; RiteRules): your ruler begins the rite at the Noonmark it stands at. Only in a game whose ending is the
## Ascension. Checked in the orders phase (RiteRules.check_begin); the rite begins at the turn's end, if the ruler still stands there.
## Free: what it costs is what it holds in place. Saved as {"type": "rite"}.

const TYPE := "rite"


func to_dict() -> Dictionary:
	return {"type": TYPE}


func describe() -> String:
	return "begin the Ascension"
