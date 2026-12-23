class_name ResearchOrder
## Order (M4 "paths of ascension", design/M4_ASCENSION.md §2.2): make one node of your faction's path your
## research target. The target persists from turn to turn until the node is done or you change it, so most
## turns need no research order. At most one per faction per turn: queuing another replaces the queued one
## (OrderBook). Checked in the orders phase against the state after sacrifices (AscensionRules.check_research);
## the research phase, after income, then gains research and completes the target once it is paid for.
## Changing the target moves nothing: the pool simply saves toward the new node. The target is private.
## The issuing faction is the key it is filed under in orders_by_faction (see TurnResolver).
## Saved as {"type": "research", "node": node id}, plus "auto": true for one End turn carried on by itself.
## 12-22 research queue: an order may also set what comes after the target ("then": [node ids], saved only when the order sets
## it). The queue is checked with the target (AscensionRules.check_queue: a node may wait behind its own prerequisite) and
## replaces the faction's queue; an order without "then" leaves the queue as it is, less the node it makes the target.

const TYPE := "research"

var node_id: String  # the PathData node id to research
## Newcomer round 2: true when nobody chose it, End turn carried research on along its line (GameSession.carry_on_research). It changes
## nothing in the rules; it is recorded ("auto": true, only when set) so the report can say, once, that research went on by itself.
var auto := false

var sets_queue := false  # true when this order also sets the queue behind the target
var queue: Array = []  # the node ids after the target, in order (only read when sets_queue)

func _init(p_node_id: String = "", p_auto: bool = false) -> void:
	node_id = p_node_id
	auto = p_auto

## The order for a whole research plan: `plan`[0] is the target and the rest the queue behind it. `plan` must not be empty.
static func for_plan(plan: Array) -> ResearchOrder:
	var o := ResearchOrder.new(String(plan[0]) if not plan.is_empty() else "")
	o.sets_queue = true
	for i in range(1, plan.size()):
		o.queue.append(String(plan[i]))
	return o

func to_dict() -> Dictionary:
	var d := {"type": TYPE, "node": node_id, "auto": true} if auto else {"type": TYPE, "node": node_id}
	if sets_queue:
		d["then"] = queue.duplicate()
	return d

func describe() -> String:
	return "research %s" % node_id if queue.is_empty() else "research %s, then %s" % [node_id, ", ".join(queue)]
