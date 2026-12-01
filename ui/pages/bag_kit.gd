extends Control

## 背包页 · 零件库原生版（2026-12-01 起）
## 不走 FairyGUI 运行时：背景/内框/页签/标题/格子底全部是 assets/parts 下的普通 PNG。
## 布局照抄原件 Bag/Main（见 dzg-dev/tools/_layout_Bag_Main.json 与 _layout_Items_ui___3tn1skchk5ti4l.json）：
##   整窗 750×1334；标题条 (0,0,343,57)；三页签 217×51 @ x=16/236/456, y=107；
##   格子列表 (41,192,673,972)；格子 120×125，步长 137/142（实测 FGUI 版 list1 排布）；
##   底部「所有/品质」两个下拉 140×43 @ (421,1168)/(579,1168)。
## 数据整理在 ui/pages/bag_data.gd；点击格子复用 bag_page 的详情/合成弹窗（功能零丢失）。

const DESIGN := Vector2(750, 1334)
const CELL := Vector2(120, 125)
const CELL_STEP := Vector2(137, 142)
const GRID_COLS := 5
const GRID_CLIP := Rect2(41, 192, 673, 972)
const TAB_SIZE := Vector2(217, 51)
const TAB_X: Array = [16.0, 236.0, 456.0]
const TAB_Y := 107.0
const TABS: Array = ["道具", "活动", "合成"]
const BAG_BG := "res://assets/backgrounds/bg_bag.png"

const GOLD := Color(0.96, 0.88, 0.70)
const GOLD_DIM := Color(0.82, 0.74, 0.58)
const BEIGE := Color(0.95, 0.90, 0.80)

var _c: Node = null
var _data: BagData = null
var _design: Control = null
var _bg: TextureRect = null
var _bg_dim: ColorRect = null
var _clip: Control = null
var _grid: Control = null
var _empty_lbl: Label = null

var _tab_nodes: Array = []     # [{btn, sel, unsel, label}] × 3
var _cells: Array = []         # 格子节点池
var _entries: Array = []
var _tab: int = 0
var _scroll_y: float = 0.0
var _pressing := false
var _dragging := false
var _drag_start := Vector2.ZERO
var _drag_base: float = 0.0

var _count_style: StyleBoxFlat = null   # 所有数量条共用一个 StyleBox（几十格省内存）

func setup(p_c: Node) -> void:
	_c = p_c
	name = "BagKit"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_data = BagData.new(p_c)
	if p_c.bag_page != null:
		_data.set_recipes(p_c.bag_page.COMPOSE_RECIPES)

## 打开背包页：host 为空时按宿主尺寸铺满
func open(host: Control) -> void:
	if _design == null:
		_build(host)
	visible = true
	refresh()

func close() -> void:
	visible = false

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
	_build_inner_frame()
	_build_header()
	_build_tabs()
	_build_grid()
	_build_footer()
	_build_empty_hint()

func _fit() -> void:
	if _design == null:
		return
	# 按宽度撑满（与门客列表同一个口径）：750 宽放到 600 宽时高度 1067，
	# 宿主（页面容器 600×971）底部的 96px 由底部导航盖住，设计稿那一段本来就是空白。
	var s := size.x / DESIGN.x
	if s <= 0.0:
		s = 1.0
	_design.scale = Vector2(s, s)
	_design.position = Vector2.ZERO
	_design.size = Vector2(DESIGN.x, maxf(DESIGN.y, ceilf(size.y / s)))
	if _bg != null:
		_bg.size = _design.size
	if _bg_dim != null:
		_bg_dim.size = _design.size

# ---------------- 背景 / 内框 ----------------

func _build_bg() -> void:
	var tex_rect := TextureRect.new()
	tex_rect.name = "Bg"
	var tex := PartsKit.file_texture(BAG_BG)
	if tex != null:
		tex_rect.texture = tex
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex_rect.position = Vector2.ZERO
	tex_rect.size = _design.size
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(tex_rect)
	_bg = tex_rect
	# 背景是通用场景图，压暗一层让格子/页签更清楚，同时贴近原作背包的暗棕木纹调
	var dim := ColorRect.new()
	dim.name = "BgDim"
	dim.color = Color(0.05, 0.035, 0.025, 0.42)
	dim.position = Vector2.ZERO
	dim.size = _design.size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_design.add_child(dim)
	_bg_dim = dim

## 原件 n41：整页内框（左右两条 2px 竖金线 + 深色底），(14,136) 722×1071
func _build_inner_frame() -> void:
	_design.add_child(PartsKit.nine("Basic3/infoBgBottom", Rect2(14, 136, 722, 1071)))
	_design.add_child(PartsKit.img("Basic3/imgLineL", Rect2(14, 136, 2, 1071)))
	_design.add_child(PartsKit.img("Basic3/imgLineR", Rect2(734, 136, 2, 1071)))

# ---------------- 顶部标题条 ----------------

func _build_header() -> void:
	_design.add_child(PartsKit.nine("Basic2/bgReturnPart", Rect2(0, 0, 343, 57)))
	var back := _click_area(Rect2(0, 0, 86, 64), _on_back)
	back.add_child(PartsKit.img("Basic/btnReturn", Rect2(2, -6, 68, 71)))
	_design.add_child(back)
	_design.add_child(PartsKit.label("背包", Rect2(53, 10, 177, 40), 30, GOLD))

# ---------------- 三页签 ----------------

func _build_tabs() -> void:
	for i in range(3):
		var btn := _click_area(Rect2(TAB_X[i], TAB_Y, TAB_SIZE.x, TAB_SIZE.y), _on_tab.bind(i))
		var unsel := PartsKit.img("Basic/btnBgUnselect1", Rect2(0, 0, TAB_SIZE.x, TAB_SIZE.y))
		unsel.name = "Unsel"
		btn.add_child(unsel)
		var sel := PartsKit.img("Basic/btnBgSelected1", Rect2(0, 0, TAB_SIZE.x, TAB_SIZE.y))
		sel.name = "Sel"
		sel.visible = false
		btn.add_child(sel)
		var lb := PartsKit.label(TABS[i], Rect2(0, 0, TAB_SIZE.x, TAB_SIZE.y), 26, GOLD_DIM)
		lb.name = "Title"
		btn.add_child(lb)
		_design.add_child(btn)
		_tab_nodes.append({"btn": btn, "sel": sel, "unsel": unsel, "label": lb})
	_update_tab_style()

func _update_tab_style() -> void:
	for i in range(_tab_nodes.size()):
		var row: Dictionary = _tab_nodes[i]
		(row["sel"] as Control).visible = (i == _tab)
		(row["unsel"] as Control).visible = (i != _tab)
		(row["label"] as Label).add_theme_color_override("font_color", GOLD if i == _tab else GOLD_DIM)

# ---------------- 格子列表 ----------------

func _build_grid() -> void:
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.position = GRID_CLIP.position
	_clip.size = GRID_CLIP.size
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_PASS
	_design.add_child(_clip)
	_grid = Control.new()
	_grid.name = "Grid"
	_grid.size = Vector2(GRID_CLIP.size.x, 0)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_grid)

func _create_cell() -> Control:
	var cell := Control.new()
	cell.name = "Cell"
	cell.size = CELL
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	# 品质底（原件 bgItem：120×120，格子内下移 5px；页号 0-6 = goodsItemBg1..7）
	var bg := TextureRect.new()
	bg.name = "Bg"
	bg.position = Vector2(0, 5)
	bg.size = Vector2(120, 120)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(bg)
	# 图标（原件 icon：114×114 @ (3,8)）
	var icon_rect := TextureRect.new()
	icon_rect.name = "Icon"
	icon_rect.position = Vector2(3, 8)
	icon_rect.size = Vector2(114, 114)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(icon_rect)
	# 无图标时的名字小标签（居中盖住图标区）
	var nm := PartsKit.label("", Rect2(2, 38, 116, 44), 18, BEIGE)
	nm.name = "Name"
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cell.add_child(nm)
	# 数量条（原件 bgCount 114×30 @ (3,92)：半透明黑）
	if _count_style == null:
		_count_style = StyleBoxFlat.new()
		_count_style.bg_color = Color(0.0, 0.0, 0.0, 0.55)
		_count_style.corner_radius_top_left = 6
		_count_style.corner_radius_top_right = 6
		_count_style.corner_radius_bottom_left = 6
		_count_style.corner_radius_bottom_right = 6
	var cnt_bg := Panel.new()
	cnt_bg.name = "CountBg"
	cnt_bg.position = Vector2(3, 92)
	cnt_bg.size = Vector2(114, 30)
	cnt_bg.add_theme_stylebox_override("panel", _count_style)
	cnt_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(cnt_bg)
	# 数量文字（原件 txtCount 右对齐压到格子右缘）
	var cnt := PartsKit.label("", Rect2(3, 90, 108, 32), 24, BEIGE, HORIZONTAL_ALIGNMENT_RIGHT)
	cnt.name = "Count"
	cnt.add_theme_constant_override("outline_size", 4)
	cnt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	cell.add_child(cnt)
	cell.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and int(ev.button_index) == MOUSE_BUTTON_LEFT and not ev.pressed:
			if not _dragging:
				_on_cell_pressed(cell)
	)
	return cell

func _ensure_cell(idx: int) -> Control:
	while _cells.size() <= idx:
		var cell := _create_cell()
		_grid.add_child(cell)
		_cells.append(cell)
	return _cells[idx] as Control

func _bind_cell(cell: Control, entry: Variant) -> void:
	var recipe: Dictionary = {}
	var item_id := ""
	var count := 0
	if entry is Dictionary:
		recipe = entry
		item_id = str(recipe.get("output", ""))
		count = _data.recipe_count(recipe)
	else:
		item_id = str(entry)
		count = _data.count_of(item_id)
	cell.set_meta("item_id", item_id)
	cell.set_meta("recipe", recipe)
	cell.name = "Cell_" + item_id
	(cell.get_node("Bg") as TextureRect).texture = PartsKit.texture(
		"Items/goodsItemBg%d" % (_data.quality_page(item_id) + 1))
	var icon_path: String = _data.icon_path(item_id)
	var icon_rect := cell.get_node("Icon") as TextureRect
	icon_rect.texture = PartsKit.file_texture(icon_path)
	icon_rect.visible = icon_path != ""
	var nm := cell.get_node("Name") as Label
	nm.text = _data.display_name(item_id, recipe)
	nm.visible = icon_path == ""
	(cell.get_node("CountBg") as Panel).visible = count > 0
	var cnt := cell.get_node("Count") as Label
	cnt.text = str(count) if count > 0 else ""
	cnt.visible = count > 0

func refresh() -> void:
	if _grid == null:
		return
	_entries = _data.tab_entries(_tab)
	var total := _entries.size()
	for i in range(total):
		var cell := _ensure_cell(i)
		cell.visible = true
		cell.position = Vector2(int(i % GRID_COLS) * CELL_STEP.x, int(i / float(GRID_COLS)) * CELL_STEP.y)
		_bind_cell(cell, _entries[i])
	for i in range(total, _cells.size()):
		(_cells[i] as Control).visible = false
	var rows := int(ceil(float(total) / float(GRID_COLS)))
	_grid.size = Vector2(GRID_CLIP.size.x, rows * CELL_STEP.y)
	_scroll_y = 0.0
	_grid.position = Vector2.ZERO
	_update_tab_style()
	if _empty_lbl != null:
		_empty_lbl.visible = total == 0

# ---------------- 底部下拉 / 空提示 ----------------

func _build_footer() -> void:
	_design.add_child(_combo("所有", Rect2(421, 1168, 140, 43)))
	_design.add_child(_combo("品质", Rect2(579, 1168, 140, 43)))

func _combo(text: String, rect: Rect2) -> Control:
	var btn := Control.new()
	btn.position = rect.position
	btn.size = rect.size
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.add_child(PartsKit.nine("Basic/comboBoxBtnBg", Rect2(0, 0, rect.size.x, rect.size.y)))
	btn.add_child(PartsKit.label(text, Rect2(8, 0, rect.size.x - 40, rect.size.y), 22, GOLD_DIM, HORIZONTAL_ALIGNMENT_LEFT))
	btn.add_child(PartsKit.img("Basic/comboBoxBtnIcon", Rect2(rect.size.x - 34, 14, 29, 22)))
	return btn

func _build_empty_hint() -> void:
	_empty_lbl = PartsKit.label("暂无道具", Rect2(162, 638, 424, 92), 30, GOLD_DIM)
	_empty_lbl.name = "Empty"
	_empty_lbl.visible = false
	_design.add_child(_empty_lbl)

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
		var dy: float = event.position.y - _drag_start.y
		if not _dragging and absf(dy) > 10.0:
			_dragging = true
		if _dragging:
			_apply_scroll(_drag_base + dy)

func _scroll(dir: float) -> void:
	_apply_scroll(_scroll_y + dir * -120.0)

func _apply_scroll(want: float) -> void:
	var max_scroll := maxf(0.0, _grid.size.y - GRID_CLIP.size.y)
	_scroll_y = clampf(want, -max_scroll, 0.0)
	_grid.position.y = _scroll_y

func _on_back() -> void:
	if _c != null:
		_c.switch_page("mansion")

func _on_tab(idx: int) -> void:
	if idx == _tab:
		return
	_tab = idx
	refresh()

func _on_cell_pressed(cell: Control) -> void:
	if _c == null or not cell.has_meta("item_id"):
		return
	var recipe: Dictionary = cell.get_meta("recipe")
	if recipe.is_empty():
		_c.bag_page._show_item_detail_popup(str(cell.get_meta("item_id")))
	else:
		_c.bag_page._show_compose_popup(recipe)
