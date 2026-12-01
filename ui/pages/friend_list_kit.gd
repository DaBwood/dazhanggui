extends Control

## 挚友列表页 · 零件库原生版（2026-12-01 起）
## 不走 FairyGUI 运行时：背景/标题条/统计条/圆卡/名签/底部功能栏全部由 assets/parts
## 的普通 PNG + 自绘 StyleBox 组成，布局照抄原件（模拟器 720×1280 截图换算到 750×1334）。
## 数据与交互仍走 friend_page：on_pick(row) 进详情、on_chat() 谈心、on_back() 回府邸。
## 对外接口与旧版 FriendFguiView 完全一致（ensure_built / refresh / set_energy / show_view）。

const DESIGN := Vector2(750, 1334)
const CLIP := Rect2(41, 132, 673, 888)
const CARD := Vector2(336, 370)
const STEP_X := 337.0
const STEP_Y := 370.0
const DISC := 300.0
const ROUND_DIR := "res://assets/portraits/friends_round/"
const FRIEND_BG := "res://assets/backgrounds/bg_friend_detail.png"

const GOLD := Color(0.96, 0.88, 0.70)
const GOLD_DIM := Color(0.82, 0.74, 0.58)
const BEIGE := Color(0.95, 0.90, 0.80)

const QUALITY_NAMES := ["普通", "普通", "优秀", "卓越", "传奇", "无双", "神话", "神话"]
const QUALITY_COLORS := {
	0: Color("#9aa0a6"),
	1: Color("#9aa0a6"),
	2: Color("#5cb85c"),
	3: Color("#4a90d9"),
	4: Color("#d9a441"),
	5: Color("#d94b4b"),
	6: Color("#a03c3c"),
	7: Color("#b06fd9"),
}

var on_pick: Callable = Callable()
var on_back: Callable = Callable()
var on_chat: Callable = Callable()
var auto_chat: bool = false

var _c: Node = null
var _design: Control = null
var _clip: Control = null
var _grid: Control = null
var _cards: Array = []
var _rows: Array = []
var _shown: Array = []
var _sort_talent := false
var _filter_quality := -1        # -1 = 全部
var _scroll_y := 0.0
var _pressing := false
var _dragging := false
var _drag_start := Vector2.ZERO
var _drag_base := 0.0

var _stat_count: Label = null
var _stat_friendly: Label = null
var _stat_talent: Label = null
var _sort_lbl: Label = null
var _energy_lbl: Label = null
var _auto_box: CheckBox = null
var _filter_nodes: Array = []
var _disc_style: StyleBoxFlat = null
var _pill_style: StyleBoxFlat = null
var _dot_style: StyleBoxFlat = null

func _init(p_c: Node) -> void:
	_c = p_c
	name = "FriendListKit"

func ensure_built(parent: Node) -> bool:
	if _design != null and is_instance_valid(_design):
		return true
	if not is_inside_tree() and parent != null:
		parent.add_child(self)
	# 宿主是 VBoxContainer（PageContainer/FriendPage/ListView）：尺寸由容器分配，不要用锚点撑满
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_design = Control.new()
	_design.name = "Design"
	_design.size = DESIGN
	_design.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_design)
	_fit()
	resized.connect(_fit)
	_build_bg()
	_build_header()
	_build_stats()
	_build_grid()
	_build_filter_row()
	_build_bottom()
	return true

func show_view(v: bool) -> void:
	visible = v

func _fit() -> void:
	if _design == null:
		return
	var s := size.x / DESIGN.x
	if s <= 0.0:
		s = 1.0
	_design.scale = Vector2(s, s)
	_design.position = Vector2.ZERO
	_design.size = Vector2(DESIGN.x, ceilf(size.y / s))

# ---------------- 背景 ----------------

func _build_bg() -> void:
	var tex_rect := TextureRect.new()
	tex_rect.name = "Bg"
	var tex := PartsKit.file_texture(FRIEND_BG)
	if tex != null:
		tex_rect.texture = tex
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.position = Vector2(0, -DESIGN.y * 0.06)
	tex_rect.size = Vector2(DESIGN.x, DESIGN.y * 1.12)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(tex_rect)
	var dim := ColorRect.new()
	dim.name = "BgDim"
	dim.color = Color(0.04, 0.03, 0.02, 0.34)
	dim.position = Vector2.ZERO
	dim.size = DESIGN
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(dim)

# ---------------- 顶部标题条 ----------------

func _build_header() -> void:
	_design.add_child(PartsKit.nine("Basic2/bgReturnPart", Rect2(0, 0, 343, 57)))
	var back := _click_area(Rect2(0, 0, 86, 64), _on_back)
	back.add_child(PartsKit.img("Basic/btnReturn", Rect2(2, -6, 68, 71)))
	_design.add_child(back)
	_design.add_child(PartsKit.label("挚友", Rect2(53, 10, 177, 40), 30, GOLD))
	var help := _click_area(Rect2(212, 4, 56, 52), _on_help)
	help.add_child(PartsKit.img("Basic2/btnHelp", Rect2(0, 0, 56, 52)))
	_design.add_child(help)

	# 右上「默认排序」下拉（点击在 友好/才华 之间切换，真排序不是假按钮）
	var sort_btn := _click_area(Rect2(589, 22, 151, 38), _on_sort)
	sort_btn.add_child(PartsKit.nine("Basic/comboBoxBtnBg", Rect2(0, 0, 151, 38)))
	var sl := PartsKit.label("默认排序", Rect2(10, 0, 116, 38), 22, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	sort_btn.add_child(sl)
	sort_btn.add_child(PartsKit.img("Basic/comboBoxBtnIcon", Rect2(120, 8, 26, 20)))
	_sort_lbl = sl
	_design.add_child(sort_btn)

# ---------------- 统计条 ----------------

func _build_stats() -> void:
	_design.add_child(PartsKit.nine("Basic2/infoBg7", Rect2(41, 88, 668, 44)))
	# 三段左对齐（原件 720 宽下大致起于 30 / 195 / 435，换算到 750 设计宽）
	_stat_count = PartsKit.label("", Rect2(48, 90, 160, 40), 24, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_stat_friendly = PartsKit.label("", Rect2(210, 90, 240, 40), 24, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_stat_talent = PartsKit.label("", Rect2(455, 90, 240, 40), 24, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_design.add_child(_stat_count)
	_design.add_child(_stat_friendly)
	_design.add_child(_stat_talent)

# ---------------- 卡片网格 ----------------

func _build_grid() -> void:
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.position = CLIP.position
	_clip.size = CLIP.size
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	_design.add_child(_clip)
	_grid = Control.new()
	_grid.name = "Grid"
	_grid.size = Vector2(CLIP.size.x, 0)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_grid)

func _circle_style(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(999)
	return sb

func _create_card() -> Control:
	var card := Control.new()
	card.name = "Card"
	card.size = CARD
	card.mouse_filter = Control.MOUSE_FILTER_STOP

	# 圆底：深色圆（立绘没到之前先有个底）
	if _disc_style == null:
		_disc_style = _circle_style(Color(0.10, 0.06, 0.05, 0.88))
		_disc_style.border_color = Color(0.55, 0.42, 0.24, 0.9)
		_disc_style.set_border_width_all(2)
	var disc := Panel.new()
	disc.name = "Disc"
	disc.position = Vector2.ZERO
	disc.size = Vector2(DISC, DISC)
	disc.add_theme_stylebox_override("panel", _disc_style)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(disc)

	# 立绘（friends_round 是现成的圆形立绘，直接盖住圆底）
	var pic := TextureRect.new()
	pic.name = "Pic"
	pic.position = Vector2.ZERO
	pic.size = Vector2(DISC, DISC)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pic)

	# 品质圆环（原件是一圈细发光边，颜色随品质）
	var ring := Panel.new()
	ring.name = "Ring"
	ring.position = Vector2(-7, -7)
	ring.size = Vector2(DISC + 14.0, DISC + 14.0)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(ring)

	# 锁定遮罩（未解锁的挚友压暗）
	var mask := ColorRect.new()
	mask.name = "Mask"
	mask.color = Color(0.05, 0.04, 0.03, 0.62)
	mask.position = Vector2.ZERO
	mask.size = Vector2(DISC, DISC)
	mask.visible = false
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(mask)

	# 竖排名签（米色签 + 深色字），贴在圆的右上
	var plaque := Panel.new()
	plaque.name = "Plaque"
	plaque.position = Vector2(274, 40)
	plaque.size = Vector2(38, 176)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color("#ece0bd")
	psb.set_corner_radius_all(6)
	psb.set_border_width_all(2)
	psb.border_color = Color("#a8853f")
	plaque.add_theme_stylebox_override("panel", psb)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(plaque)
	var nm := PartsKit.label("", Rect2(0, 0, 38, 176), 24, Color("#4a3418"))
	nm.name = "Name"
	plaque.add_child(nm)

	# 名签顶端红点（有关系待办时原件会亮）
	var dot := Panel.new()
	dot.name = "Dot"
	dot.position = Vector2(280, 24)
	dot.size = Vector2(26, 26)
	if _dot_style == null:
		_dot_style = _circle_style(Color("#e0413a"))
		_dot_style.border_color = Color(1, 0.92, 0.82, 0.85)
		_dot_style.set_border_width_all(2)
	dot.add_theme_stylebox_override("panel", _dot_style)
	dot.visible = false
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(dot)

	# 底部胶囊：❤ 友好  🌸 才华
	var pill := Panel.new()
	pill.name = "Pill"
	pill.position = Vector2(14, 272)
	pill.size = Vector2(300, 44)
	if _pill_style == null:
		_pill_style = StyleBoxFlat.new()
		_pill_style.bg_color = Color(0.07, 0.045, 0.03, 0.82)
		_pill_style.set_corner_radius_all(22)
		_pill_style.set_border_width_all(2)
		_pill_style.border_color = Color(0.72, 0.40, 0.36, 0.95)
	pill.add_theme_stylebox_override("panel", _pill_style)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pill)
	pill.add_child(PartsKit.img("Basic/imgIntimacy", Rect2(16, 7, 30, 30)))
	var fl := PartsKit.label("", Rect2(50, 0, 96, 44), 24, Color("#ffd9c9"), HORIZONTAL_ALIGNMENT_LEFT)
	fl.name = "Friendly"
	pill.add_child(fl)
	pill.add_child(PartsKit.img("Basic2/imgGlamour", Rect2(158, 7, 30, 30)))
	var tl := PartsKit.label("", Rect2(192, 0, 96, 44), 24, Color("#ffd9c9"), HORIZONTAL_ALIGNMENT_LEFT)
	tl.name = "Talent"
	pill.add_child(tl)

	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and int(ev.button_index) == MOUSE_BUTTON_LEFT and not ev.pressed:
			if not _dragging:
				_on_card_pressed(card))
	return card

func _ensure_card(idx: int) -> Control:
	while _cards.size() <= idx:
		var card := _create_card()
		_grid.add_child(card)
		_cards.append(card)
	return _cards[idx] as Control

# ---------------- 品质筛选行 ----------------

func _build_filter_row() -> void:
	var defs: Array = [
		{"label": "全", "quality": -1},
		{"label": "", "quality": 2},
		{"label": "", "quality": 3},
		{"label": "", "quality": 4},
		{"label": "", "quality": 5},
		{"label": "", "quality": 6},
	]
	for i in range(defs.size()):
		var d: Dictionary = defs[i]
		var q := int(d["quality"])
		var cx := 193.0 + float(i) * 57.0
		var btn := _click_area(Rect2(cx, 1068, 52, 52), _on_filter.bind(q))
		var ring := Panel.new()
		ring.name = "Ring"
		ring.size = Vector2(52, 52)
		var sb := _circle_style(Color(0.12, 0.08, 0.05, 0.85))
		sb.set_border_width_all(3)
		sb.border_color = GOLD if q < 0 else Color(QUALITY_COLORS.get(q, Color("#9aa0a6")))
		ring.add_theme_stylebox_override("panel", sb)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ring)
		if q < 0:
			btn.add_child(PartsKit.label("全", Rect2(0, 0, 52, 52), 24, GOLD))
		else:
			var qs := "res://assets/parts/Basic3/imgQuality" + str(q + 1) + ".png"
			if PartsKit.has_part("Basic3/imgQuality" + str(q + 1)):
				btn.add_child(PartsKit.img("Basic3/imgQuality" + str(q + 1), Rect2(9, 9, 34, 34)))
			else:
				btn.add_child(PartsKit.label(str(QUALITY_NAMES[q]).substr(0, 1), Rect2(0, 0, 52, 52), 22, BEIGE))
		_design.add_child(btn)
		_filter_nodes.append({"btn": btn, "ring": ring, "quality": q})

func _update_filter_style() -> void:
	for row in _filter_nodes:
		var ring := row["ring"] as Panel
		var sb := ring.get_theme_stylebox("panel") as StyleBoxFlat
		if sb == null:
			continue
		var q := int(row["quality"])
		var active := q == _filter_quality
		sb.border_color = (GOLD if q < 0 else Color(QUALITY_COLORS.get(q, Color("#9aa0a6")))) if active else Color(0.35, 0.29, 0.20, 0.9)
		sb.set_border_width_all(3 if active else 2)

# ---------------- 底部功能栏 ----------------

func _build_bottom() -> void:
	# 旅行册（左）
	_design.add_child(_icon_button("travel", Rect2(18, 1104, 98, 98), Callable()))
	# 美名录 / 技能加成 / 萍水相逢
	_design.add_child(_icon_button("minglu", Rect2(150, 1186, 84, 84), Callable()))
	_design.add_child(_icon_button("jinneng", Rect2(256, 1186, 84, 84), Callable()))
	_design.add_child(_icon_button("pingshui", Rect2(362, 1186, 84, 84), Callable()))
	# 精力 + 一键谈心
	_energy_lbl = PartsKit.label("精力:-", Rect2(470, 1180, 150, 32), 22, BEIGE, HORIZONTAL_ALIGNMENT_LEFT)
	_design.add_child(_energy_lbl)
	_auto_box = CheckBox.new()
	_auto_box.name = "AutoChat"
	_auto_box.text = "一键谈心"
	_auto_box.focus_mode = Control.FOCUS_NONE
	_auto_box.position = Vector2(466, 1216)
	_auto_box.add_theme_font_size_override("font_size", 22)
	_auto_box.add_theme_color_override("font_color", BEIGE)
	_auto_box.add_theme_color_override("font_outline_color", Color(0.16, 0.10, 0.05))
	_auto_box.add_theme_constant_override("outline_size", 4)
	_auto_box.toggled.connect(func(pressed: bool) -> void:
		auto_chat = pressed)
	_design.add_child(_auto_box)
	# 谈心大按钮（右）
	_design.add_child(_icon_button("talk", Rect2(596, 1104, 104, 112), _on_chat_pressed))

func _icon_button(key: String, rect: Rect2, cb: Callable) -> Control:
	var btn := _click_area(rect, cb)
	var path := "res://assets/ui/btn/" + key + ".png"
	var tex := PartsKit.file_texture(path)
	if tex != null:
		var pic := TextureRect.new()
		pic.texture = tex
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.position = Vector2.ZERO
		pic.size = rect.size
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(pic)
	return btn

# ---------------- 数据 ----------------

func refresh(rows: Array) -> void:
	if _grid == null:
		return
	_rows = rows
	_shown = []
	var total_friendly := 0
	var total_talent := 0
	var unlocked := 0
	for row in rows:
		if bool(row.get("locked", false)):
			continue
		unlocked += 1
		total_friendly += int(row.get("friendly", 0))
		total_talent += int(row.get("talent", 0))
		if _filter_quality >= 0 and _quality_of(row) != _filter_quality:
			continue
		_shown.append(row)
	_shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if _sort_talent:
			return int(a.get("talent", 0)) > int(b.get("talent", 0))
		return int(a.get("friendly", 0)) > int(b.get("friendly", 0)))
	_stat_count.text = "挚友数量: %d" % unlocked
	_stat_friendly.text = "总友好: %d" % total_friendly
	_stat_talent.text = "总才华: %d" % total_talent
	_sort_lbl.text = "才华排序" if _sort_talent else "默认排序"
	var total := _shown.size()
	for i in range(total):
		var card := _ensure_card(i)
		card.visible = true
		card.position = Vector2(float(i % 2) * STEP_X, float(i / 2) * STEP_Y)
		_bind_card(card, _shown[i])
	for i in range(total, _cards.size()):
		(_cards[i] as Control).visible = false
	var row_count := int(ceil(float(total) / 2.0))
	_grid.size = Vector2(CLIP.size.x, float(row_count) * STEP_Y)
	_scroll_y = 0.0
	_grid.position = Vector2.ZERO
	_update_filter_style()

func _quality_of(row: Dictionary) -> int:
	var q := int(row.get("quality", 0))
	if q > 0:
		return q
	var fid := str(row.get("id", ""))
	if _c != null and _c.friend_page != null:
		return int(_c.friend_page._friend_quality(fid))
	return 0

func _bind_card(card: Control, row: Dictionary) -> void:
	var fid := str(row.get("id", ""))
	var locked := bool(row.get("locked", false))
	var q := _quality_of(row)
	card.set_meta("row", row)
	card.name = "Card_" + fid
	var pic := card.get_node("Pic") as TextureRect
	var path := str(row.get("portrait", ""))
	if path == "":
		path = ROUND_DIR + fid + ".png"
	pic.texture = PartsKit.file_texture(path)
	pic.visible = pic.texture != null
	(card.get_node("Mask") as ColorRect).visible = locked
	var ring := card.get_node("Ring") as Panel
	var rsb := ring.get_theme_stylebox("panel") as StyleBoxFlat
	if rsb == null:
		rsb = _circle_style(Color(0, 0, 0, 0))
		ring.add_theme_stylebox_override("panel", rsb)
	rsb.bg_color = Color(0, 0, 0, 0)
	rsb.set_corner_radius_all(999)
	rsb.set_border_width_all(4)
	rsb.border_color = Color(QUALITY_COLORS.get(q, Color("#9aa0a6"))).lightened(0.15)
	var plaque := card.get_node("Plaque") as Panel
	var psb := plaque.get_theme_stylebox("panel") as StyleBoxFlat
	var cname := str(row.get("name", ""))
	(plaque.get_node("Name") as Label).text = "\n".join(cname.split())
	if locked:
		psb.bg_color = Color("#b9b2a2")
		psb.border_color = Color("#7d7261")
	else:
		psb.bg_color = Color("#ece0bd")
		psb.border_color = Color("#a8853f")
	(card.get_node("Dot") as Panel).visible = not locked and int(row.get("friendly", 0)) > 0
	var pill := card.get_node("Pill") as Panel
	pill.visible = not locked
	(pill.get_node("Friendly") as Label).text = str(int(row.get("friendly", 0)))
	(pill.get_node("Talent") as Label).text = str(int(row.get("talent", 0)))

func set_energy(cur: int, capv: int) -> void:
	if _energy_lbl != null:
		_energy_lbl.text = "精力:%d/%d" % [cur, capv]

# ---------------- 交互 ----------------

func _click_area(rect: Rect2, cb: Callable) -> Control:
	var area := Control.new()
	area.position = rect.position
	area.size = rect.size
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and int(ev.button_index) == MOUSE_BUTTON_LEFT:
			cb.call())
	return area

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _grid == null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_scroll(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_scroll(-1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressing = true
				_dragging = false
				_drag_start = event.position
				_drag_base = _scroll_y
			else:
				_pressing = false
	elif event is InputEventMouseMotion and _pressing:
		var dy: float = event.position.y - _drag_start.y
		if not _dragging and absf(dy) > 10.0:
			_dragging = true
		if _dragging:
			_apply_scroll(_drag_base + dy)

func _scroll(dir: float) -> void:
	_apply_scroll(_scroll_y + dir * -160.0)

func _apply_scroll(want: float) -> void:
	var max_scroll := maxf(0.0, _grid.size.y - CLIP.size.y)
	_scroll_y = clampf(want, -max_scroll, 0.0)
	_grid.position.y = _scroll_y

func _on_back() -> void:
	if on_back.is_valid():
		on_back.call()

func _on_help() -> void:
	if _c != null:
		_c._show_success_popup("挚友：送礼提升友好，谈心消耗精力", 2.0, "info")

func _on_sort() -> void:
	_sort_talent = not _sort_talent
	refresh(_rows)

func _on_filter(q: int) -> void:
	_filter_quality = q
	refresh(_rows)

func _on_chat_pressed() -> void:
	if on_chat.is_valid():
		on_chat.call()

func _on_card_pressed(card: Control) -> void:
	if not card.has_meta("row"):
		return
	if on_pick.is_valid():
		on_pick.call(card.get_meta("row"))
