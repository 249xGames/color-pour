class_name LevelGenerator
extends RefCounted
## Deterministic endless level generation (schema v1).
##
## Boards are built by reverse construction: start from the solved board (one
## full pure tube per color plus the empty tubes), then repeatedly apply the
## exact inverse of a legal pour. Every reverse step is undone by a legal
## forward pour, so each board is solvable by construction and the chain of
## inverses is a real solution the game's own pour rules can replay. Nothing
## random can be dealt that has no solution.
##
## Difficulty comes from the tier, not from luck: the color count ramps 4 -> 8,
## the empty-tube count tightens 2 -> 1, and a board is only accepted when its
## colour interleaving falls inside the band for its tier, so consecutive
## levels step up instead of jittering.
##
## `par_moves` on a generated level is the length of the verified construction
## solution: an achievable target, not the provable optimum.

const SCHEMA_VERSION: int = 1
const CAPACITY: int = 4
const MAX_ATTEMPTS: int = 40
const DRAIN_TRIES: int = 60
## Endless levels ramp from 4 to 8 colors across this many levels.
const RAMP_LEVELS: float = 60.0
const SCULPT_IDS: Array[String] = [
	"mug_01", "rocket_01", "flower_01", "cat_01", "crown_01", "cake_01",
]


## Level shape for a given id. `base_id` is the first endless level, so the
## curve always starts at 4 colors however many hand-authored levels ship.
static func config_for(level_id: int, base_id: int = 19) -> Dictionary:
	var d: float = difficulty_for(level_id, base_id)
	var colors: int = 4 + int(floor(d * 4.0 + 0.0001))
	colors = clampi(colors, 4, PourColorPalette.IDS.size())
	# A single empty tube only packs for small boards; past six colors the
	# free space is too thin to keep a tube empty and still mix the colors.
	var tight: bool = d >= 0.35 and level_id % 3 == 0 and colors <= 6
	return {
		"colors": colors,
		"empties": 1 if tight else 2,
		"steps": 18 + int(round(d * 62.0)),
		"min_mix": 0.42 + 0.26 * d,
		"tolerance": 0 if (d >= 0.4 and level_id % 3 == 0) else 1,
		"difficulty": snappedf(d, 0.01),
	}


## 0.0 at the first endless level, 1.0 once the ramp is complete.
static func difficulty_for(level_id: int, base_id: int = 19) -> float:
	return clampf(float(maxi(0, level_id - base_id)) / RAMP_LEVELS, 0.0, 1.0)


## Sculpt the level feeds, continuing the hand-authored four-levels-per-sculpt
## rhythm: levels 17-20 crown, 21-24 cake, then round the list again.
static func sculpt_for(level_id: int) -> String:
	if SCULPT_IDS.is_empty():
		return ""
	var block: int = maxi(0, level_id - 1) / 4
	return SCULPT_IDS[block % SCULPT_IDS.size()]


## A full level dictionary, or {} if no attempt produced an acceptable board.
## With `with_solution`, also returns the construction solution in forward
## order as "solution": [[src, dst], ...].
static func generate(level_id: int, base_id: int = 19, with_solution: bool = false) -> Dictionary:
	var cfg: Dictionary = config_for(level_id, base_id)
	var fallback: Dictionary = {}
	var fallback_mix: float = -1.0
	for attempt: int in range(MAX_ATTEMPTS):
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = _seed_for(level_id, attempt)
		var built: Dictionary = _construct(cfg, rng)
		if built.is_empty():
			continue
		var layers: Array = built["layers"]
		var stats: Dictionary = board_stats(layers, CAPACITY)
		var strict: bool = int(stats["empties"]) >= int(cfg["empties"]) \
			and int(stats["freebies"]) == 0 \
			and float(stats["mix"]) >= float(cfg["min_mix"])
		if not strict:
			# Keep the best board seen so a level is always dealt: the last
			# attempt falls back to it rather than failing the level load.
			if int(stats["empties"]) >= 1 and int(stats["freebies"]) == 0 \
					and float(stats["mix"]) > fallback_mix:
				fallback = built
				fallback_mix = float(stats["mix"])
			if attempt < MAX_ATTEMPTS - 1:
				continue
			if fallback.is_empty():
				continue
			built = fallback
			layers = built["layers"]

		var tubes: Array = []
		for i: int in range(layers.size()):
			tubes.append({"id": "t%d" % (i + 1), "layers": layers[i], "lock": null})
		var level: Dictionary = {
			"schema_version": SCHEMA_VERSION,
			"level_id": level_id,
			"capacity": CAPACITY,
			"overflow_tolerance": int(cfg["tolerance"]),
			"par_moves": (built["solution"] as Array).size(),
			"sculpt_target": {"id": sculpt_for(level_id), "add_progress": 0.25},
			"tubes": tubes,
			"generated": true,
			"difficulty": float(cfg["difficulty"]),
		}
		if not bool(LevelValidator.validate(level).get("ok", false)):
			continue
		# The chain can carry moves that only top up a tube that is already
		# pure, and a pure tube of any size already wins. Trim the solution at
		# the first winning position so par is the moves actually needed, not
		# the whole construction.
		var trimmed: Array = _trim_to_win(level, built["solution"])
		if trimmed.is_empty():
			continue
		level["par_moves"] = trimmed.size()
		if with_solution:
			level["solution"] = trimmed
		return level
	return {}


## Plays the construction solution on a real BoardState and cuts it at the
## first position where the board is won. Returns [] if the chain never wins.
static func _trim_to_win(level: Dictionary, solution: Array) -> Array:
	var b: BoardState = BoardState.from_level(level)
	if b.is_won():
		return []
	var out: Array = []
	for mv_v: Variant in solution:
		var mv: Array = mv_v
		if not bool(b.pour(int(mv[0]), int(mv[1])).get("ok", false)):
			return []
		out.append(mv)
		if b.failed:
			return []
		if b.is_won():
			return out
	return []


## Cheap structural read on a dealt board: empty tubes, colors already
## assembled in a single tube ("freebies"), and how interleaved the colors are.
## mix is 0.0 for a solved board and approaches 1.0 when every color is broken
## into single layers.
static func board_stats(layers: Array, cap: int) -> Dictionary:
	var runs: int = 0
	var units: int = 0
	var colors: Dictionary = {}
	var per_color_tubes: Dictionary = {}
	var empties: int = 0
	var freebies: int = 0
	for i: int in range(layers.size()):
		var l: Array = layers[i]
		if l.is_empty():
			empties += 1
			continue
		units += int(l.size())
		var prev: String = ""
		var seen_here: Dictionary = {}
		for v: Variant in l:
			var c: String = String(v)
			colors[c] = int(colors.get(c, 0)) + 1
			if c != prev:
				runs += 1
				prev = c
			if not seen_here.has(c):
				seen_here[c] = true
				var holders: Array = per_color_tubes.get(c, [])
				holders.append(i)
				per_color_tubes[c] = holders
	for c: Variant in per_color_tubes.keys():
		var holders: Array = per_color_tubes[c]
		if holders.size() == 1 and int(colors.get(c, 0)) >= cap:
			freebies += 1
	var color_count: int = colors.size()
	var mix: float = 0.0
	if units > color_count and color_count > 0:
		mix = clampf(float(runs - color_count) / float(units - color_count), 0.0, 1.0)
	return {
		"empties": empties,
		"freebies": freebies,
		"mix": mix,
		"units": units,
		"colors": color_count,
		"runs": runs,
	}


## Reverse construction. Returns {"layers": Array, "solution": Array} where
## solution holds the forward moves in play order.
static func _construct(cfg: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var colors_n: int = int(cfg["colors"])
	var empties: int = int(cfg["empties"])
	var picked: Array[String] = _pick_colors(colors_n, rng)
	if picked.size() < 2:
		return {}
	var cap: int = CAPACITY
	var layers: Array = []
	for c: String in picked:
		var t: Array[String] = []
		for i: int in range(cap):
			t.append(c)
		layers.append(t)
	for i: int in range(empties):
		layers.append([])

	var reverse_moves: Array = []
	for s: int in range(int(cfg["steps"])):
		if not _reverse_step(layers, cap, rng, -1, reverse_moves):
			break
	_drain(layers, cap, empties, rng, reverse_moves)
	_split_freebies(layers, cap, rng, reverse_moves)

	var solution: Array = []
	for i: int in range(reverse_moves.size() - 1, -1, -1):
		solution.append(reverse_moves[i])
	return {"layers": layers, "solution": solution}


## Empties out the smallest tubes until the board has `target` empty tubes.
## Each drain step is a reverse step too, so the construction stays a solution.
static func _drain(layers: Array, cap: int, target: int, rng: RandomNumberGenerator, reverse_moves: Array) -> void:
	for attempt: int in range(DRAIN_TRIES):
		var stats: Dictionary = board_stats(layers, cap)
		if int(stats["empties"]) >= target:
			return
		# Smallest non-empty tube first: the least work to empty.
		var pick: int = -1
		var best: int = cap + 1
		for i: int in range(layers.size()):
			var l: Array = layers[i]
			if l.is_empty():
				continue
			if l.size() < best:
				best = l.size()
				pick = i
		if pick < 0:
			return
		if not _reverse_step(layers, cap, rng, pick, reverse_moves):
			return


## Breaks up any color that came out already assembled in one tube, since a
## finished tube is a free move for the player.
static func _split_freebies(layers: Array, cap: int, rng: RandomNumberGenerator, reverse_moves: Array) -> void:
	for i: int in range(8):
		var target: int = _freebie_tube(layers, cap)
		if target < 0:
			return
		if not _reverse_step(layers, cap, rng, target, reverse_moves):
			return


static func _freebie_tube(layers: Array, cap: int) -> int:
	for i: int in range(layers.size()):
		var l: Array = layers[i]
		if l.size() < cap:
			continue
		var c: String = String(l[0])
		var pure: bool = true
		for v: Variant in l:
			if String(v) != c:
				pure = false
				break
		if not pure:
			continue
		if _color_tubes(layers, c) == 1:
			return i
	return -1


## One inverse pour: move units of `dst`'s top color back onto `src`. With
## `dst_only >= 0` only that tube may give, which is how draining works.
## The forward move it undoes pours exactly those units from src into dst, so
## it stays legal: src is empty or shows a different color (its top segment is
## exactly the units moved), dst afterwards is empty or still shows the color,
## and dst never exceeds capacity.
static func _reverse_step(layers: Array, cap: int, rng: RandomNumberGenerator, dst_only: int, reverse_moves: Array) -> bool:
	var srcs: Array = []
	var dsts: Array = []
	var weights: Array = []
	for dst: int in range(layers.size()):
		if dst_only >= 0 and dst != dst_only:
			continue
		var dl: Array = layers[dst]
		if dl.is_empty():
			continue
		var c: String = String(dl[dl.size() - 1])
		var seg: int = _top_segment(dl)
		var dst_size: int = dl.size()
		var spread: int = _color_tubes(layers, c)
		for src: int in range(layers.size()):
			if src == dst:
				continue
			var sl: Array = layers[src]
			if sl.size() >= cap:
				continue
			if not sl.is_empty() and String(sl[sl.size() - 1]) == c:
				continue
			var free_space: int = cap - sl.size()
			var max_m: int = mini(seg, free_space)
			if max_m <= 0:
				continue
			for m: int in range(1, max_m + 1):
				if m == seg and m != dst_size:
					# Would expose a different color under the moved units.
					continue
				srcs.append([src, dst, m])
				# Thin moves interleave colors; spread-out colors are worth
				# breaking up further, which is what makes a board hard.
				var w: float = 1.0 if m == 1 else 0.4
				w *= 1.0 + 0.35 * float(spread - 1)
				weights.append(w)
	if srcs.is_empty():
		return false
	var pick: int = _weighted_pick(weights, rng)
	var src_i: int = int((srcs[pick] as Array)[0])
	var dst_i: int = int((srcs[pick] as Array)[1])
	var m_i: int = int((srcs[pick] as Array)[2])
	var dst_layers: Array = layers[dst_i]
	var src_layers: Array = layers[src_i]
	var color: String = String(dst_layers[dst_layers.size() - 1])
	for i: int in range(m_i):
		dst_layers.pop_back()
		src_layers.append(color)
	reverse_moves.append([src_i, dst_i])
	return true


static func _weighted_pick(weights: Array, rng: RandomNumberGenerator) -> int:
	var total: float = 0.0
	for w: Variant in weights:
		total += float(w)
	if total <= 0.0:
		return 0
	var roll: float = rng.randf() * total
	for i: int in range(weights.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return weights.size() - 1


static func _color_tubes(layers: Array, color: String) -> int:
	var n: int = 0
	for l_v: Variant in layers:
		var l: Array = l_v
		if l.has(color):
			n += 1
	return n


static func _top_segment(layers: Array) -> int:
	if layers.is_empty():
		return 0
	var c: String = String(layers[layers.size() - 1])
	var n: int = 0
	var i: int = layers.size() - 1
	while i >= 0 and String(layers[i]) == c:
		n += 1
		i -= 1
	return n


static func _pick_colors(count: int, rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array[String] = []
	for c: String in PourColorPalette.IDS:
		pool.append(c)
	for i: int in range(pool.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: String = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp
	var out: Array[String] = []
	for i: int in range(mini(count, pool.size())):
		out.append(pool[i])
	return out


static func _seed_for(level_id: int, attempt: int) -> int:
	var h: int = 2166136261
	h = ((h ^ level_id) * 16777619) & 0x7fffffff
	h = ((h ^ attempt) * 16777619) & 0x7fffffff
	return h
