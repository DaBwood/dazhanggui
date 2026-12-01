extends Control

## 门客详情 · 零件库原生版（2026-12-01 起）
## 不走 FairyGUI 运行时：所有框/条/印章/按钮都是 assets/parts 下的普通 PNG + 原生 Control。
## 布局坐标照抄原件 Patrons/Info（dzg-dev/tools/_layout_Patrons_Info.json，527 节点）。
## 数据与交互沿用 hero_page 的既有实现（payload 与 FGUI 版同构），本页不算任何业务逻辑。

const DESIGN := Vector2(750, 1334)
const HERO_ART := "res://assets/heroes/"
const PORTRAIT_DIR := "res://assets/portraits/heroes/"
const ITEM_ICON_DIR := "res://assets/items/icons/"
const SKILL_ICON_DIR := "res://assets/skill_icons/"
const TAB_IDS: Array = ["skill", "shop", "costume", "halo"]
const TAB_TITLES: Array = ["技能", "副业", "服装", "光环"]
const MAX_HERO_LEVEL := 765

# 原件坐标（750×1334）
const PANEL_RECT := Rect2(17, 1004, 718, 305)
const TAB_RECTS: Array = [
	Rect2(55, 964, 154, 50), Rect2(227, 964, 154, 50),
	Rect2(399, 964, 154, 50), Rect2(569, 964, 154, 50),
]
const SLOT_RECTS: Array = [
	Rect2(22, 776, 114, 105), Rect2(161, 776, 114, 105),
	Rect2(294, 776, 114, 105), Rect2(429, 777, 114, 105),
]
const SLOT_BAR_RECTS: Array = [
	Rect2(20, 856, 120, 34), Rect2(155, 856, 120, 34),
	Rect2(290, 856, 120, 34), Rect2(425, 857, 120, 34),
]
const SLOT_NAMES: Array = ["珍兽", "鱼类", "促织", "守护"]
const SLOT_KEYS: Array = ["beast", "fish", "cricket_name", "guardian"]
const SLOT_LV_KEYS: Array = ["beast_lv", "fish_lv", "cricket_lv", "guardian_lv"]

# 晋升印章：机制名 → 零件名（Patrons 包）
const PROMO_ART: Dictionary = {
	"赋诗": "btnFushi", "厨艺": "imgBtn1", "晋升": "btnPromotion1", "修炼": "btnPractice",
	"摸金": "btnTomb", "辅政": "btnLevelUp", "军旅": "img_junlv", "续缘": "btnXuYuan1",
	"通财": "btn_Tongcai", "祈愿": "btnQiYue1", "易师": "btn_change", "破魔": "btnExorcism",
	"血战": "btnBlood", "突破": "btnBreak", "灵犀": "btnLingXi", "凤魁": "btnPractice2",
}

const APTITUDE_PILL_ICON := "res://assets/items/icons/110005.png"
const BAIYE_ICON := "res://assets/items/icons/101027.png"
const EXPERIENCE_ICON := "res://assets/items/icons/101002.png"
const CHECK_ON_ICON := "res://assets/common/check_on.png"
const CHECK_OFF_ICON := "res://assets/common/check_off.png"

const GOLD := Color(0.98, 0.88, 0.68)
const GOLD_HI := Color(1.0, 0.84, 0.45)
const WHITE := Color(1, 0.97, 0.90)

var _c: Node = null
var _host: Control = null
var _payload: Dictionary = {}
var _hero_id := ""
var _tab := 0
var _items: Array = []
var _sel: Dictionary = {"skill": 0, "shop": 0, "costume": 0, "halo": 0}
var _design: Control = null
var _bg: TextureRect = null
var _layer_dyn: Control = null
var _tab_nodes: Array = []
var _slot_nodes: Array = []
var _seal_shader: Shader = null

func setup(p_c: Node) -> void:
	_c = p_c
	name = "PatronsInfoKit"
	mouse_filter = Control.MOUSE_FILTER_STOP

func open(host: Control, payload: Dictionary) -> void:
	_host = host
	_payload = payload
	_hero_id = str(payload.get("id", payload.get("hero_id", "")))
	if _design == null:
		_build(host)
	_bind()

func close() -> void:
	var cb: Callable = _payload.get("on_close", Callable())
	if cb.is_valid():
		cb.call()
	else:
		if _host != null:
			_host.visible = true
		queue_free()

# ── 骨架 ────────────────────────────────────────────────
func _build(host: Control) -> void:
	if get_parent() == null:
		host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_design = Control.new()
	_design.name = "Design"
	_design.size = DESIGN
	_design.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_design)
	_fit()
	resized.connect(_fit)
	_build_bg()
	_build_portrait()
	_build_top()
	_build_badges()
	_build_name_plate()
	_build_income()
	_build_attr_bar()
	_build_animals()
	_build_side_buttons()
	_build_seals()
	_build_level_cost()
	_build_tabs()
	_build_panel()
	_layer_dyn = Control.new()
	_layer_dyn.name = "Dyn"
	_layer_dyn.size = DESIGN
	_layer_dyn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(_layer_dyn)

func _fit() -> void:
	if _design == null:
		return
	var s := size.x / DESIGN.x
	if s <= 0.0:
		s = 1.0
	_design.scale = Vector2(s, s)
	_design.position = Vector2.ZERO
	_design.size = Vector2(DESIGN.x, maxf(DESIGN.y, ceilf(size.y / s)))
	if _bg != null:
		_bg.size = _design.size

# ── 背景 ────────────────────────────────────────────────
var _portrait: TextureRect = null

# 立绘层：原件是 skeletonContainer（750×1334，居中保持比例）。这里是普通 PNG 立绘，
# 直接铺满设计区、保持宽高比居中，效果等价（原作那块也是整屏底图层）。
func _build_portrait() -> void:
	var tex_rect := TextureRect.new()
	tex_rect.name = "Portrait"
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.position = Vector2.ZERO
	tex_rect.size = DESIGN
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(tex_rect)
	_portrait = tex_rect


func _bind_portrait() -> void:
	if _portrait == null:
		return
	_portrait.texture = _hero_texture(_hero_key())


# 立绘取图口径与 FGUI 版一致（先看穿戴服装，再回落 portraits/heroes）
func _hero_texture(p_id: String) -> Texture2D:
	var dt = _c.get("data") if _c != null else null
	if dt != null and dt.get("costume_system") != null:
		var cp: String = dt.costume_system.get_worn_cos_path(p_id)
		if cp != "" and ResourceLoader.exists(cp):
			var res := load(cp)
			if res is Texture2D:
				return res as Texture2D
	return _file_tex(PORTRAIT_DIR + p_id + ".png")


func _build_bg() -> void:
	var bg := TextureRect.new()
	bg.name = "Bg"
	var tex := _file_tex("res://assets/ui/hero_detail_bg.png")
	if tex != null:
		bg.texture = tex
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.position = Vector2.ZERO
	bg.size = _design.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(bg)
	_bg = bg

# 珍兽槽的圆环（自绘，避免加色混合把美术自带的亮底糊进背景）
class SlotRing extends Control:
	var radius: float = 50.0

	func _draw() -> void:
		var c := size * 0.5
		draw_circle(c, radius, Color(0, 0, 0, 0.42))
		draw_arc(c, radius, 0.0, TAU, 64, Color(0.86, 0.74, 0.44, 0.95), 2.0, true)
		draw_arc(c, radius - 6.0, 0.0, TAU, 64, Color(0.86, 0.74, 0.44, 0.30), 1.0, true)

## 红漆名条：图集里那支刷子自带九宫格边距比目标宽度还大，直接拉伸更准
func _brush_bar(rect: Rect2) -> TextureRect:
	var tex_rect := TextureRect.new()
	tex_rect.texture = PartsKit.texture("Basic/itemNameBg")
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.position = rect.position
	tex_rect.size = rect.size
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect

func _top_shade() -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.55))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 128
	var tex_rect := TextureRect.new()
	tex_rect.texture = gt
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	tex_rect.position = Vector2(0, 0)
	tex_rect.size = Vector2(750, 150)
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect

# ── 顶部标题栏 ──────────────────────────────────────────
func _build_top() -> void:
	# 顶栏：原件没有金色条，只有一条从上往下的暗色渐隐（让标题可读、又不遮立绘）
	_design.add_child(_top_shade())
	var back := _hit(Rect2(0, -6, 90, 78), _on_close)
	back.add_child(PartsKit.img("Basic/btnReturn", Rect2(2, 0, 68, 71)))
	_design.add_child(back)
	var title := PartsKit.label("门客培养", Rect2(53, 4, 220, 44), 30, GOLD_HI, HORIZONTAL_ALIGNMENT_LEFT)
	title.add_theme_constant_override("outline_size", 5)
	_design.add_child(title)
	# 左右换人箭头
	var prev := _hit(Rect2(-10, 447, 85, 90), _on_prev)
	prev.add_child(PartsKit.img("Basic/btnLeft", Rect2(0, 0, 85, 90)))
	_design.add_child(prev)
	var next := _hit(Rect2(675, 447, 85, 90), _on_next)
	next.add_child(PartsKit.img("Basic/btnRight", Rect2(0, 0, 85, 90)))
	_design.add_child(next)

# ── 右上身份 / 信物章 ───────────────────────────────────
func _build_badges() -> void:
	var idr := _hit(Rect2(636, 6, 92, 92), _on_identity)
	var tex := _file_tex(HERO_ART + "icon_shenfen.png")
	if tex != null:
		idr.add_child(_tex_rect(tex, Rect2(0, 0, 92, 92)))
	_design.add_child(idr)
	var tok := _hit(Rect2(636, 104, 80, 80), _on_token)
	var tpath := HERO_ART + "token_%s.png" % _hero_key().replace("_", "")
	var ttex := _file_tex(tpath)
	if ttex != null:
		tok.add_child(_tex_rect(ttex, Rect2(0, 0, 80, 80)))
	_design.add_child(tok)

# ── 名字竖牌 + 星级 ─────────────────────────────────────
var _name_plate: Control = null

func _build_name_plate() -> void:
	_name_plate = Control.new()
	_name_plate.name = "NamePlate"
	_name_plate.position = Vector2(55, 177)
	_name_plate.size = Vector2(96, 274)
	_name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(_name_plate)

# ── 赚钱 ────────────────────────────────────────────────
var _income_lbl: Label = null

func _build_income() -> void:
	_design.add_child(PartsKit.nine("Basic2/infoBg1", Rect2(233, 709, 294, 68)))
	_design.add_child(PartsKit.img("Basic2/img2", Rect2(240, 706, 75, 69)))
	_income_lbl = PartsKit.label("0", Rect2(312, 706, 215, 69), 32, GOLD_HI, HORIZONTAL_ALIGNMENT_CENTER)
	_income_lbl.add_theme_constant_override("outline_size", 5)
	_design.add_child(_income_lbl)

# ── 等级/职业/资质/交情 横条 ────────────────────────────
var _attr_vals: Array = []

func _build_attr_bar() -> void:
	_design.add_child(PartsKit.nine("Basic/imgMarquee", Rect2(0, 899, 750, 55)))
	var names: Array = ["等级:", "职业:", "资质:", "交情:"]
	var xs: Array = [26, 176, 340, 486]
	var vxs: Array = [99, 249, 413, 561]
	for i in range(4):
		_design.add_child(PartsKit.label(str(names[i]), Rect2(float(xs[i]), 899, 90, 55), 26, GOLD, HORIZONTAL_ALIGNMENT_LEFT))
		var v := PartsKit.label("", Rect2(float(vxs[i]), 899, 120, 55), 26, WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		_design.add_child(v)
		_attr_vals.append(v)

# ── 珍兽四槽 ────────────────────────────────────────────
func _build_animals() -> void:
	for i in range(4):
		var r: Rect2 = SLOT_RECTS[i]
		var slot := _hit(r, _on_slot.bind(i))
		_design.add_child(slot)
		_slot_nodes.append(slot)

# ── 左列三圆章 ──────────────────────────────────────────
func _build_side_buttons() -> void:
	var defs: Array = [
		{"rect": Rect2(32, 523, 69, 73), "icon": "icon_huanzhuang.png", "text": "换装", "cb": _on_costume},
		{"rect": Rect2(32, 608, 69, 70), "icon": "icon_tianfu.png", "text": "天赋", "cb": _on_talent},
		{"rect": Rect2(32, 693, 69, 70), "icon": "icon_yuanfen.png", "text": "缘分", "cb": _on_destiny},
	]
	for d in defs:
		var r: Rect2 = d["rect"]
		var area := _hit(Rect2(r.position.x - 12, r.position.y - 6, r.size.x + 24, r.size.y + 34), d["cb"])
		var tex := _file_tex(HERO_ART + str(d["icon"]))
		if tex != null:
			area.add_child(_tex_rect(tex, Rect2(12, 6, r.size.x, r.size.y)))
		# 原件把「换装/天赋/缘分」压在圆章底部（不是章下方，章间距只有 85 画不下两行）
		var lb := PartsKit.label(str(d["text"]), Rect2(0, r.size.y * 0.78, r.size.x + 24, 24), 18, WHITE)
		lb.add_theme_constant_override("outline_size", 4)
		area.add_child(lb)
		_design.add_child(area)

# ── 晋升 / 升级 / 突破 印章 ─────────────────────────────
var _promo_area: Control = null
var _level_area: Control = null

func _build_seals() -> void:
	_promo_area = _hit(Rect2(595, 569, 122, 130), _on_promo)
	_design.add_child(_promo_area)
	_level_area = _hit(Rect2(589, 715, 134, 126), _on_level_upgrade)
	_design.add_child(_level_area)

# ── 升级消耗行 + 连续十次 ───────────────────────────────
var _cost_row: Control = null
var _ten_row: Control = null

func _build_level_cost() -> void:
	_cost_row = Control.new()
	_cost_row.name = "CostRow"
	_cost_row.position = Vector2(556, 806)
	_cost_row.size = Vector2(176, 44)
	_cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(_cost_row)
	_ten_row = _hit(Rect2(546, 851, 193, 39), _on_toggle_batch)
	_design.add_child(_ten_row)

# ── 页签 ────────────────────────────────────────────────
func _build_tabs() -> void:
	for i in range(4):
		var r: Rect2 = TAB_RECTS[i]
		var btn := _hit(r, _on_tab.bind(i))
		_design.add_child(btn)
		_tab_nodes.append(btn)

# ── 面板 ────────────────────────────────────────────────
var _panel_body: Control = null

func _build_panel() -> void:
	_design.add_child(PartsKit.nine("Basic2/bg1", PANEL_RECT))
	_panel_body = Control.new()
	_panel_body.name = "PanelBody"
	_panel_body.position = PANEL_RECT.position
	_panel_body.size = PANEL_RECT.size
	_panel_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(_panel_body)

# ════════════════════════════════════════════════════════
# 绑数据
# ════════════════════════════════════════════════════════
func _bind() -> void:
	_bind_portrait()
	_bind_name_plate()
	_bind_income()
	_bind_attr()
	_bind_animals()
	_bind_seals()
	_bind_cost()
	_bind_tabs()
	_bind_panel()

func _bind_name_plate() -> void:
	for ch in _name_plate.get_children():
		ch.queue_free()
	var q := clampi(int(_payload.get("quality", 0)), 0, 4)
	var btex := _file_tex("res://assets/heroes/banner_q%d.png" % q)
	if btex != null:
		_name_plate.add_child(_tex_rect(btex, Rect2(0, 0, 96, 274)))
	var nm := str(_payload.get("name", ""))
	var chars: Array = []
	for i in range(nm.length()):
		chars.append(nm.substr(i, 1))
	var lbl := PartsKit.label("\n".join(chars), Rect2(21, 90, 53, 176), 26, WHITE)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl.add_theme_constant_override("outline_size", 4)
	_name_plate.add_child(lbl)
	# 精进星级：原件 starItem (145,262) 46×135，竖排五颗
	var star := clampi(int(_payload.get("star", 0)), 0, 5)
	if star > 0:
		var s := ""
		for i in range(star):
			s += "★" + ("\n" if i < star - 1 else "")
		var sl := PartsKit.label(s, Rect2(90, 85, 46, 135), 26, Color(1.0, 0.82, 0.36))
		sl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		sl.add_theme_constant_override("outline_size", 4)
		_name_plate.add_child(sl)

func _bind_income() -> void:
	var inc := int(_payload.get("income", 0))
	_income_lbl.text = _comma(inc) if _c != null and not _c.has_method("format_number") else str(_c.format_number(inc))

func _bind_attr() -> void:
	var vals: Array = [
		str(_payload.get("level", "")),
		str(_payload.get("job", "")),
		str(_payload.get("qual", "")),
		str(_payload.get("friend", "")),
	]
	for i in range(4):
		(_attr_vals[i] as Label).text = str(vals[i])

func _bind_animals() -> void:
	var has_guardian: bool = bool(_payload.get("has_guardian", true))
	for i in range(4):
		var slot: Control = _slot_nodes[i]
		for ch in slot.get_children():
			ch.queue_free()
		if i == 3 and not has_guardian:
			slot.visible = false
			continue
		slot.visible = true
		var filled := str(_payload.get(SLOT_KEYS[i], "")) != ""
		# 槽：原件是一圈细金环 + 深色圆底（图集里那颗 circle1 自带亮底，加色会糊，改成自绘）
		var ring := SlotRing.new()
		ring.position = Vector2.ZERO
		ring.size = Vector2(114, 105)
		ring.radius = 50.0
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(ring)
		if filled:
			# 已装备：槽内画分类圆底
			slot.add_child(PartsKit.img("Basic/infoBg4", Rect2(7, 2, 100, 100)))
		else:
			var plus := PartsKit.label("+", Rect2(0, 8, 114, 84), 44, Color(1, 1, 1, 0.85))
			plus.add_theme_constant_override("outline_size", 4)
			slot.add_child(plus)
		# 红漆名条（原件在槽下方）
		var bar_rect: Rect2 = SLOT_BAR_RECTS[i]
		var slot_rect: Rect2 = SLOT_RECTS[i]
		var bar_x: float = bar_rect.position.x - slot_rect.position.x
		var bar_y: float = bar_rect.position.y - slot_rect.position.y
		var bar := _brush_bar(Rect2(bar_x, bar_y, 120, 34))
		slot.add_child(bar)
		var lv := str(_payload.get(SLOT_LV_KEYS[i], ""))
		var txt := str(_payload.get(SLOT_KEYS[i], ""))
		if filled and lv != "":
			txt = lv
		elif not filled:
			txt = str(SLOT_NAMES[i])
		var tl := PartsKit.label(txt, Rect2(bar_x, bar_y + 2, 120, 30), 20, WHITE if filled else Color(0.98, 0.90, 0.78))
		tl.add_theme_constant_override("outline_size", 4)
		slot.add_child(tl)

func _bind_seals() -> void:
	for ch in _promo_area.get_children():
		ch.queue_free()
	var kind := str(_payload.get("promo_kind", ""))
	_promo_area.visible = kind != ""
	if kind != "":
		var art := ""
		var promo: Dictionary = _payload.get("promotion", {}) if _payload.get("promotion") is Dictionary else {}
		if kind == "fengkui":
			art = "btnPractice2"
		elif kind == "simple":
			art = "btnPromotion1"
		else:
			art = str(PROMO_ART.get(str(promo.get("name", "")), "btnPromotion1"))
		_paint_seal(_promo_area, "Patrons/" + art, Rect2(0, 0, 122, 130))
	for ch in _level_area.get_children():
		ch.queue_free()
	var is_max: bool = bool(_payload.get("is_max_level", false))
	var need_break: bool = bool(_payload.get("need_break", false))
	if is_max:
		_level_area.add_child(PartsKit.img("Basic/imgLevelMax2", Rect2(0, 41, 134, 126)))
	else:
		var art2 := "Patrons/btnBreak" if need_break else "Patrons/btnUpgrade"
		_paint_seal(_level_area, art2, Rect2(6, 0, 122, 123))

func _bind_cost() -> void:
	for ch in _cost_row.get_children():
		ch.queue_free()
	_ten_row.visible = false
	for ch in _ten_row.get_children():
		ch.queue_free()
	var is_max: bool = bool(_payload.get("is_max_level", false))
	var need_break: bool = bool(_payload.get("need_break", false))
	if is_max or need_break:
		return
	# 消耗：拥有/需求
	_cost_row.add_child(PartsKit.nine("Basic/infoBg2", Rect2(13, 11, 150, 26)))
	_cost_row.add_child(PartsKit.img("Basic2/img2", Rect2(0, 0, 0, 0)))
	var ic := _file_tex(EXPERIENCE_ICON)
	if ic != null:
		_cost_row.add_child(_tex_rect(ic, Rect2(16, 10, 26, 26)))
	var have := int(_payload.get("exp", 0))
	var need := int(_payload.get("cost", 0))
	var num := str(_c.format_number(have)) + "/" + str(_c.format_number(need))
	var col := Color(0.16, 0.55, 0.22) if have >= need else Color(0.72, 0.18, 0.12)
	var lb := PartsKit.label(num, Rect2(46, 11, 112, 26), 20, col, HORIZONTAL_ALIGNMENT_LEFT)
	lb.add_theme_constant_override("outline_size", 4)
	_cost_row.add_child(lb)
	# 连续十次
	_ten_row.visible = true
	_ten_row.add_child(PartsKit.nine("Basic/infoBg2", Rect2(29, 3, 158, 31)))
	var batch_on := bool(_payload.get("batch", false))
	var box := PartsKit.img("Basic/btnToggleIcon", Rect2(20, 3, 39, 31))
	_ten_row.add_child(box)
	if batch_on:
		var ctex := _file_tex(CHECK_ON_ICON)
		if ctex != null:
			_ten_row.add_child(_tex_rect(ctex, Rect2(22, 6, 26, 26)))
	var tl := PartsKit.label("连续十次", Rect2(58, 5, 101, 31), 20, WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	tl.add_theme_constant_override("outline_size", 4)
	_ten_row.add_child(tl)

func _bind_tabs() -> void:
	for i in range(4):
		var btn: Control = _tab_nodes[i]
		for ch in btn.get_children():
			ch.queue_free()
		var part := "Basic/btnBgSelected4" if i == _tab else "Basic/btnBgUnselect4"
		btn.add_child(PartsKit.nine(part, Rect2(0, 0, 154, 50)))
		var tl := PartsKit.label(str(TAB_TITLES[i]), Rect2(12, 5, 130, 41), 26, WHITE if i == _tab else Color(0.86, 0.80, 0.70))
		tl.add_theme_constant_override("outline_size", 4)
		btn.add_child(tl)

func _bind_panel() -> void:
	for ch in _panel_body.get_children():
		ch.queue_free()
	var hp = _c.get("hero_page")
	if hp == null or _hero_id == "":
		return
	_items = hp.collect_tab_items(_hero_id, TAB_IDS[_tab])
	# 技能条目行（最多 5 个，间距 132）
	var n := mini(_items.size(), 5)
	for i in range(n):
		var it: Dictionary = _items[i]
		var card := _hit(Rect2(28.0 + i * 132.0, 21, 132, 135), _on_pick_skill.bind(i))
		_panel_body.add_child(card)
		var icon_path := str(it.get("icon", ""))
		var icon_tex: Texture2D = null
		if icon_path != "" and ResourceLoader.exists(icon_path):
			icon_tex = load(icon_path)
		if icon_tex == null:
			var nm2 := str(it.get("name", ""))
			if nm2.ends_with("资质"):
				icon_tex = _file_tex(SKILL_ICON_DIR + "非凡资质.png")
		if icon_tex != null:
			card.add_child(_tex_rect(icon_tex, Rect2(10, 8, 118, 118)))
		else:
			var d := Panel.new()
			d.position = Vector2(10, 8)
			d.size = Vector2(118, 118)
			d.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("#d8c9a8")
			sb.border_color = Color("#7a6134")
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(59)
			d.add_theme_stylebox_override("panel", sb)
			card.add_child(d)
		var stars := int(it.get("stars", 0))
		for k in range(5):
			var st := PartsKit.img("Basic/star1_4", Rect2(14.0 + k * 22.0, 100, 20, 20))
			st.modulate = Color(1, 0.92, 0.65) if k < stars else Color(0.22, 0.20, 0.16, 0.75)
			card.add_child(st)
		if i == int(_sel.get(TAB_IDS[_tab], 0)):
			card.add_child(PartsKit.img("Basic/imgSelected", Rect2(-6, -6, 144, 144)))
	# 详情区
	if _items.is_empty():
		_panel_body.add_child(PartsKit.label("暂无可升级技能", Rect2(35, 191, 400, 42), 24, Color(0.55, 0.45, 0.32), HORIZONTAL_ALIGNMENT_LEFT))
		return
	var sel: int = clampi(int(_sel.get(TAB_IDS[_tab], 0)), 0, _items.size() - 1)
	_sel[TAB_IDS[_tab]] = sel
	var item: Dictionary = _items[sel]
	var nm := str(item.get("name", ""))
	var info := str(item.get("info", ""))
	var lines: Array = info.split("\n")
	var head := str(lines[0]) if lines.size() > 0 else ""
	var body := str(lines[1]) if lines.size() > 1 else ""
	_panel_body.add_child(PartsKit.label(nm, Rect2(35, 191, 300, 42), 24, Color(0.45, 0.25, 0.08), HORIZONTAL_ALIGNMENT_LEFT))
	_panel_body.add_child(PartsKit.label(head.replace("【%s】" % nm, "").strip_edges(), Rect2(35, 230, 229, 39), 22, Color(0.42, 0.26, 0.10), HORIZONTAL_ALIGNMENT_LEFT))
	_panel_body.add_child(PartsKit.label(body, Rect2(250, 230, 162, 39), 20, Color(0.16, 0.48, 0.22), HORIZONTAL_ALIGNMENT_LEFT))
	var is_max := bool(item.get("is_max", false))
	var no_action := bool(item.get("no_action", false))
	if is_max:
		_panel_body.add_child(PartsKit.img("Basic/imgLevelMax1", Rect2(544, 185, 103, 88)))
		return
	if no_action:
		return
	# 消耗行（资质丹 / 百业经验 两行，或单货币一行）
	var rows := _cost_rows(item)
	for i in range(mini(rows.size(), 2)):
		var row: Dictionary = rows[i]
		var ry := 158.0 + i * 40.0
		var row_area := _hit(Rect2(467, ry, 168, 40), _on_cost_toggle.bind(bool(row.get("baiye", false))))
		_panel_body.add_child(row_area)
		if bool(row.get("check", false)):
			var chk := CHECK_ON_ICON if bool(row.get("on", false)) else CHECK_OFF_ICON
			var ct := _file_tex(chk)
			if ct != null:
				row_area.add_child(_tex_rect(ct, Rect2(20, 4, 32, 32)))
		var ric := _file_tex(str(row.get("icon", "")))
		if ric != null:
			row_area.add_child(_tex_rect(ric, Rect2(63, 0, 40, 40)))
		var stock := int(row.get("stock", 0))
		var need2 := int(row.get("need", 0))
		var suffix := str(row.get("suffix", ""))
		var txt := ("%s %d/%d" % [suffix, stock, need2]) if suffix != "" else ("%d/%d" % [stock, need2])
		var rcol := Color(0.16, 0.55, 0.22) if stock >= need2 else Color(0.72, 0.18, 0.12)
		row_area.add_child(PartsKit.label(txt, Rect2(100, 4, 74, 34), 19, rcol, HORIZONTAL_ALIGNMENT_LEFT))
	# 升级 / 十连
	var single: Callable = item.get("on_single", Callable())
	var bulk: Callable = item.get("on_bulk", Callable())
	if bulk.is_valid():
		var ten := _hit(Rect2(420, 240, 86, 48), _on_bulk)
		ten.add_child(PartsKit.nine("Basic/btnBgMiddle1", Rect2(0, 0, 86, 48)))
		ten.add_child(PartsKit.label("十连", Rect2(0, 0, 86, 48), 22, WHITE))
		_panel_body.add_child(ten)
	var up := _hit(Rect2(511, 238, 168, 52), _on_single)
	up.add_child(PartsKit.nine("Basic/btnBgMiddle1", Rect2(0, 0, 168, 52)))
	up.add_child(PartsKit.label("升级", Rect2(0, 0, 168, 52), 26, WHITE))
	_panel_body.add_child(up)
	_cur_single = single
	_cur_bulk = bulk

var _cur_single: Callable = Callable()
var _cur_bulk: Callable = Callable()

# ── 消耗行数据（与 FGUI 版同口径）────────────────────────
func _cost_rows(p_item: Dictionary) -> Array:
	var pill := int(p_item.get("pill", 0))
	if pill > 0:
		var per := maxi(1, int(_payload.get("baiye_per_pill", 300)))
		var use_baiye := bool(_payload.get("use_baiye", false))
		return [
			{"icon": APTITUDE_PILL_ICON, "stock": int(_payload.get("pills", 0)), "need": pill,
				"check": true, "on": not use_baiye, "baiye": false, "suffix": ""},
			{"icon": BAIYE_ICON, "stock": int(_payload.get("baiye", 0)), "need": pill * per,
				"check": true, "on": use_baiye, "baiye": true, "suffix": ""},
		]
	if p_item.has("own"):
		var own: Array = p_item["own"]
		if own.size() >= 2:
			return [{"icon": _icon_for_name(str(p_item.get("own_name", ""))), "stock": int(own[1]),
				"need": int(own[0]), "check": false, "on": true, "baiye": false,
				"suffix": str(p_item.get("own_name", ""))}]
	return []

var _name_icon_cache: Dictionary = {}

func _icon_for_name(p_name: String) -> String:
	if p_name == "" or _c == null:
		return ""
	if _name_icon_cache.has(p_name):
		return str(_name_icon_cache[p_name])
	var data = _c.get("data")
	var found := ""
	if data != null:
		for k in data.ITEM_CONFIG.keys():
			var cfg = data.ITEM_CONFIG[k]
			if not (cfg is Dictionary):
				continue
			if str(cfg.get("name", "")) != p_name:
				continue
			var icon_id := str(cfg.get("icon", ""))
			if icon_id != "":
				var ip := ITEM_ICON_DIR + icon_id + ".png"
				if ResourceLoader.exists(ip):
					found = ip
			break
	_name_icon_cache[p_name] = found
	return found

# ════════════════════════════════════════════════════════
# 绘制辅助
# ════════════════════════════════════════════════════════
# 印章：零件是「黑底 + 加色」美术（无 alpha）。原生节点可以直接挂 shader：
# 亮度当 alpha + 45° 菱形遮罩，黑底与方角光弧全切掉，只剩米色印面。
const SEAL_SHADER := """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float lum = max(c.r, max(c.g, c.b));
	vec2 p = (UV - vec2(0.5)) * vec2(1.0, 1.008);
	vec2 rp = vec2(p.x - p.y, p.x + p.y) * 0.70710678;
	float d = max(abs(rp.x), abs(rp.y));
	float mask = 1.0 - smoothstep(0.33, 0.37, d);
	COLOR = vec4(c.rgb, c.a * smoothstep(0.30, 0.68, lum) * mask);
}
"""

func _paint_seal(p_parent: Control, p_part: String, p_rect: Rect2) -> void:
	var tex := PartsKit.texture(p_part)
	if tex == null:
		return
	if _seal_shader == null:
		_seal_shader = Shader.new()
		_seal_shader.code = SEAL_SHADER
	var tex_rect := TextureRect.new()
	tex_rect.name = "Seal"
	tex_rect.texture = tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.position = p_rect.position
	tex_rect.size = p_rect.size
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = _seal_shader
	tex_rect.material = mat
	p_parent.add_child(tex_rect)

func _tex_rect(p_tex: Texture2D, p_rect: Rect2) -> TextureRect:
	var tex_rect := TextureRect.new()
	tex_rect.texture = p_tex
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.position = p_rect.position
	tex_rect.size = p_rect.size
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tex_rect

func _hit(p_rect: Rect2, p_cb: Callable) -> Control:
	var area := Control.new()
	area.position = p_rect.position
	area.size = p_rect.size
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and int(ev.button_index) == MOUSE_BUTTON_LEFT:
			p_cb.call()
	)
	return area

func _file_tex(p_path: String) -> Texture2D:
	if p_path == "":
		return null
	if ResourceLoader.exists(p_path):
		var res := load(p_path)
		if res is Texture2D:
			return res as Texture2D
	if not FileAccess.file_exists(p_path):
		return null
	return _tex_from_image(Image.load_from_file(ProjectSettings.globalize_path(p_path)))

func _tex_from_image(img: Image) -> Texture2D:
	if img == null:
		return null
	return ImageTexture.create_from_image(img)

func _hero_key() -> String:
	var p := str(_payload.get("portrait", ""))
	if p != "":
		return p
	return _hero_id.replace("_", "")

func _comma(p_v: int) -> String:
	var s := str(absi(p_v))
	var parts: Array = []
	while s.length() > 3:
		parts.insert(0, s.right(3))
		s = s.left(s.length() - 3)
	parts.insert(0, s)
	return ("-" if p_v < 0 else "") + ",".join(parts)

# ════════════════════════════════════════════════════════
# 交互
# ════════════════════════════════════════════════════════
# hero_page 是 RefCounted 不是 Node：这里不能标 -> Node，否则每次取用都抛
# SCRIPT ERROR（Trying to return a value of type "RefCounted (HeroPage)"...），
# 表现为「印章/槽位点了没反应」，而切页签正常（那条路径不经过本函数）。
func _hp():
	return _c.get("hero_page") if _c != null else null

func _on_close() -> void:
	var cb: Callable = _payload.get("on_close", Callable())
	if cb.is_valid():
		cb.call()
		return
	if _host != null:
		_host.visible = true
	queue_free()

func _on_prev() -> void:
	var hp = _hp()
	if hp != null:
		hp.fgui_detail_nav(-1)

func _on_next() -> void:
	var hp = _hp()
	if hp != null:
		hp.fgui_detail_nav(1)

func _on_identity() -> void:
	var hp = _hp()
	if hp != null and hp.has_method("_show_attr_breakdown"):
		hp.call("_show_attr_breakdown")

func _on_token() -> void:
	var hp = _hp()
	if hp != null:
		hp._open_fgui_token(_hero_id)

func _on_costume() -> void:
	if _c != null and _c.get("costume_view") != null:
		_c.costume_view.show_hero_costume_popup(_hero_id)

func _on_talent() -> void:
	var hp = _hp()
	if hp != null:
		hp._on_talent_btn_clicked()

func _on_destiny() -> void:
	var hp = _hp()
	if hp != null:
		hp._on_fate_btn_clicked(_hero_id)

func _on_slot(p_idx: int) -> void:
	var hp = _hp()
	if hp == null:
		return
	match p_idx:
		0: hp._show_beast_selector_for_hero()
		1: hp._show_fish_selector_for_hero()
		2: hp._show_cuzhi_selector()
		3: hp._show_guardian_panel()

func _on_promo() -> void:
	var hp = _hp()
	if hp == null:
		return
	var kind := str(_payload.get("promo_kind", ""))
	if kind == "fengkui":
		hp.promo._on_fengkui_btn_clicked()
	elif kind == "simple":
		hp.promo._on_simple_promote_clicked()
	else:
		hp.promo._on_promo_btn_clicked()

func _on_level_upgrade() -> void:
	var hp = _hp()
	if hp == null:
		return
	if bool(_payload.get("need_break", false)):
		hp.on_hero_breakthrough()
	else:
		hp.on_hero_level_upgrade()

func _on_toggle_batch() -> void:
	var hp = _hp()
	if hp != null:
		hp.fgui_toggle_batch()

func _on_tab(p_idx: int) -> void:
	if p_idx == _tab:
		return
	_tab = p_idx
	_bind_tabs()
	_bind_panel()

func _on_pick_skill(p_idx: int) -> void:
	_sel[TAB_IDS[_tab]] = p_idx
	_bind_panel()

func _on_cost_toggle(p_baiye: bool) -> void:
	var hp = _hp()
	if hp != null:
		hp.fgui_set_use_baiye(p_baiye)
	if _payload is Dictionary:
		_payload["use_baiye"] = p_baiye
	_bind_panel.call_deferred()

func _on_single() -> void:
	if _cur_single.is_valid():
		_cur_single.call()

func _on_bulk() -> void:
	if _cur_bulk.is_valid():
		_cur_bulk.call()
