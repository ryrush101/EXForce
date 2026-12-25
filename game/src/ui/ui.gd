class_name UI
## Colours, fonts and widget helpers, so every screen looks like one game.

const INK := Color("0d1020")
const PANEL := Color("141a2ef2")
const EDGE := Color("3f4f78")
const GOLD := Color("ffc65a")
const TEXT := Color("e6ebf7")
const DIM := Color("95a2c0")
const GOOD := Color("8fe08a")
const BAD := Color("ff7a6a")
const TYPE_COLORS := {"kinetic": Color("e8dcc0"), "heat": Color("ff8a4a"), "arc": Color("7fd8ff"), "sonic": Color("d08bff"), "corrosive": Color("b0e85a"), "random": Color("ffffff")}
const BODY := preload("res://fonts/ChakraPetch-Regular.ttf")
const BOLD := preload("res://fonts/ChakraPetch-SemiBold.ttf")
const MARQUEE := preload("res://fonts/Limelight-Regular.ttf")
static var _theme: Theme


static func box(bg: Color, edge := EDGE, width := 2, radius := 6, pad := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = BODY
	t.default_font_size = 18
	t.set_stylebox("panel", "PanelContainer", box(PANEL))
	t.set_stylebox("panel", "Panel", box(PANEL))
	for k in ["Button", "OptionButton"]:
		t.set_stylebox("normal", k, box(Color("1f2947"), EDGE, 2, 5, 8))
		t.set_stylebox("hover", k, box(Color("2d3b66"), GOLD, 2, 5, 8))
		t.set_stylebox("focus", k, box(Color("2d3b6600"), GOLD, 2, 5, 8))
		t.set_stylebox("pressed", k, box(Color("ffc65a"), GOLD, 2, 5, 8))
		t.set_stylebox("disabled", k, box(Color("151a2b"), Color("272f49"), 2, 5, 8))
		t.set_color("font_color", k, TEXT)
		t.set_color("font_hover_color", k, Color.WHITE)
		t.set_color("font_focus_color", k, Color.WHITE)
		t.set_color("font_pressed_color", k, INK)
		t.set_color("font_disabled_color", k, Color("5f6a88"))
		t.set_font("font", k, BOLD)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font("bold_font", "RichTextLabel", BOLD)
	t.set_stylebox("normal", "LineEdit", box(INK, EDGE, 2, 5, 8))
	t.set_stylebox("focus", "LineEdit", box(INK, GOLD, 2, 5, 8))
	t.set_stylebox("background", "ProgressBar", box(INK, EDGE, 1, 3, 0))
	t.set_stylebox("fill", "ProgressBar", box(GOOD, GOOD, 0, 3, 0))
	t.set_stylebox("panel", "TooltipPanel", box(Color("0d1020fa"), GOLD, 1, 4, 10))
	t.set_font_size("font_size", "TooltipLabel", 16)
	_theme = t
	return t


static func label(text: String, size := 18, color := TEXT, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	return l


static func title(text: String, size := 26) -> Label:
	return label(text, size, GOLD, MARQUEE)


static func rich(text: String, size := 18, width := 0.0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	if width > 0:
		r.custom_minimum_size.x = width
	return r


static func button(text: String, action: Callable, tip := "") -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.pressed.connect(func(): Sfx.play("confirm"); action.call())
	b.focus_entered.connect(func(): Sfx.play("move"))
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	return b


static func vbox(gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	return v


static func hbox(gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	return h


static func panel(child: Control, bg := PANEL, edge := EDGE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, edge))
	p.add_child(child)
	return p


static func bar(value: float, top: float, color: Color, size: Vector2) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = maxf(top, 1)
	b.value = value
	b.show_percentage = false
	b.custom_minimum_size = size
	b.add_theme_stylebox_override("fill", box(color, color, 0, 3, 0))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


static func signed(n: int) -> String:
	return "+%d" % n if n >= 0 else str(n)


## Turns *stars* into italics-by-colour, the way the script files mark emphasis.
static func emphasis(text: String) -> String:
	var out := ""
	var on := false
	for ch in text:
		if ch == "*":
			on = not on
			out += "[color=#ffd98a]" if on else "[/color]"
		else:
			out += ch
	return out


## Gives a button keyboard focus once it is on screen.
static func focus(c: Control) -> void:
	(func(): if is_instance_valid(c) and c.is_inside_tree(): c.grab_focus()).call_deferred()
