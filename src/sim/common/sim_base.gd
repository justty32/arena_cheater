extends RefCounted

const STEP = 1.0 / 30.0
const SPEEDS = [0.25, 0.5, 1.0, 2.0, 3.0]

static func next_uint(value: int) -> int:
	return (value * 1664525 + 1013904223) & 0xffffffff
