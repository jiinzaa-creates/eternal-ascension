class_name WaterShimmer
extends RefCounted
## The life on still water (W14).
##
## Water tiles are static cells; the shimmer is a drawn
## pass over them — short light streaks that travel and
## breathe on a shared phase. Pure math: the chunk asks
## where a tile's streak sits this beat and paints it.

static func phase_at(seconds: float) -> float:
	return fposmod(seconds * 0.45, 1.0)


## One tile's streak: x offset within the tile, alpha, and
## width, all from the tile's own hash and the shared phase.
static func streak(tile_hash: int, phase: float) -> Dictionary:
	var local := fposmod(phase + float(absi(tile_hash) % 97) / 97.0, 1.0)
	return {"x": 3.0 + local * 16.0, "alpha": 0.04 + 0.12 * sin(local * PI), "w": 9.0}
