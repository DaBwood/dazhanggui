extends Control
## 挚友详情页（零件库原生版，2026-12-01）
## 对照原件：模拟器 8.4.3.520 挚友详情（大立绘 + 竖排名签 + 左侧四钮 + 右下两钮 + 底部礼物栏）
## 接口与 friend_detail_fgui_view.gd 完全一致：ensure_built / set_friend / set_gifts / refresh_stats
##                                   + on_back / on_tab / on_send(gift_id, batch)

const DESIGN := Vector2(750, 1334)
const PORTRAIT_DIR := "res://assets/portraits/friends/"
const BTN_DIR := "res://assets/ui/btn/"
const QUALITY_NAMES := ["", "普通", "优秀", "卓越", "传奇", "无双"]
const QUALITY_COLORS := {
	0: Color("#8a8272"),
	1: Color("#8a8272"),
	2: Color("#4f9a5a"),
	3: Color("#3f7fbf"),
	4: Color("#c8952f"),
	5: Color("#c8453c"),
	6: Color("#8e2f2a"),
	7: Color("#7a4fa8"),
}
const GOLD := Color("#f2d79a")
const BEIGE := Color("#f6e8c8")
const INK := Color("#2a1a0c")

## 左侧四钮：key / 图标 / 文字 / 设计坐标
const LEFT_BTNS := [
	{"key": "skill", "icon": "skill", "text": "技能", "pos": Vector2(20, 671)},
	{"key": "fame", "icon": "fame", "text": "美名", "pos": Vector2(22, 785)},
	{"key": "play", "icon": "play", "text": "游玩", "pos": Vector2(22, 899)},
	{"key": "cos", "icon": "cos", "text": "换装", "pos": Vector2(22, 1013)},
]
## 右下两钮
const RIGHT_BTNS := [
	{"key": "peerless", "icon": "peerless", "text": "无双", "pos": Vector2(614, 862)},
	{"key": "looks", "icon": "looks", "text": "仪容技能", "pos": Vector2(614, 946)},
]

var c  # GameController
var on_back: Callable = Callable()
var on_tab: Callable = Callable()
var on_send: Callable = Callable()

var _design: Control = null
var _portrait: TextureRect = null
var _name_lbl: Label = null
var _quality_lbl: Label = null
var _plaque: Panel = null
var _friendly_lbl: Label = null
var _talent_lbl: Label = null
var _gift_row: HBoxContainer = null
var _gift_buttons: Dictionary = {}
var _batch := false
var _toggle_box: Panel = null
var _toggle_tick: Label = null
var _built := false
var _friend_id := ""


func _init(p_c) -> void:
	c = p_c


# ---------------- 构建 ----------------

func ensure_built(parent: Node) -> bool:
	if parent != null and not is_inside_tree():
		parent.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 20
	if _built:
		_fit()
		return true

	_design = Control.new()
	_design.name = "Design"
	_design.size = DESIGN
	_design.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_design)

	_build_bg()
	_build_portrait()
	_build_header()
	_build_name_plaque()
	_build_side_buttons()
	_build_stats()
	_build_batch_toggle()
	_build_gift_bar()
	_built = true
	_fit()
	resized.connect(_fit)
	return true


func _fit() -> void:
	if _design == null:
		return
	var s := size.x / DESIGN.x
	if s <= 0.0:
		return
	_design.scale = Vector2(s, s)
	_design.position = Vector2.ZERO
	_design.size = Vector2(DESIGN.x, maxf(DESIGN.y, size.y / s))


func _build_bg() -> void:
	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.color = Color(0.10, 0.075, 0.05, 1.0)
	bg.size = DESIGN
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(bg)
	var tex := PartsKit.file_texture("res://assets/backgrounds/bg_friend_detail.png")
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.size = DESIGN
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_design.add_child(tr)
		var dim := ColorRect.new()
		dim.color = Color(0.04, 0.03, 0.02, 0.30)
		dim.size = DESIGN
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_design.add_child(dim)


func _build_portrait() -> void:
	_portrait = TextureRect.new()
	_portrait.name = "Portrait"
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait.position = Vector2.ZERO
	_portrait.size = Vector2(DESIGN.x, 1150)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(_portrait)


func _build_header() -> void:
	# 返回条：Basic2/bgReturnPart（343×57）+ Basic/btnReturn
	_design.add_child(PartsKit.nine("Basic2/bgReturnPart", Rect2(0, 0, 343, 57)))
	var back := Button.new()
	back.name = "Back"
	back.focus_mode = Control.FOCUS_NONE
	back.position = Vector2(2, -6)
	back.size = Vector2(68, 71)
	back.flat = true
	back.text = ""
	back.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	back.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	back.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	back.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back.pressed.connect(func() -> void:
		if on_back.is_valid():
			on_back.call()
	)
	_design.add_child(back)
	_design.add_child(PartsKit.img("Basic/btnReturn", Rect2(6, 0, 60, 62)))
	var title := PartsKit.label("挚友培养", Rect2(64, 8, 260, 42), 30, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_design.add_child(title)

	# 旅行册（右上）
	var travel := Button.new()
	travel.name = "Travel"
	travel.focus_mode = Control.FOCUS_NONE
	travel.position = Vector2(614, 30)
	travel.size = Vector2(104, 104)
	travel.flat = true
	travel.text = ""
	for st in ["normal", "hover", "pressed", "focus"]:
		travel.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var ttex := PartsKit.file_texture(BTN_DIR + "travel.png")
	if ttex != null:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = ttex
		tr.size = Vector2(104, 104)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		travel.add_child(tr)
	travel.pressed.connect(func() -> void:
		if on_tab.is_valid():
			on_tab.call("book")
	)
	_design.add_child(travel)


func _build_name_plaque() -> void:
	# 竖排名签：品质色底 + 品质字（上）+ 名字（下）
	_plaque = Panel.new()
	_plaque.name = "Plate"
	_plaque.position = Vector2(65, 180)
	_plaque.size = Vector2(62, 258)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.55, 0.16, 0.14, 0.94)
	sb.set_corner_radius_all(6)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.85, 0.72, 0.42, 0.95)
	_plaque.add_theme_stylebox_override("panel", sb)
	_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(_plaque)

	_quality_lbl = PartsKit.label("", Rect2(0, 10, 62, 74), 26, Color("#fff2cf"))
	_plaque.add_child(_quality_lbl)
	_name_lbl = PartsKit.label("", Rect2(0, 88, 62, 160), 32, Color("#fffaf0"))
	_plaque.add_child(_name_lbl)


func _build_side_buttons() -> void:
	for conf in LEFT_BTNS:
		_add_icon_button(str(conf["icon"]), str(conf["text"]), conf["pos"] as Vector2, str(conf["key"]))
	for conf in RIGHT_BTNS:
		_add_icon_button(str(conf["icon"]), str(conf["text"]), conf["pos"] as Vector2, str(conf["key"]))


func _add_icon_button(icon: String, text: String, pos: Vector2, key: String) -> void:
	var btn := Button.new()
	btn.name = "Btn_" + key
	btn.focus_mode = Control.FOCUS_NONE
	btn.position = pos
	btn.size = Vector2(120, 120)
	btn.flat = true
	btn.text = ""
	for st in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var tex := PartsKit.file_texture(BTN_DIR + icon + ".png")
	if tex != null:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = tex
		tr.size = Vector2(120, 120)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(tr)
	btn.pressed.connect(func() -> void:
		if on_tab.is_valid():
			on_tab.call(key)
	)
	_design.add_child(btn)
	# 按钮自带美术里已烘焙文字，仅在缺图时补文字
	if tex == null:
		var lb := PartsKit.label(text, Rect2(0, 86, 120, 32), 22, BEIGE)
		lb.name = "Text"
		btn.add_child(lb)


func _build_stats() -> void:
	# ❤ 友好 / 🌸 才华：深色胶囊 + 图标 + 大数字
	_friendly_lbl = _add_stat_pill(Vector2(228, 1000), "Basic/imgIntimacy", Color(0.90, 0.35, 0.45))
	_talent_lbl = _add_stat_pill(Vector2(424, 1000), "Basic2/imgGlamour", Color(0.93, 0.55, 0.72))


func _add_stat_pill(pos: Vector2, icon_part: String, tint: Color) -> Label:
	var pill := Panel.new()
	pill.name = "Stat"
	pill.position = pos
	pill.size = Vector2(172, 76)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.06, 0.08, 0.86)
	sb.set_corner_radius_all(38)
	sb.set_border_width_all(3)
	sb.border_color = Color(tint.r, tint.g, tint.b, 0.95)
	pill.add_theme_stylebox_override("panel", sb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(pill)
	if PartsKit.has_part(icon_part):
		pill.add_child(PartsKit.img(icon_part, Rect2(12, 16, 44, 44)))
	var lb := PartsKit.label("", Rect2(58, 0, 108, 76), 28, Color("#ffe9c9"), HORIZONTAL_ALIGNMENT_LEFT)
	pill.add_child(lb)
	return lb


func _build_batch_toggle() -> void:
	var wrap := Control.new()
	wrap.position = Vector2(566, 1072)
	wrap.size = Vector2(170, 44)
	_design.add_child(wrap)
	_toggle_box = Panel.new()
	_toggle_box.position = Vector2(0, 4)
	_toggle_box.size = Vector2(36, 36)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.18, 0.12, 0.92)
	sb.set_corner_radius_all(4)
	sb.set_border_width_all(2)
	sb.border_color = Color(0.72, 0.60, 0.35, 0.95)
	_toggle_box.add_theme_stylebox_override("panel", sb)
	_toggle_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_toggle_box)
	_toggle_tick = PartsKit.label("✓", Rect2(0, -6, 36, 44), 30, Color("#5fd06a"))
	_toggle_box.add_child(_toggle_tick)
	_toggle_tick.visible = false
	wrap.add_child(PartsKit.label("十连赠送", Rect2(44, 4, 126, 38), 26, BEIGE, HORIZONTAL_ALIGNMENT_LEFT))
	var btn := Button.new()
	btn.name = "Batch"
	btn.focus_mode = Control.FOCUS_NONE
	btn.position = Vector2.ZERO
	btn.size = Vector2(170, 44)
	btn.flat = true
	btn.text = ""
	for st in ["normal", "hover", "pressed", "focus"]:
		btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	btn.pressed.connect(_on_batch_toggle)
	wrap.add_child(btn)


func _on_batch_toggle() -> void:
	_batch = not _batch
	if _toggle_tick != null:
		_toggle_tick.visible = _batch


func _build_gift_bar() -> void:
	# 底栏底板
	_design.add_child(PartsKit.nine("Basic2/memberInfoBg", Rect2(10, 1156, 730, 168)))
	var scroll := ScrollContainer.new()
	scroll.name = "GiftScroll"
	scroll.position = Vector2(48, 1176)
	scroll.size = Vector2(520, 108)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_design.add_child(scroll)
	_gift_row = HBoxContainer.new()
	_gift_row.name = "GiftRow"
	_gift_row.add_theme_constant_override("separation", 8)
	scroll.add_child(_gift_row)

	# 赠送（绿色圆钮 + 文字）
	var send := Button.new()
	send.name = "Send"
	send.focus_mode = Control.FOCUS_NONE
	send.position = Vector2(600, 1180)
	send.size = Vector2(96, 96)
	send.flat = true
	send.text = ""
	for st in ["normal", "hover", "pressed", "focus"]:
		send.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#2f8f5b")
	sb.set_corner_radius_all(48)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.75, 0.92, 0.72, 0.95)
	var circle := Panel.new()
	circle.position = Vector2.ZERO
	circle.size = Vector2(96, 96)
	circle.add_theme_stylebox_override("panel", sb)
	circle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	send.add_child(circle)
	var sl := PartsKit.label("赠送", Rect2(0, 0, 96, 96), 28, Color("#fdf6e3"))
	sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	send.add_child(sl)
	send.pressed.connect(_on_send_pressed)
	_design.add_child(send)


func _on_send_pressed() -> void:
	var picked := ""
	for gid in _gift_buttons.keys():
		if (_gift_buttons[gid] as Button).button_pressed:
			picked = str(gid)
			break
	if on_send.is_valid():
		on_send.call(picked, _batch)


# ---------------- 数据绑定 ----------------

func set_friend(info: Dictionary) -> void:
	_friend_id = str(info.get("id", ""))
	var nm := str(info.get("name", ""))
	var q := int(info.get("quality", 0))
	# 立绘（缺全图时退回半身图）
	if _portrait != null:
		var tex := PartsKit.file_texture(PORTRAIT_DIR + _friend_id + ".png")
		if tex == null:
			tex = PartsKit.file_texture("res://assets/portraits/friends_half/" + _friend_id + ".png")
		_portrait.texture = tex
		_portrait.visible = tex != null
	# 名签
	if _plaque != null:
		var qc: Color = QUALITY_COLORS.get(q, QUALITY_COLORS[0])
		var sb := _plaque.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.bg_color = Color(qc.r * 0.85, qc.g * 0.85, qc.b * 0.85, 0.94)
	if _quality_lbl != null:
		var qi := clampi(q, 0, QUALITY_NAMES.size() - 1)
		_quality_lbl.text = str(QUALITY_NAMES[qi]) if qi > 0 else "普通"
	if _name_lbl != null:
		_name_lbl.text = "\n".join(nm.split())
	_friendly_lbl_set(int(info.get("friendly", 0)))
	_talent_lbl_set(int(info.get("talent", 0)))


func _friendly_lbl_set(v: int) -> void:
	if _friendly_lbl != null:
		_friendly_lbl.text = _fmt(v)


func _talent_lbl_set(v: int) -> void:
	if _talent_lbl != null:
		_talent_lbl.text = _fmt(v)


## 与大掌柜全局数字风格一致：万 / 亿
func _fmt(v: int) -> String:
	if v >= 100000000:
		return "%.1f亿" % (float(v) / 100000000.0)
	if v >= 10000:
		return "%.1f万" % (float(v) / 10000.0)
	return str(v)


func refresh_stats(info: Dictionary) -> void:
	_friendly_lbl_set(int(info.get("friendly", 0)))
	_talent_lbl_set(int(info.get("talent", 0)))


## rows: [{id, name, icon, count, quality}]
func set_gifts(rows: Array) -> void:
	if _gift_row == null:
		return
	for ch in _gift_row.get_children():
		_gift_row.remove_child(ch)
		ch.queue_free()
	_gift_buttons.clear()
	for row in rows:
		var gid := str(row.get("id", ""))
		var count := int(row.get("count", 0))
		var q := clampi(int(row.get("quality", 0)), 0, 7)
		var btn := Button.new()
		btn.name = "Gift_" + gid
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(100, 100)
		btn.size = Vector2(100, 100)
		btn.text = ""
		btn.tooltip_text = str(row.get("name", gid))
		btn.disabled = count <= 0
		for st in ["normal", "hover", "pressed", "focus", "disabled"]:
			btn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		btn.add_child(_make_gift_cell(row, q, count))
		var sel := Panel.new()
		sel.name = "SelFrame"
		sel.size = Vector2(100, 100)
		sel.visible = false
		sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ssel := StyleBoxFlat.new()
		ssel.bg_color = Color(0, 0, 0, 0)
		ssel.set_corner_radius_all(10)
		ssel.border_color = Color(1.0, 0.86, 0.45)
		ssel.set_border_width_all(4)
		sel.add_theme_stylebox_override("panel", ssel)
		btn.add_child(sel)
		btn.toggled.connect(func(on_state: bool) -> void:
			sel.visible = on_state
		)
		btn.pressed.connect(func() -> void:
			for other in _gift_buttons.values():
				var ob := other as Button
				if ob != null and ob != btn:
					ob.button_pressed = false
		)
		_gift_row.add_child(btn)
		_gift_buttons[gid] = btn


func _make_gift_cell(row: Dictionary, q: int, count: int) -> Control:
	var cell := Control.new()
	cell.name = "Cell"
	cell.size = Vector2(100, 100)
	cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_part := "Items/goodsItemBg%d" % clampi(q + 1, 1, 7)
	if PartsKit.has_part(bg_part):
		cell.add_child(PartsKit.nine(bg_part, Rect2(0, 0, 100, 100)))
	else:
		var p := Panel.new()
		p.size = Vector2(100, 100)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.24, 0.18, 0.12, 0.9)
		sb.set_corner_radius_all(8)
		p.add_theme_stylebox_override("panel", sb)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(p)
	var icon_path := str(row.get("icon", ""))
	if icon_path != "":
		var tex := PartsKit.file_texture(icon_path)
		if tex != null:
			var tr := TextureRect.new()
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.texture = tex
			tr.position = Vector2(10, 8)
			tr.size = Vector2(80, 80)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(tr)
	var num := PartsKit.label(_fmt(count), Rect2(0, 68, 96, 28), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	num.add_theme_color_override("font_outline_color", INK)
	num.add_theme_constant_override("outline_size", 4)
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(num)
	return cell
