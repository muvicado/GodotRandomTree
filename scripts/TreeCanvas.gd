extends Control
class_name TreeCanvas

const MAX_DEGREE := 4

var order: int = 20
var seed_value: int = 12345
var edges: Array[Vector2i] = []
var positions: Dictionary = {}
var degrees: Array[int] = []
var leaf_count: int = 0
var rng := RandomNumberGenerator.new()

var pastel_colors: Array[Color] = [
	Color("#f9a8d4"), Color("#bfdbfe"), Color("#bbf7d0"), Color("#fde68a"),
	Color("#ddd6fe"), Color("#fecaca"), Color("#a7f3d0"), Color("#bae6fd"),
	Color("#fbcfe8"), Color("#fed7aa"), Color("#fef9c3"), Color("#ccfbf1")
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	generate(order, seed_value)

func generate(new_order: int, new_seed: int) -> void:
	order = max(2, new_order)
	seed_value = new_seed
	rng.seed = seed_value
	edges.clear()
	positions.clear()
	degrees.clear()
	degrees.resize(order)
	for i in range(order):
		degrees[i] = 0
	_build_leaf_rich_tree()
	_compute_layout()
	queue_redraw()

func _build_leaf_rich_tree() -> void:
	# Goal: many leaves, but not maximal. For order 20 this tends to produce 10-12 leaves.
	# We first create an irregular internal skeleton, then spend remaining vertices as leaves.
	var target_leaves := clampi(int(round(float(order) * 0.58)) + rng.randi_range(-1, 1), 4, order - 2)
	var internal_count := clampi(order - target_leaves, 3, order - 2)
	
	# Connect the internal skeleton as a lopsided random tree.
	for v in range(1, internal_count):
		var parent := _pick_internal_parent(v)
		_add_edge(parent, v)
	
	# Attach all remaining vertices as leaves, favoring uneven branch loading.
	for v in range(internal_count, order):
		var parent := _pick_leaf_parent(internal_count)
		_add_edge(parent, v)
	
	leaf_count = 0
	for d in degrees:
		if d == 1:
			leaf_count += 1

func _pick_internal_parent(next_internal: int) -> int:
	var candidates: Array[int] = []
	for i in range(next_internal):
		if degrees[i] < MAX_DEGREE:
			candidates.append(i)
	if candidates.is_empty():
		return rng.randi_range(0, next_internal - 1)
	
	# Prefer nodes with low-to-mid degree for internal growth, but add noise to avoid symmetry.
	var best := candidates[0]
	var best_score := -999999.0
	for c in candidates:
		var score := rng.randf_range(0.0, 1.0)
		if degrees[c] == 1:
			score += 0.35
		elif degrees[c] == 2:
			score += 0.20
		if c == 0:
			score += 0.10
		if score > best_score:
			best_score = score
			best = c
	return best

func _pick_leaf_parent(internal_count: int) -> int:
	var candidates: Array[int] = []
	for i in range(internal_count):
		if degrees[i] < MAX_DEGREE:
			candidates.append(i)
	if candidates.is_empty():
		return rng.randi_range(0, internal_count - 1)
	
	# Prefer already-branchy nodes sometimes, creating clumps and an organic random vibe.
	var best := candidates[0]
	var best_score := -999999.0
	for c in candidates:
		var score := rng.randf_range(0.0, 1.0)
		score += float(degrees[c]) * 0.18
		# Asymmetry nudge: not every internal node gets the same treatment.
		score += sin(float((c + 3) * 17 + seed_value % 101)) * 0.12
		if score > best_score:
			best_score = score
			best = c
	return best

func _add_edge(a: int, b: int) -> void:
	edges.append(Vector2i(a, b))
	degrees[a] += 1
	degrees[b] += 1

func _compute_layout() -> void:
	var adjacency: Array[Array] = []
	adjacency.resize(order)
	for i in range(order):
		adjacency[i] = []
	for e in edges:
		adjacency[e.x].append(e.y)
		adjacency[e.y].append(e.x)
	
	var root := _choose_root(adjacency)
	var parent: Dictionary = { root: -1 }
	var children: Dictionary = {}
	var stack: Array[int] = [root]
	while not stack.is_empty():
		var v: int = stack.pop_back()
		children[v] = []
		adjacency[v].shuffle()
		for nb in adjacency[v]:
			if not parent.has(nb):
				parent[nb] = v
				children[v].append(nb)
				stack.append(nb)
	
	var x_counter := [0.0]
	var raw: Dictionary = {}
	_assign_tree_xy(root, children, raw, x_counter, 0)
	
	# Add deterministic jitter for a less mechanical layout.
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for id in raw.keys():
		var p: Vector2 = raw[id]
		var jx := rng.randf_range(-0.28, 0.28)
		var jy := rng.randf_range(-0.16, 0.16)
		if id == root:
			jx *= 0.25
			jy *= 0.25
		p += Vector2(jx, jy)
		raw[id] = p
		min_x = min(min_x, p.x)
		max_x = max(max_x, p.x)
		min_y = min(min_y, p.y)
		max_y = max(max_y, p.y)
	
	var margin := 80.0
	var usable := Vector2(max(1.0, size.x - margin * 2.0), max(1.0, size.y - margin * 2.0))
	var span := Vector2(max(1.0, max_x - min_x), max(1.0, max_y - min_y))
	var scale: float = min(usable.x / span.x, usable.y / span.y)
	
	positions.clear()
	for id in raw.keys():
		var p2: Vector2 = raw[id]
		var screen := Vector2(
			margin + (p2.x - min_x) * scale + (usable.x - span.x * scale) * 0.5,
			margin + (p2.y - min_y) * scale + (usable.y - span.y * scale) * 0.5
		)
		positions[id] = screen

func _choose_root(adjacency: Array[Array]) -> int:
	# Pick a high-degree vertex near the structural center.
	var best := 0
	var best_score := -999999.0
	#for i in range(order):
		#var score: float := float(adjacency[i].size()) * 10.0 - abs(float(i) - float(order) * 0.42) * 0.08
		#if score > best_score:
			#best_score = score
			#best = i
	return best

func _assign_tree_xy(v: int, children: Dictionary, raw: Dictionary, x_counter: Array, depth: int) -> void:
	var kids: Array = children.get(v, [])
	if kids.is_empty():
		raw[v] = Vector2(x_counter[0], float(depth))
		x_counter[0] += 1.0
		return
	for child in kids:
		_assign_tree_xy(child, children, raw, x_counter, depth + 1)
	var sum_x := 0.0
	for child in kids:
		sum_x += (raw[child] as Vector2).x
	raw[v] = Vector2(sum_x / float(kids.size()), float(depth))

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and order > 0:
		_compute_layout()
		queue_redraw()

func _draw() -> void:
	_draw_soft_background()
	for e in edges:
		var a: Vector2 = positions[e.x]
		var b: Vector2 = positions[e.y]
		draw_line(a, b, Color("#111827"), 3.0, true)
	
	var radius := clampf(min(size.x, size.y) * 0.032, 18.0, 34.0)
	for i in range(order):
		var p: Vector2 = positions[i]
		var fill := pastel_colors[i % pastel_colors.size()]
		# subtle drop shadow
		draw_circle(p + Vector2(3, 4), radius, Color(0, 0, 0, 0.10))
		draw_circle(p, radius, fill)
		draw_arc(p, radius, 0.0, TAU, 96, Color("#111827"), 3.0, true)
		_draw_centered_label(str(i), p, radius)

func _draw_soft_background() -> void:
	# Mostly white, with a faint vignette similar to a clean rendered diagram.
	draw_rect(Rect2(Vector2.ZERO, size), Color("#ffffff"), true)
	var center := size * 0.5
	var max_r := size.length() * 0.55
	for k in range(12):
		var alpha := 0.018 * (1.0 - float(k) / 12.0)
		draw_circle(center, max_r * (1.0 - float(k) * 0.045), Color(0.75, 0.78, 0.82, alpha))

func _draw_centered_label(text: String, p: Vector2, radius: float) -> void:
	var font := get_theme_default_font()
	var font_size := int(radius * 1.05)
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := p - text_size * 0.5 + Vector2(0, font_size * 0.34)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#111827"))
