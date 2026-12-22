class_name PortableMath
## Rounding that gives the same answer on every platform. Godot's built-in rounding (roundi, roundf, round) goes through the C
## library, and the official Windows builds (4.4, 4.7.1) round 0.49999999999999994, the largest double below a half, up to 1,
## where Linux and macOS give 0, as C's round() should. A sum of expected damage that is a half on paper often lands one bit
## under it (ten 0.05s add up to 0.49999999999999994), so the same game told a different battle story on Windows, and the same
## rounding decides a side's loss percentage for its morale check. Rules and the computer round through here instead
## (tests/test_portable_round.gd holds them to it): half away from zero, exactly as C's round().
##   PortableMath.round_i(2.5) == 3    PortableMath.round_i(0.49999999999999994) == 0    PortableMath.round_f(-2.5) == -3.0


## `x` rounded to the nearest whole number, a half away from zero, as a float (NaN and infinities come back as they are).
static func round_f(x: float) -> float:
	if is_nan(x) or is_inf(x):
		return x
	if x < 0.0:
		return -round_f(-x)
	var whole := floorf(x)
	# x - whole is exact: whole <= x < whole + 1, so x is within twice whole (Sterbenz), or whole is 0.
	return whole + 1.0 if x - whole >= 0.5 else whole


## `x` rounded to the nearest whole number, a half away from zero.
static func round_i(x: float) -> int:
	return int(round_f(x))
