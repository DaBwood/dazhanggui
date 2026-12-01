extends Control
# 挚友仪容技能页（零件库原生版，2026-12-01）
# 对应原件 BeautyLooks/Main：整屏压暗 + 大木框 + 顶部「仪容」+ 615×303 插画
#   + 两条技能行（花颜月貌 / 绝世佳人）+ 左右换人箭头 + 灯笼关闭
# 数据：data/friends.json 的 caiyi_skills（chaoqun=花颜月貌/资质，duocai=绝世佳人/赚钱），
#       消耗酒肆才艺经验池（data.tavern_system.get_caiyi）
# 与旧 friend_looks_fgui_view.gd 接口一致：ensure_built / set_friend / show_page / hide_page / on_back

const DESIGN := Vector2(750, 1334)
const FRAME_BG := "Basic3/windowFrameBg"
const TITLE_BG := "Basic2/bgTitle1"
const ILLUSTRATION := "BeautyLooks/backImage"
const SKILL_RING := "Basic2/bgSkill"
const BTN_GREEN := "Basic/btnBgMiddle1"
const BTN_CLOSE := "Basic2/btnCloseRedLight"
const ARROW_L := "Basic/btnLeft"
const ARROW_R := "Basic/btnRight"
const SKILL_ICON_DIR := "res://assets/skills_beauty/"
# 原件行内是米色木牌底 + 深色字，不是深底浅字
const INK_RED := Color("#8a4a26")
const INK_GREEN := Color("#2f6b3d")
const INK_RED_WARN := Color("#b03a2a")
const INK_COST := Color("#8a4a26")
const BEIGE := Color("#f6e8c8")

# key 必须与 friend_system.CAIYI_SKILLS 一致；顺序即原件两行的顺序
const ROWS_DEF := [
	{"key": "chaoqun", "label": "花颜月貌", "kind": "aptitude", "icon": "170000", "y": 663.0},
	{"key": "duocai", "label": "绝世佳人", "kind": "income", "icon": "171000", "y": 835.0},
]

var _c: Node = null
var _design: Control = null
var _rows: Array = []
var _friend: Dictionary = {}
var on_back: Callable = Callable()

func _init(p_c: Node) -> void:
	_c = p_c
	name = "FriendLooksKit"
	mouse_filter = Control.MOUSE_FILTER_PASS
	visible = false

# ---------- 构建 ----------

func ensure_built(p_parent: Node) -> bool:
	if _design != null:
		return true
	if p_parent == null:
		return false
	p_parent.add_child(self)
	_design = Control.new()
	_design.name = "Design"
	_design.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.size = DESIGN
	add_child(_design)
	_build_backdrop()
	_build_frame()
	_build_illustration()
	_build_close()
	_build_arrows()
	_build_rows()
	_fit()
	resized.connect(_fit)
	return true

func _build_backdrop() -> void:
	var bd := ColorRect.new()
	bd.name = "Backdrop"
	bd.color = Color(0, 0, 0, 0.55)
	bd.position = Vector2.ZERO
	bd.size = DESIGN
	bd.mouse_filter = Control.MOUSE_FILTER_STOP
	_design.add_child(bd)

func _build_frame() -> void:
	_design.add_child(PartsKit.nine(FRAME_BG, Rect2(0, 276, 750, 781)))
	_design.add_child(PartsKit.img(TITLE_BG, Rect2(251, 287, 248, 32)))
	_design.add_child(PartsKit.label("仪容", Rect2(251, 287, 248, 32), 26, BEIGE))

func _build_illustration() -> void:
	_design.add_child(PartsKit.img(ILLUSTRATION, Rect2(67, 353, 615, 303)))

func _make_hit(rect: Rect2, cb: Callable) -> Button:
	var btn := Button.new()
	btn.flat = true
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn.position = rect.position
	btn.size = rect.size
	btn.pressed.connect(cb)
	return btn

func _build_close() -> void:
	_design.add_child(PartsKit.img(BTN_CLOSE, Rect2(639, 311, 90, 94)))
	_design.add_child(_make_hit(Rect2(639, 311, 90, 94), _on_close))

func _build_arrows() -> void:
	_design.add_child(PartsKit.img(ARROW_L, Rect2(17, 544, 85, 90)))
	_design.add_child(_make_hit(Rect2(17, 544, 85, 90), _on_nav.bind(-1)))
	_design.add_child(PartsKit.img(ARROW_R, Rect2(644, 544, 85, 90)))
	_design.add_child(_make_hit(Rect2(644, 544, 85, 90), _on_nav.bind(1)))

func _build_rows() -> void:
	for i in range(ROWS_DEF.size()):
		var def: Dictionary = ROWS_DEF[i]
		var row := Control.new()
		row.name = "Row%d" % (i + 1)
		row.position = Vector2(62, float(def["y"]))
		row.size = Vector2(625, 160)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_design.add_child(row)
		var row_bg := Panel.new()
		row_bg.name = "RowBg"
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.16, 0.10, 0.06, 0.10)
		sb.border_width_left = 2
		sb.border_width_right = 2
		sb.border_width_top = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(0.50, 0.39, 0.25, 0.55)
		sb.set_corner_radius_all(6)
		row_bg.add_theme_stylebox_override("panel", sb)
		row_bg.position = Vector2.ZERO
		row_bg.size = Vector2(625, 160)
		row_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(row_bg)
		row.add_child(PartsKit.img(SKILL_RING, Rect2(16, 15, 131, 132)))
		row.add_child(PartsKit.img("Basic2/btnInfoDark", Rect2(430, 12, 30, 27)))
		row.add_child(_make_hit(Rect2(430, 12, 30, 27), _on_info.bind(str(def["key"]))))
		var icon_rect := TextureRect.new()
		icon_rect.name = "Icon"
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.position = Vector2(23, 22)
		icon_rect.size = Vector2(114, 115)
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon_rect)
		var name_lbl := PartsKit.label("", Rect2(157, 14, 330, 40), 28, INK_RED, HORIZONTAL_ALIGNMENT_LEFT)
		var attr_lbl := PartsKit.label("", Rect2(157, 56, 300, 36), 24, INK_GREEN, HORIZONTAL_ALIGNMENT_LEFT)
		var next_lbl := PartsKit.label("", Rect2(157, 98, 270, 34), 24, INK_GREEN, HORIZONTAL_ALIGNMENT_LEFT)
		var cost_lbl := PartsKit.label("", Rect2(430, 52, 190, 34), 22, INK_COST, HORIZONTAL_ALIGNMENT_LEFT)
		row.add_child(name_lbl)
		row.add_child(attr_lbl)
		row.add_child(next_lbl)
		row.add_child(cost_lbl)
		row.add_child(PartsKit.nine(BTN_GREEN, Rect2(435, 97, 168, 52)))
		row.add_child(PartsKit.label("升级", Rect2(435, 97, 168, 52), 26, BEIGE))
		row.add_child(_make_hit(Rect2(435, 97, 168, 52), _on_upgrade.bind(str(def["key"]))))
		_rows.append({
			"key": str(def["key"]),
			"title": str(def["label"]),
			"kind": str(def["kind"]),
			"icon": str(def["icon"]),
			"icon_rect": icon_rect,
			"name_lbl": name_lbl,
			"attr_lbl": attr_lbl,
			"next_lbl": next_lbl,
			"cost_lbl": cost_lbl,
		})

func _fit() -> void:
	if _design == null:
		return
	if size.x <= 0.0:
		return
	var s := size.x / DESIGN.x
	_design.scale = Vector2(s, s)
	_design.position = Vector2.ZERO
	_design.size = DESIGN

# ---------- 数据 ----------

func set_friend(info: Dictionary) -> void:
	_friend = info
	if _design == null:
		return
	var fid := str(info.get("id", ""))
	if fid == "" or _c == null or _c.data == null:
		return
	var fs = _c.data.friend_system
	var cfg: Dictionary = _c.data.get_friend_config(fid)
	var cat := str(cfg.get("category", ""))
	var pool := int(_c.data.tavern_system.get_caiyi(fid))
	for i in range(_rows.size()):
		var row: Dictionary = _rows[i]
		var key := str(row["key"])
		var lv: int = fs.get_caiyi_skill_level(fid, key)
		var gain := int(fs.CAIYI_SKILLS[key]["value_per_level"])
		var cost: int = fs.get_caiyi_skill_cost(fid, key)
		(row["name_lbl"] as Label).text = "%s·%s%d级" % [str(row["title"]), cat, lv]
		if str(row["kind"]) == "aptitude":
			(row["attr_lbl"] as Label).text = "所有%s人门客资质+%d" % [cat, lv * gain]
			(row["next_lbl"] as Label).text = "（下级+%d）" % ((lv + 1) * gain)
		else:
			(row["attr_lbl"] as Label).text = "所有%s人门客赚钱+%s" % [cat, _fmt(lv * gain)]
			(row["next_lbl"] as Label).text = "（下级+%s）" % _fmt((lv + 1) * gain)
		var cost_lbl: Label = row["cost_lbl"]
		cost_lbl.text = "才艺 %s/%s" % [_fmt(pool), _fmt(cost)]
		cost_lbl.add_theme_color_override("font_color", INK_COST if pool >= cost else INK_RED_WARN)
		var tex: Texture2D = PartsKit.file_texture(SKILL_ICON_DIR + str(row["icon"]) + ".png")
		if tex != null:
			(row["icon_rect"] as TextureRect).texture = tex

func _on_upgrade(key: String) -> void:
	var fid := str(_friend.get("id", ""))
	if fid == "":
		return
	var upgraded: int = _c.data.friend_system.upgrade_caiyi_skill(fid, key, false)
	if upgraded > 0:
		set_friend(_friend)
		if _c.friend_page != null:
			_c.friend_page.update_friend_page()
		_c.update_all_ui()
	else:
		_c._show_success_popup("才艺经验不足！", 0.0, "warn")

func _on_nav(dir: int) -> void:
	if _c == null or _c.data == null or _c.friend_page == null:
		return
	var keys: Array = _c.data.friends.keys()
	if keys.is_empty():
		return
	var cur := str(_friend.get("id", ""))
	var idx: int = keys.find(cur)
	if idx < 0:
		idx = 0
	var nxt := str(keys[wrapi(idx + dir, 0, keys.size())])
	if nxt == cur:
		return
	_c.friend_page.show_friend_detail(nxt)
	var cfg: Dictionary = _c.data.get_friend_config(nxt)
	set_friend({
		"id": nxt,
		"name": str(cfg.get("name", "")),
		"quality": _c.friend_page._friend_quality(nxt),
	})

func _on_info(key: String) -> void:
	var fid := str(_friend.get("id", ""))
	var cfg: Dictionary = _c.data.get_friend_config(fid)
	var cat := str(cfg.get("category", ""))
	if key == "chaoqun":
		_c._show_success_popup("花颜月貌：每级令所有%s人门客资质+1，消耗酒肆才艺经验" % cat, 0.0, "info")
	else:
		_c._show_success_popup("绝世佳人：每级令所有%s人门客赚钱+5000，消耗酒肆才艺经验" % cat, 0.0, "info")

func _on_close() -> void:
	if on_back.is_valid():
		on_back.call()

func _fmt(v: int) -> String:
	if v >= 100000000:
		return "%.1f亿" % (float(v) / 100000000.0)
	if v >= 100000:
		return "%.1f万" % (float(v) / 10000.0)
	return str(v)

# ---------- 显隐 ----------

func show_page() -> void:
	visible = true
	call_deferred("_fit")

func hide_page() -> void:
	visible = false
