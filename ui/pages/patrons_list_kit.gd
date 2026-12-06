extends Control

## 门客列表 · 零件库原生版（2026-12-01 起）
## 不走 FairyGUI 运行时：背景/边框/卡片/印章全部是 assets/parts 下的普通 PNG，
## 布局坐标照抄原件 Patrons/Main 与卡片组件（见 dzg-dev/parts/layouts）。
## 数据与交互沿用 hero_page 的既有逻辑（payload 与 FGUI 版同构）。

const DESIGN := Vector2(750, 1334)
const COL_GAP := 47
const ROW_GAP := 16
const CARD_SIZE := Vector2(194, 324)
const CLIP_RECT := Rect2(46, 155, 676, 945)

const GOLD := Color(0.96, 0.88, 0.70)
const GOLD_DIM := Color(0.80, 0.70, 0.52)
const RED := Color(0.85, 0.18, 0.15)

const JOBS := ["全", "士", "农", "工", "商", "侠"]
const CHUNK_FIRST := 12   # 首屏同步创建的卡片数（3 列 × 4 行）
const CHUNK_STEP := 24    # 分帧补齐时每帧创建的卡片数

var _c: Node = null
var _payload: Dictionary = {}
var _job: int = 0
var _design: Control = null
var _bg: TextureRect = null
var _clip: Control = null
var _grid: Control = null
var _scroll_y: float = 0.0
var _tab_btns: Array = []
var _txt_count: Label = null
var _txt_total: Label = null
var _cards: Array = []
var _build_token: int = 0
var _pressing: bool = false
var _dragging: bool = false
var _drag_start := Vector2.ZERO
var _drag_base: float = 0.0

func setup(p_c: Node) -> void:
	_c = p_c
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "PatronsListKit"

## 打开/刷新：host 为空时按视口铺满
func open(host: Control, payload: Dictionary) -> void:
	_payload = payload
	if _design == null:
		_build(host)
	refresh(payload)

func _build(host: Control) -> void:
	if get_parent() == null:
		host.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	_build_count_bar()
	_build_list_area()
	_build_bottom_bar()

func _fit() -> void:
	if _design == null:
		return
	# 竖屏必须按宽度撑满：之前用 contain 等比居中，容器只有 971 高时缩到 0.728，两侧各露 27px 黑边。
	var s := size.x / DESIGN.x
	if s <= 0.0:
		s = 1.0
	_design.scale = Vector2(s, s)
	_design.position = Vector2.ZERO
	# 设计稿比容器高时，多出来的部分画在容器外（被底栏/裁剪区吃掉），顶部永远对齐。
	_design.size = Vector2(DESIGN.x, maxf(DESIGN.y, ceilf(size.y / s)))
	if _bg != null:
		_bg.size = _design.size

# ---------------- 背景 ----------------

func _build_bg() -> void:
	var bg := TextureRect.new()
	bg.name = "Bg"
	var tex := _hero_bg_texture()
	if tex != null:
		bg.texture = tex
	else:
		bg.texture = PartsKit.texture("Basic3/infoBgBottom")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.position = Vector2.ZERO
	bg.size = _design.size
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(bg)
	_bg = bg
	# 原件 n16 的两条竖金线（左右各 2px）；中间的浅米色底板原件其实不显，直接不画
	var line_l := PartsKit.img("Basic3/imgLineL", Rect2(14, 136, 2, 1071))
	var line_r := PartsKit.img("Basic3/imgLineR", Rect2(734, 136, 2, 1071))
	_design.add_child(line_l)
	_design.add_child(line_r)

func _hero_bg_texture() -> Texture2D:
	return PartsKit.file_texture("res://assets/ui/hero_detail_bg.png")

# ---------------- 顶部标题栏 ----------------

func _build_header() -> void:
	var banner := PartsKit.nine("Basic2/bgReturnPart", Rect2(0, 0, 343, 57))
	_design.add_child(banner)
	var back := _click_area(Rect2(0, 0, 86, 64), _on_back)
	back.add_child(PartsKit.img("Basic/btnReturn", Rect2(6, -6, 68, 71)))
	_design.add_child(back)
	var help := _click_area(Rect2(214, 0, 74, 64), _on_help)
	help.add_child(PartsKit.img("Basic2/btnHelp", Rect2(222, 12, 38, 34)))
	_design.add_child(help)
	var title := PartsKit.label("门客", Rect2(53, 10, 177, 40), 30, GOLD)
	_design.add_child(title)

	# 右上筛选（原件 comboBoxBtnBg + 文案，下拉暂不展开）
	var filter := _click_area(Rect2(563, 28, 125, 38), _on_filter)
	filter.add_child(PartsKit.nine("Basic/comboBoxBtnBg", Rect2(0, 0, 125, 38)))
	filter.add_child(PartsKit.label("资质排序", Rect2(8, 0, 90, 38), 20, GOLD_DIM))
	filter.add_child(PartsKit.label("▾", Rect2(96, -2, 26, 38), 20, GOLD_DIM))
	_design.add_child(filter)

# ---------------- 数量/总赚钱条 ----------------

func _build_count_bar() -> void:
	_design.add_child(PartsKit.nine("Basic2/memberInfoBg", Rect2(15, 90, 721, 42)))
	_txt_count = PartsKit.label("", Rect2(56, 90, 240, 42), 24, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_design.add_child(_txt_count)
	_design.add_child(PartsKit.label("门客总赚钱：", Rect2(304, 90, 150, 42), 24, GOLD, HORIZONTAL_ALIGNMENT_LEFT))
	_txt_total = PartsKit.label("", Rect2(452, 90, 130, 42), 24, GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	_design.add_child(_txt_total)
	var info := _click_area(Rect2(542, 92, 45, 40), _on_attr_info)
	info.add_child(PartsKit.img("Basic2/btnInfo", Rect2(0, 0, 45, 40)))
	_design.add_child(info)

# ---------------- 列表 ----------------

func _build_list_area() -> void:
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.position = CLIP_RECT.position
	_clip.size = CLIP_RECT.size
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	_design.add_child(_clip)
	_grid = Control.new()
	_grid.name = "Grid"
	_grid.size = Vector2(CLIP_RECT.size.x, 0)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_grid)

func refresh(payload: Dictionary) -> void:
	_payload = payload
	if _grid == null:
		return
	var heroes: Array = payload.get("heroes", [])
	var shown: Array = []
	for h in heroes:
		var cat := str((h as Dictionary).get("category", ""))
		if _job > 0 and cat != JOBS[_job]:
			continue
		shown.append(h)
	_txt_count.text = "门客数量：%d" % heroes.size()
	_txt_total.text = str(_c.format_number(int(payload.get("total_income", 0)))) if _c != null else str(payload.get("total_income", 0))
	# 卡片节点池：建过一次就不再销毁重建（原来每绑一次要造 ~1400 个节点，实测 2541ms）
	# 首屏只同步建 12 张（3 列 × 4 行，够铺满可视区），其余分帧补齐，避免切页那一帧卡 50ms。
	_build_token += 1
	var token := _build_token
	var first := mini(shown.size(), CHUNK_FIRST)
	_bind_range(shown, 0, first)
	for i in range(shown.size(), _cards.size()):
		(_cards[i] as Control).visible = false
	for i in range(first, shown.size()):
		if i < _cards.size():
			(_cards[i] as Control).visible = false
	var rows := int(ceil(float(shown.size()) / 3.0))
	_grid.size = Vector2(CLIP_RECT.size.x, maxf(CLIP_RECT.size.y, rows * (CARD_SIZE.y + ROW_GAP)))
	_scroll_y = 0.0
	_grid.position = Vector2.ZERO
	_update_tab_style()
	if shown.size() > first:
		_fill_rest(shown, first, token)

## 分帧补齐剩余卡片（每帧 CHUNK_STEP 张）
func _fill_rest(shown: Array, from: int, token: int) -> void:
	var i := from
	while i < shown.size():
		if token != _build_token or _grid == null or not is_instance_valid(self):
			return
		var stop := mini(i + CHUNK_STEP, shown.size())
		_bind_range(shown, i, stop)
		i = stop
		await get_tree().process_frame

func _ensure_card(idx: int) -> Control:
	while _cards.size() <= idx:
		var card := _create_card()
		_grid.add_child(card)
		_cards.append(card)
	return _cards[idx] as Control

func _bind_range(shown: Array, from: int, to: int) -> void:
	for i in range(from, to):
		var card := _ensure_card(i)
		card.visible = true
		card.position = Vector2(int(i % 3) * (CARD_SIZE.x + COL_GAP), int(i / 3.0) * (CARD_SIZE.y + ROW_GAP))
		_bind_card(card, shown[i])



func _create_card() -> Control:
	var card := Control.new()
	card.name = "Card"
	card.size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	# 品质底
	var bg := PartsKit.nine("Basic3/patronsItemBg5", Rect2(0, 8, 194, 316))
	bg.name = "Bg"
	card.add_child(bg)
	# 立绘（未解锁也画，原件是灰蒙层压住）。
	# 必须套一层 clip_contents：立绘是 aspect-fit，长图会溢出卡片，原件是靠卡框裁掉的。
	var art_box := Control.new()
	art_box.name = "ArtBox"
	art_box.position = Vector2(3, 11)
	art_box.size = Vector2(188, 310)
	art_box.clip_contents = true
	art_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(art_box)
	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.position = Vector2.ZERO
	portrait.size = art_box.size
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_box.add_child(portrait)
	# 品质幡（缺图时退回落到底色块）
	var banner := PartsKit.img("Basic/btnBgMiddle1", Rect2(143, 12, 45, 153))
	banner.name = "Banner"
	card.add_child(banner)
	# 竖排名字
	var v_name := PartsKit.label("", Rect2(143, 58, 45, 100), 18, Color(1, 0.97, 0.90))
	v_name.name = "VName"
	v_name.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	card.add_child(v_name)
	# 等级菱形章 + 数字
	var lv_bg := PartsKit.img("Basic/levelBg3", Rect2(6, 14, 52, 52))
	lv_bg.name = "LevelBg"
	card.add_child(lv_bg)
	var lv_txt := PartsKit.label("", Rect2(6, 20, 52, 40), 22, Color(1, 0.95, 0.85))
	lv_txt.name = "LevelTxt"
	card.add_child(lv_txt)
	# 星级条
	var info := PartsKit.nine("Basic/infoBg", Rect2(4, 290, 186, 30))
	info.name = "InfoBg"
	card.add_child(info)
	for i in range(5):
		var st := PartsKit.img("Basic/star1_4", Rect2(58 + i * 21, 292, 20, 20))
		st.name = "Star%d" % i
		card.add_child(st)
	# 职业小徽
	var occ := PartsKit.img("Basic/smallImgOccupation1", Rect2(6, 284, 33, 33))
	occ.name = "Occ"
	card.add_child(occ)
	# 未解锁灰蒙层
	var cover := ColorRect.new()
	cover.name = "Cover"
	cover.position = Vector2(3, 11)
	cover.size = Vector2(188, 310)
	cover.color = Color(0.04, 0.03, 0.06, 0.62)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(cover)
	# 红点
	var dot := Panel.new()
	dot.name = "Dot"
	dot.position = Vector2(176, -2)
	dot.size = Vector2(16, 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = RED
	sb.corner_radius_top_left = 8
	sb.corner_radius_top_right = 8
	sb.corner_radius_bottom_left = 8
	sb.corner_radius_bottom_right = 8
	dot.add_theme_stylebox_override("panel", sb)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(dot)
	# 抬手才进详情：按下后拖动列表不应该误开页面
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and int(ev.button_index) == MOUSE_BUTTON_LEFT and not ev.pressed:
			if not _dragging:
				_on_card_pressed(str(card.get_meta("hero_id", "")))
	)
	return card

## 复用同一个卡片节点换数据（不再重建子节点）
func _bind_card(card: Control, h: Dictionary) -> void:
	var hid := str(h.get("id", ""))
	card.set_meta("hero_id", hid)
	card.name = "Card_" + hid
	var q := clampi(int(h.get("quality", 0)), 0, 5)
	var owned := bool(h.get("owned", true))
	# 品质色阶：patronsItemBg1 灰 / 2 青 / 3 蓝(优秀) / 4 紫(卓越) / 5 橙(传奇) / 6 红(无双) / 7 星空(神话)
	# 所以 quality 0..4 要落到 3..7（之前写 q+1，整体低了两档：传奇拿成蓝色）。
	var bg_idx := clampi(q + 3, 1, 7)
	var lv_idx := clampi(q + 3, 1, 6)
	PartsKit.apply_nine(card.get_node("Bg") as NinePatchRect, "Basic3/patronsItemBg%d" % bg_idx)
	(card.get_node("ArtBox/Portrait") as TextureRect).texture = _portrait_texture(str(h.get("portrait", "")))
	var banner := card.get_node("Banner") as TextureRect
	var banner_tex := PartsKit.file_texture("res://assets/heroes/banner_q%d.png" % q)
	if banner_tex != null:
		banner.texture = banner_tex
		banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	else:
		banner.texture = PartsKit.texture("Basic3/patronsItemBg%d" % bg_idx)
	var nm := str(h.get("name", ""))
	var chars: Array = []
	for i in range(nm.length()):
		chars.append(nm.substr(i, 1))
	(card.get_node("VName") as Label).text = "\n".join(chars)
	(card.get_node("LevelBg") as TextureRect).texture = PartsKit.texture("Basic/levelBg%d" % lv_idx)
	(card.get_node("LevelTxt") as Label).text = str(h.get("level", 1))
	var stars := int(h.get("star", 0))
	for i in range(5):
		var st := card.get_node("Star%d" % i) as TextureRect
		st.modulate = Color(1, 0.92, 0.65) if i < stars else Color(0.25, 0.22, 0.18, 0.85)
	var job := JOBS.find(str(h.get("category", "")))
	var occ := card.get_node("Occ") as TextureRect
	occ.visible = job > 0
	if job > 0:
		occ.texture = PartsKit.texture("Basic/smallImgOccupation%d" % job)
	(card.get_node("Cover") as ColorRect).visible = not owned
	(card.get_node("Dot") as Panel).visible = bool(h.get("red", false)) and owned


func _portrait_texture(key: String) -> Texture2D:
	if key == "":
		return null
	# 穿戴了服装的门客优先用服装半身图（heroes_cos_card），缺图才回落默认卡图/全幅立绘
	if _c != null and is_instance_valid(_c):
		var cs = _c.data.costume_system
		var cos_id: String = str(cs.get_worn_cos(key)) if cs != null else ""
		if cos_id != "":
			var pc := "res://assets/portraits/heroes_cos_card/%s.png" % cos_id
			if FileAccess.file_exists(pc):
				return _texture_from_file(pc)
	var p1 := "res://assets/portraits/heroes_card/%s.png" % key
	if FileAccess.file_exists(p1):
		return _texture_from_file(p1)
	var p2 := "res://assets/portraits/heroes/%s.png" % key
	return _texture_from_file(p2)

func _texture_from_file(path: String) -> Texture2D:
	# 走 PartsKit 的磁盘缓存：每张立绘/品质幡只解码一次（原来 109 张卡 × 2 张大图，重绑一次 2.5 秒）
	return PartsKit.file_texture(path)

# ---------------- 底部职业栏 ----------------

func _build_bottom_bar() -> void:
	var bar := Panel.new()
	bar.position = Vector2(169, 1125)
	bar.size = Vector2(412, 59)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.10, 0.08, 0.78)
	sb.corner_radius_top_left = 12
	sb.corner_radius_top_right = 12
	sb.corner_radius_bottom_left = 12
	sb.corner_radius_bottom_right = 12
	sb.border_color = Color(0.45, 0.36, 0.18, 0.9)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	bar.add_theme_stylebox_override("panel", sb)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(bar)
	for i in range(6):
		var btn := _click_area(Rect2(185 + i * 64, 1125, 55, 55), _on_job.bind(i))
		btn.add_child(PartsKit.img("Basic/imgOccupation%d" % i, Rect2(0, 0, 55, 55)))
		var glow := PartsKit.img("Basic/imgEffect2", Rect2(-8, -8, 71, 71))
		glow.name = "Glow"
		glow.visible = false
		btn.add_child(glow)
		_design.add_child(btn)
		_tab_btns.append(btn)
	# 神话门客
	var myth := _click_area(Rect2(601, 1094, 113, 109), _on_myth)
	myth.add_child(PartsKit.img("Patrons/btn_mythList", Rect2(0, 0, 113, 109)))
	_design.add_child(myth)

func _update_tab_style() -> void:
	for i in range(_tab_btns.size()):
		var btn: Control = _tab_btns[i]
		var glow := btn.get_node_or_null("Glow") as Control
		if glow != null:
			glow.visible = (i == _job)
		btn.modulate = Color(1, 1, 1, 1) if i == _job else Color(0.78, 0.76, 0.72, 1)

# ---------------- 交互 ----------------

func _click_area(rect: Rect2, cb: Callable) -> Control:
	var area := Control.new()
	area.position = rect.position
	area.size = rect.size
	area.mouse_filter = Control.MOUSE_FILTER_STOP
	area.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and int(ev.button_index) == MOUSE_BUTTON_LEFT:
			cb.call()
	)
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
		# 手机上是拖拽滚动：按下后位移超过 10px 就算拖动，抬手不再当点击
		var dy: float = event.position.y - _drag_start.y
		if not _dragging and absf(dy) > 10.0:
			_dragging = true
		if _dragging:
			var max_scroll := maxf(0.0, _grid.size.y - CLIP_RECT.size.y)
			_scroll_y = clampf(_drag_base + dy, -max_scroll, 0.0)
			_grid.position.y = _scroll_y

## dir > 0 = 向下滚（内容上移）
func _scroll(dir: float) -> void:
	if _grid == null:
		return
	var max_scroll := maxf(0.0, _grid.size.y - CLIP_RECT.size.y)
	_scroll_y = clampf(_scroll_y + dir * -120.0, -max_scroll, 0.0)
	_grid.position.y = _scroll_y

func _on_back() -> void:
	if _c != null:
		_c.switch_page("mansion")

func _on_help() -> void:
	pass

func _on_filter() -> void:
	pass

func _on_attr_info() -> void:
	pass

func _on_job(idx: int) -> void:
	_job = idx
	refresh(_payload)

func _on_myth() -> void:
	pass

func _on_card_pressed(hero_id: String) -> void:
	var cb: Callable = _payload.get("on_pick", Callable())
	if cb.is_valid():
		cb.call(hero_id)
