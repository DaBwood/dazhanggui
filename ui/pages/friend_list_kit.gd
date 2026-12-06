extends Control

## 挚友列表页 · 零件库原生版（2026-12-01 起）
## 不走 FairyGUI 运行时：背景/标题条/统计条/圆卡/名签/底部功能栏全部由 assets/parts
## 的普通 PNG + 自绘 StyleBox 组成，布局照抄原件（模拟器 720×1280 截图换算到 750×1334）。
## 数据与交互仍走 friend_page：on_pick(row) 进详情、on_chat() 谈心、on_back() 回府邸。
## 对外接口与旧版 FriendFguiView 完全一致（ensure_built / refresh / set_energy / show_view）。

const DESIGN := Vector2(750, 1334)
const CLIP := Rect2(41, 132, 673, 980)
const CARD := Vector2(336, 370)
const STEP_X := 337.0
const STEP_Y := 370.0
const DISC := 272.0
const DISC_PAD := 14.0          # 圆底外扩，留出品质色光晕；DISC_OFF 必须 ≥ DISC_PAD，否则被 CLIP 裁口
const DISC_OFF := 18.0          # (CARD.x 336 - DISC 272) / 2
# 2026-12-02：从 friends/ 高清立绘重裁的 480 圆图（tools/portrait_rebuild.py）；
# 2026-12-05 起 117 个挚友全部有卡（重裁 97 + half 兜底 20），half / round 目录已下线
const CARD_DIR := "res://assets/portraits/friends_card/"
const FRIEND_BG := "res://assets/backgrounds/bg_friend_detail.png"

const GOLD := Color(0.96, 0.88, 0.70)
const GOLD_DIM := Color(0.82, 0.74, 0.58)
const BEIGE := Color(0.95, 0.90, 0.80)

const QUALITY_NAMES := ["普通", "普通", "优秀", "卓越", "传奇", "无双", "神话", "神话"]
## 挚友品质（原作 BeautyDB：1 普通 2 优秀 3 卓越 4 传奇 5 无双）。
## 配色按项目口径（AGENTS.md 品质色）：优秀蓝 / 卓越紫 / 传奇橙 / 无双红；普通无档色，用灰。
const QUALITY_COLORS := {
	0: Color("#9aa0a6"),
	1: Color("#9aa0a6"),
	2: Color("#3498db"),
	3: Color("#9b59b6"),
	4: Color("#e67e22"),
	5: Color("#e74c3c"),
	6: Color("#a03c3c"),
	7: Color("#b06fd9"),
}

## 职业筛选（2026-12-01 起）：原件底部是「全 + 士农工商侠」六个金环圆钮，
## 图标用 assets/common/career_*.png（256×256 带金环，等比缩进 54px 圆钮）。
const CAREER_ORDER := ["士", "农", "工", "商", "侠"]
const CAREER_ICONS := {
	"士": "res://assets/common/career_shi.png",
	"农": "res://assets/common/career_nong.png",
	"工": "res://assets/common/career_gong.png",
	"商": "res://assets/common/career_shang.png",
	"侠": "res://assets/common/career_xia.png",
}
const BOTTOM_Y := 1172.0      # 职业筛选圈所在行；挚友页不挂全局底部导航栏，操作栏整体贴 1334 底边
const TITLE_H := 64.0         # 「未结识的挚友」分隔标题占一整行

var on_pick: Callable = Callable()
var on_back: Callable = Callable()
var on_chat: Callable = Callable()
var auto_chat: bool = false

var _c: Node = null
var _design: Control = null
var _clip: Control = null
var _grid: Control = null
var _cards: Array = []        # 卡片对象池（只为可见区创建，滚动时复用）
var _slots: Array = []        # 每张挚友卡的布局槽位 {y, col, idx}
var _title_y := -1.0          # 「未结识的挚友」标题的 y；<0 表示没有未解锁挚友
var _title_lbl: Label = null
var _rows: Array = []
var _shown: Array = []
var _sort_talent := false
var _filter_category := ""       # "" = 全部；否则「士/农/工/商/侠」
var _scroll_y := 0.0
var _pressing := false
var _dragging := false
var _drag_start := Vector2.ZERO
var _drag_base := 0.0
var _prefetch_timer: Timer = null
var _prefetch_cursor := 0        # 立绘纹理分帧预取游标，避免滚动时现解码新卡导致卡顿

var _stat_count: Label = null
var _stat_friendly: Label = null
var _stat_talent: Label = null
var _sort_lbl: Label = null
var _energy_lbl: Label = null
var _auto_btn: Control = null
var _auto_tick: Label = null
var _auto_box_sb: StyleBoxFlat = null
var _filter_nodes: Array = []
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
	_prefetch_timer = Timer.new()
	_prefetch_timer.one_shot = false
	_prefetch_timer.wait_time = 0.016
	_prefetch_timer.timeout.connect(_on_prefetch_tick)
	add_child(_prefetch_timer)
	return true

## 分帧预载立绘纹理：进页后每帧解 4 张，滚到新屏时命中 PartsKit 缓存，不再当场解码
func _on_prefetch_tick() -> void:
	if _prefetch_cursor >= _shown.size():
		_prefetch_timer.stop()
		return
	var n := 0
	while _prefetch_cursor < _shown.size() and n < 4:
		var fid := str(_shown[_prefetch_cursor].get("id", ""))
		PartsKit.file_texture(CARD_DIR + fid + ".png")
		_prefetch_cursor += 1
		n += 1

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
		# 原作是把这一整张背景「纵向拉长」铺满屏幕（不是等比裁切）：
		# 用 KEEP_ASPECT_COVERED 会把下半截深色地面裁掉、露出生硬的横带，看着像背景被截断
		tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.position = Vector2.ZERO
	tex_rect.size = Vector2(DESIGN.x, DESIGN.y * 1.02)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(tex_rect)
	var dim := ColorRect.new()
	dim.name = "BgDim"
	# 2026-12-01：压暗从 0.34 降到 0.16 —— 这张背景图下半本来就是深色地面，
	# 再压一层会让底部栏区域变成一块突兀的灰色横带（背景看起来像被截断）
	dim.color = Color(0.04, 0.03, 0.02, 0.16)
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
	# 已结识 / 未结识之间的分隔标题（原作同款）
	_title_lbl = PartsKit.label(" 未结识的挚友 ", Rect2(0, 0, CLIP.size.x, TITLE_H), 26, Color("#e8d7a8"), HORIZONTAL_ALIGNMENT_CENTER)
	_title_lbl.name = "LockedTitle"
	_title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.16, 0.10, 0.05))
	_title_lbl.add_theme_constant_override("outline_size", 6)
	_title_lbl.visible = false
	_grid.add_child(_title_lbl)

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

	# 圆底：整圆铺品质色背景（颜色在 _bind_card 里按品质刷）
	var dsb_card := _circle_style(Color(0.10, 0.06, 0.05, 1.0))
	var disc := Panel.new()
	disc.name = "Disc"
	disc.position = Vector2(DISC_OFF - DISC_PAD, DISC_OFF - DISC_PAD)
	disc.size = Vector2(DISC + DISC_PAD * 2.0, DISC + DISC_PAD * 2.0)
	disc.add_theme_stylebox_override("panel", dsb_card)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(disc)

	# 立绘：friends_card 的圆形半身像，铺满圆底 —— 人物轮廓外自然透出品质色背景（原作同款）
	var pic := TextureRect.new()
	pic.name = "Pic"
	pic.position = Vector2(DISC_OFF, DISC_OFF)
	pic.size = Vector2(DISC, DISC)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(pic)

	# 最外圈细金边（与品质无关，固定金色）。
	# 注意：StyleBoxFlat 的 border_color 首次赋值会重建圆角描边几何（实测 ~25ms），
	# 这里建卡时设一次，_bind_card 里绝不重复设置，否则滚动时每张新卡都要卡 25ms。
	var ring := Panel.new()
	ring.name = "Ring"
	ring.position = Vector2(DISC_OFF - DISC_PAD, DISC_OFF - DISC_PAD)
	ring.size = Vector2(DISC + DISC_PAD * 2.0, DISC + DISC_PAD * 2.0)
	var rsb := _circle_style(Color(0, 0, 0, 0))
	rsb.set_border_width_all(1)
	rsb.border_color = Color("#e6c98a")
	ring.add_theme_stylebox_override("panel", rsb)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(ring)

	# 锁定遮罩（未解锁的挚友压暗；圆形，避免盖出方形色块）
	var mask := Panel.new()
	mask.name = "Mask"
	mask.position = Vector2(DISC_OFF, DISC_OFF)
	mask.size = Vector2(DISC, DISC)
	mask.add_theme_stylebox_override("panel", _circle_style(Color(0.05, 0.04, 0.03, 0.55)))
	mask.visible = false
	mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(mask)

	# 竖排名签（米色签 + 深色字），贴在圆的右上
	var plaque := Panel.new()
	plaque.name = "Plaque"
	plaque.position = Vector2(262, 40)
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
	dot.position = Vector2(268, 24)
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
	pill.position = Vector2(14, 258)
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

func _ensure_pool(n: int) -> void:
	while _cards.size() < n:
		var card := _create_card()
		_grid.add_child(card)
		_cards.append(card)

## 计算每张卡的槽位：已解锁按网格在前，未解锁排在「未结识的挚友」标题之后
func _compute_slots() -> void:
	_slots.clear()
	_title_y = -1.0
	var u := 0
	for row in _shown:
		if not bool(row.get("locked", false)):
			u += 1
	var r1 := int(ceil(float(u) / 2.0))
	var total := _shown.size()
	if u < total:
		_title_y = float(r1) * STEP_Y
	var y_locked := float(r1) * STEP_Y + TITLE_H
	var iu := 0
	var il := 0
	for i in range(total):
		if bool(_shown[i].get("locked", false)):
			_slots.append({"y": y_locked + float(il / 2) * STEP_Y, "col": il % 2, "idx": i})
			il += 1
		else:
			_slots.append({"y": float(iu / 2) * STEP_Y, "col": iu % 2, "idx": i})
			iu += 1

## 只给可见区（上下各留 1 行缓冲）分配卡片，滚动时复用；117 张卡不再一次性创建
func _layout_cards() -> void:
	if _grid == null:
		return
	var top := -_scroll_y - STEP_Y
	var bottom := -_scroll_y + CLIP.size.y + STEP_Y
	var need := 0
	for s in _slots:
		var y := float(s["y"])
		if y > bottom or y + STEP_Y < top:
			continue
		_ensure_pool(need + 1)
		var card := _cards[need] as Control
		need += 1
		card.visible = true
		card.position = Vector2(float(s["col"]) * STEP_X, y)
		var row: Dictionary = _shown[int(s["idx"])]
		var sig := str(row.get("id", "")) + "|" + str(row.get("locked", false)) + "|" + str(_quality_of(row))
		if str(card.get_meta("sig", "")) != sig:
			card.set_meta("sig", sig)
			_bind_card(card, row)
	for i in range(need, _cards.size()):
		(_cards[i] as Control).visible = false
	if _title_lbl != null:
		_title_lbl.visible = _title_y >= top and _title_y <= bottom
		_title_lbl.position = Vector2(0, _title_y)

# ---------------- 职业筛选行（全 + 士农工商侠） ----------------

func _build_filter_row() -> void:
	# 2026-12-01：原件底部就是「全 + 五个职业」六个金环圆钮，不是品质筛选
	var cats: Array = [""]
	cats.append_array(CAREER_ORDER)
	var bubble := 58.0
	var step := 62.0
	var x0 := 154.0
	for i in range(cats.size()):
		var cat := str(cats[i])
		var btn := _click_area(Rect2(x0 + float(i) * step, BOTTOM_Y, bubble, bubble), _on_filter.bind(cat))
		var ring := Panel.new()
		ring.name = "Ring"
		ring.size = Vector2(bubble, bubble)
		var sb := _circle_style(Color(0.12, 0.08, 0.05, 0.85))
		sb.set_border_width_all(3)
		sb.border_color = GOLD if cat == "" else GOLD_DIM
		ring.add_theme_stylebox_override("panel", sb)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(ring)
		if cat == "":
			if PartsKit.has_part("Basic/imgOccupation0"):
				btn.add_child(PartsKit.img("Basic/imgOccupation0", Rect2(4, 4, bubble - 8.0, bubble - 8.0)))
			else:
				btn.add_child(PartsKit.label("全", Rect2(0, 0, bubble, bubble), 24, GOLD))
		else:
			var tex := PartsKit.file_texture(CAREER_ICONS[cat])
			if tex != null:
				var pic := TextureRect.new()
				pic.texture = tex
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				pic.position = Vector2(3, 3)
				pic.size = Vector2(bubble - 6.0, bubble - 6.0)
				pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
				btn.add_child(pic)
		_design.add_child(btn)
		_filter_nodes.append({"btn": btn, "ring": ring, "cat": cat})

func _update_filter_style() -> void:
	for row in _filter_nodes:
		var ring := row["ring"] as Panel
		var sb := ring.get_theme_stylebox("panel") as StyleBoxFlat
		if sb == null:
			continue
		var cat := str(row["cat"])
		var active := cat == _filter_category
		if active:
			sb.border_color = GOLD
			sb.set_border_width_all(4)
		else:
			sb.border_color = Color(0.35, 0.29, 0.20, 0.9)
			sb.set_border_width_all(2)

# ---------------- 底部功能栏 ----------------

func _build_bottom() -> void:
	# 旅行册（左，跨两带的大图标；原件自带「旅行册」字样）
	_design.add_child(_icon_button("travel", Rect2(14, 1162, 100, 100), Callable()))
	# 美名录 / 技能加成 / 萍水相逢（下带，一排 72×72 金框钮，与筛选圈左对齐）
	_design.add_child(_icon_button("minglu", Rect2(148, 1240, 72, 72), Callable()))
	_design.add_child(_icon_button("jinneng", Rect2(234, 1240, 72, 72), Callable()))
	_design.add_child(_icon_button("pingshui", Rect2(320, 1240, 72, 72), Callable()))
	# 精力 + 绿色加号（一键补满，后续接购买）
	_energy_lbl = PartsKit.label("精力:-", Rect2(438, 1206, 120, 28), 20, BEIGE, HORIZONTAL_ALIGNMENT_LEFT)
	_design.add_child(_energy_lbl)
	var plus := _click_area(Rect2(552, 1204, 26, 30), _on_energy_plus)
	plus.add_child(PartsKit.label("+", Rect2(0, 0, 26, 30), 26, Color("#3ddc84"), HORIZONTAL_ALIGNMENT_CENTER))
	_design.add_child(plus)
	# 一键谈心：自绘绿勾（原件是「绿方块 + 白勾」，原生 CheckBox 是黑方框，对不上）
	_auto_btn = _click_area(Rect2(438, 1240, 148, 40), _on_auto_toggle)
	var abox := Panel.new()
	abox.name = "AutoBox"
	abox.position = Vector2(0, 4)
	abox.size = Vector2(30, 30)
	_auto_box_sb = _circle_style(Color(0.10, 0.07, 0.04, 0.9))
	_auto_box_sb.set_corner_radius_all(5)
	_auto_box_sb.set_border_width_all(2)
	_auto_box_sb.border_color = Color(0.45, 0.40, 0.30, 0.9)
	abox.add_theme_stylebox_override("panel", _auto_box_sb)
	_auto_btn.add_child(abox)
	_auto_tick = PartsKit.label("✓", Rect2(0, 2, 30, 30), 22, Color("#3ddc84"), HORIZONTAL_ALIGNMENT_CENTER)
	_auto_tick.name = "AutoTick"
	_auto_tick.visible = false
	_auto_btn.add_child(_auto_tick)
	_auto_btn.add_child(PartsKit.label("一键谈心", Rect2(38, 4, 120, 32), 20, BEIGE, HORIZONTAL_ALIGNMENT_LEFT))
	_design.add_child(_auto_btn)
	# 谈心大按钮（右下）。原件 talk.png 自带红点角标，别再叠一个（会变成两个红点）
	_design.add_child(_icon_button("talk", Rect2(586, 1150, 112, 120), _on_chat_pressed))

func _on_auto_toggle() -> void:
	auto_chat = not auto_chat
	if _auto_tick != null:
		_auto_tick.visible = auto_chat
	if _auto_box_sb != null:
		_auto_box_sb.bg_color = Color(0.10, 0.07, 0.04, 0.9) if not auto_chat else Color(0.16, 0.42, 0.24, 0.95)
		_auto_box_sb.border_color = Color(0.45, 0.40, 0.30, 0.9) if not auto_chat else Color(0.24, 0.78, 0.46, 1.0)

func _on_energy_plus() -> void:
	if _c != null:
		_c._show_success_popup("精力：后续版本开放购买", 2.0, "info")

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
		var locked := bool(row.get("locked", false))
		if not locked:
			unlocked += 1
			total_friendly += int(row.get("friendly", 0))
			total_talent += int(row.get("talent", 0))
		if _filter_category != "" and _category_of(row) != _filter_category:
			continue
		_shown.append(row)
	_shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var la := bool(a.get("locked", false))
		var lb := bool(b.get("locked", false))
		if la != lb:
			return not la
		if _sort_talent:
			return int(a.get("talent", 0)) > int(b.get("talent", 0))
		return int(a.get("friendly", 0)) > int(b.get("friendly", 0)))
	_stat_count.text = "挚友数量: %d" % unlocked
	_stat_friendly.text = "总友好: %d" % total_friendly
	_stat_talent.text = "总才华: %d" % total_talent
	_sort_lbl.text = "才华排序" if _sort_talent else "默认排序"
	_compute_slots()
	var bottom_y := 0.0
	for s in _slots:
		bottom_y = maxf(bottom_y, float(s["y"]) + STEP_Y)
	if _title_y >= 0.0:
		bottom_y = maxf(bottom_y, _title_y + TITLE_H)
	_grid.size = Vector2(CLIP.size.x, bottom_y)
	_scroll_y = 0.0
	_grid.position = Vector2.ZERO
	# 品质只算一次，滚动时 _layout_cards 每帧要判 sig，不再逐帧回调 friend_page
	for row in _shown:
		row["_q"] = _quality_of(row)
	_layout_cards()
	_update_filter_style()
	_prefetch_cursor = 0
	if _prefetch_timer != null:
		_prefetch_timer.start()

func _quality_of(row: Dictionary) -> int:
	if row.has("_q"):
		return int(row["_q"])
	var q := int(row.get("quality", 0))
	if q > 0:
		return q
	var fid := str(row.get("id", ""))
	if _c != null and _c.friend_page != null:
		return int(_c.friend_page._friend_quality(fid))
	return 0

## 职业（士/农/工/商/侠）：rows 里带就用，老数据回查 friends 配置
func _category_of(row: Dictionary) -> String:
	var cat := str(row.get("category", ""))
	if cat != "":
		return cat
	var fid := str(row.get("id", ""))
	if _c != null and _c.data != null:
		if _c.data.friends.has(fid):
			return str(_c.data.friends[fid].get("category", ""))
		if _c.data.has_method("get_friend_config"):
			return str(_c.data.get_friend_config(fid).get("category", ""))
	return ""

func _bind_card(card: Control, row: Dictionary) -> void:
	var fid := str(row.get("id", ""))
	var locked := bool(row.get("locked", false))
	var q := _quality_of(row)
	card.set_meta("row", row)
	card.name = "Card_" + fid
	var pic := card.get_node("Pic") as TextureRect
	# 列表统一用 friends_card（480 圆形半身像）：人物轮廓外透出品质色圆底（原作同款）；
	# 2026-12-05 起 friends_card 已补齐全部 117 个挚友，不再需要 half / round 回退
	var tex := PartsKit.file_texture(CARD_DIR + fid + ".png")
	if tex == null:
		var path := str(row.get("portrait", ""))
		if path != "":
			tex = PartsKit.file_texture(path)
	pic.texture = tex
	pic.visible = tex != null
	(card.get_node("Mask") as Panel).visible = locked
	# 品质色 = 整个圆底的背景色（卓越紫/传奇橙/无双红），半身像的透明处自然透出；
	# 外圈金边在 _create_card 里一次设好，这里不再碰（改 border_color 要重建圆角几何，很贵）
	var disc := card.get_node("Disc") as Panel
	var dsb := disc.get_theme_stylebox("panel") as StyleBoxFlat
	if dsb != null:
		var qc := Color(QUALITY_COLORS.get(q, Color("#9aa0a6")))
		dsb.bg_color = Color(qc.r * 0.72, qc.g * 0.72, qc.b * 0.72, 0.95)
		dsb.set_border_width_all(0)
		dsb.border_color = Color(0, 0, 0, 0)
		dsb.shadow_color = Color(qc.r, qc.g, qc.b, 0.4)
		dsb.shadow_size = 14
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
			# 2026-12-01：底部旅行册/美名录/技能加成/萍水相逢暂未接线（传空 Callable），
			# 空 Callable 直接 call() 会抛 null 实例错误，这里显式守卫，点了只是无反应
			if not cb.is_valid():
				return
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
			# 拖动量是视口像素，_scroll_y 是设计稿坐标：除以当前缩放，内容才会严格跟手
			var k := 1.0
			if _design != null and _design.scale.y > 0.001:
				k = 1.0 / _design.scale.y
			_apply_scroll(_drag_base + dy * k)

func _scroll(dir: float) -> void:
	_apply_scroll(_scroll_y + dir * -160.0)

func _apply_scroll(want: float) -> void:
	var max_scroll := maxf(0.0, _grid.size.y - CLIP.size.y)
	_scroll_y = clampf(want, -max_scroll, 0.0)
	_grid.position.y = _scroll_y
	_layout_cards()

func _on_back() -> void:
	if on_back.is_valid():
		on_back.call()

func _on_help() -> void:
	if _c != null:
		_c._show_success_popup("挚友：送礼提升友好，谈心消耗精力", 2.0, "info")

func _on_sort() -> void:
	_sort_talent = not _sort_talent
	refresh(_rows)

func _on_filter(cat: String) -> void:
	_filter_category = cat
	refresh(_rows)

func _on_chat_pressed() -> void:
	if on_chat.is_valid():
		on_chat.call()

func _on_card_pressed(card: Control) -> void:
	if not card.has_meta("row"):
		return
	if on_pick.is_valid():
		on_pick.call(card.get_meta("row"))
