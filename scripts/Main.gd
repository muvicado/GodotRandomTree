extends Control

var tree_canvas: TreeCanvas
var order_spin: SpinBox
var seed_spin: SpinBox
var leaf_label: Label
var edge_label: Label

func _ready() -> void:
	_build_ui()
	_regenerate()

func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.name = "RootVBox"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)
	
	var toolbar := PanelContainer.new()
	toolbar.custom_minimum_size = Vector2(0, 74)
	root.add_child(toolbar)
	
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	toolbar.add_child(row)
	
	var title := Label.new()
	title.text = "Random Free Tree Renderer"
	title.add_theme_font_size_override("font_size", 24)
	row.add_child(title)
	
	row.add_child(_spacer(20))
	
	row.add_child(_label("Order"))
	order_spin = SpinBox.new()
	order_spin.min_value = 2
	order_spin.max_value = 200
	order_spin.step = 1
	order_spin.value = 20
	order_spin.custom_minimum_size = Vector2(92, 0)
	row.add_child(order_spin)
	
	row.add_child(_label("Seed"))
	seed_spin = SpinBox.new()
	seed_spin.min_value = 0
	seed_spin.max_value = 9999999
	seed_spin.step = 1
	seed_spin.value = 24680
	seed_spin.custom_minimum_size = Vector2(130, 0)
	row.add_child(seed_spin)
	
	var regen := Button.new()
	regen.text = "Regenerate"
	regen.pressed.connect(_regenerate)
	row.add_child(regen)
	
	var randomize := Button.new()
	randomize.text = "Random Seed"
	randomize.pressed.connect(_random_seed)
	row.add_child(randomize)
	
	leaf_label = Label.new()
	leaf_label.text = "Leaves: —"
	row.add_child(leaf_label)
	
	edge_label = Label.new()
	edge_label.text = "Edges: —"
	row.add_child(edge_label)
	
	tree_canvas = TreeCanvas.new()
	tree_canvas.name = "TreeCanvas"
	tree_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tree_canvas)

func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	return l

func _spacer(width: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 1)
	return c

func _regenerate() -> void:
	if tree_canvas == null:
		return
	tree_canvas.generate(int(order_spin.value), int(seed_spin.value))
	leaf_label.text = "Leaves: %d" % tree_canvas.leaf_count
	edge_label.text = "Edges: %d" % tree_canvas.edges.size()

func _random_seed() -> void:
	var r := RandomNumberGenerator.new()
	r.randomize()
	seed_spin.value = r.randi_range(0, 9999999)
	_regenerate()
