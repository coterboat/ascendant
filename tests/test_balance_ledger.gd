extends "res://tests/test_case.gd"
## The balance ledger's own tests are Python, like the tool (tools/balance/test_ledger.py): the line a row of games becomes, the
## append and the reader. This runs them with the suite, so a broken ledger fails it. Skipped, and said so, where there is no python3.


func test_the_ledger_tools_pass_their_own_tests() -> void:
	var out := []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/balance/test_ledger.py")], out, true)
	if code == 127 or code == -1:
		print("     python3 not found: the ledger's tests were not run")
		return
	assert_eq(code, 0, "tools/balance/test_ledger.py: %s" % "\n".join(out))
