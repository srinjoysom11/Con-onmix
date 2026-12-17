class_name Mulberry
## Seeded mulberry32, bit-for-bit the same generator as engine/sim.js and engine/plan.js.
## GDScript ints are 64-bit, so the JavaScript 32-bit integer operations are emulated with masks.
var a: int

static func i32(x: int) -> int:
	return ((x & 0xFFFFFFFF) ^ 0x80000000) - 0x80000000

static func u32(x: int) -> int:
	return x & 0xFFFFFFFF

static func imul(x: int, y: int) -> int:
	return i32((x & 0xFFFFFFFF) * (y & 0xFFFFFFFF))

func _init(seed: int) -> void:
	a = i32(seed)

func u() -> float:
	a = i32(a + 0x6D2B79F5)
	var t: int = imul(a ^ (u32(a) >> 15), 1 | a)
	t = i32((t + imul(t ^ (u32(t) >> 7), 61 | t)) ^ t)
	return float(u32(t ^ (u32(t) >> 14))) / 4294967296.0

## Box-Muller as in engine/plan.js (epsilon 1e-12)
func n_plan() -> float:
	var r1: float = u()
	var r2: float = u()
	return sqrt(-2.0 * log(r1 + 1e-12)) * cos(2.0 * PI * r2)

## Box-Muller as in engine/sim.js (epsilon 1e-9)
func n_dial() -> float:
	var r1: float = u()
	var r2: float = u()
	return sqrt(-2.0 * log(r1 + 1e-9)) * cos(2.0 * PI * r2)

func tri(lo: float, mode: float, hi: float) -> float:
	if hi == lo:
		return lo
	var uu: float = u()
	var f: float = (mode - lo) / (hi - lo)
	if uu < f:
		return lo + sqrt(uu * (hi - lo) * (mode - lo))
	return hi - sqrt((1.0 - uu) * (hi - lo) * (hi - mode))
