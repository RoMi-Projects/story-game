class_name RoadTraffic
## The pacing and direction of the road's traffic, kept pure and separate from the
## spawner so the odds can be unit-tested without a scene. Each roll takes a
## `RandomNumberGenerator` so tests can seed it for repeatable results, mirroring
## `CombatRules`.

const MIN_GAP_SECONDS := 0.9
const MAX_GAP_SECONDS := 2.8
const RIGHTBOUND_CHANCE := 0.5


static func next_gap(rng: RandomNumberGenerator) -> float:
	return rng.randf_range(MIN_GAP_SECONDS, MAX_GAP_SECONDS)


static func goes_right(rng: RandomNumberGenerator) -> bool:
	return rng.randf() < RIGHTBOUND_CHANCE
