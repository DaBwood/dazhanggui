# ============================================================
# 门客列表页（原件直载）· Patrons/Main
# 生 2026-11-04：列表/卡片/页签全部用原作 FGUI 原件，脚本只绑数据。
# 用法：
#   var p := PatronsMainPage.new(c)
#   p.ensure_built(c, FguiPage.MODE_FULL)   # 或 MODE_PAGE
#   p.bind_with({"heroes": [...], "total_income": 123456, "on_pick": Callable})
# heroes 每项：{id,name,level,quality,category,star,portrait}
# ============================================================
class_name PatronsMainPage
extends FguiPage

const CARD_W := 194.0
const CARD_H := 316.0
const CARD_Y := 8.0
const CAREERS: Array = ["士", "农", "工", "商", "侠"]
# 品质底色调（优秀/卓越/传奇/无双/神话），与 assets/heroes/banner_q0..q4 一致
const QUALITY_COLORS: Array = [
	Color(0.72, 0.72, 0.72), Color(0.55, 0.80, 0.72), Color(0.55, 0.72, 0.95),
	Color(0.76, 0.62, 0.95), Color(0.98, 0.80, 0.45),
]
var _current_career: int = -1

# FGUI 的 visible setter 有缓存早退，写 CanvasItem 才真生效（踩坑 73）
static func _sync_visible(o: FGUIObject, v: bool) -> void:
	if o != null and o.node is CanvasItem:
		(o.node as CanvasItem).visible = v

var _on_pick: Callable = Callable()


func _init(p_c: Node) -> void:
	super._init(p_c, "Patrons", "Main")


func _bind() -> void:
	var heroes: Array = []
	var total := 0
	var on_pick: Callable = Callable()
	if _payload is Dictionary:
		heroes = _payload.get("heroes", [])
		total = int(_payload.get("total_income", 0))
		on_pick = _payload.get("on_pick", Callable())
	_on_pick = on_pick
	# 顶行：门客数量 / 门客总赚钱；右上筛选默认「资质排序」
	# （原件 btnFilter 是 ComboBox：显示文字来自 items[selected]，不能直接改 title 字段）
	var filter := find("btn_filter")
	var cb := filter as FGUIComboBox
	if cb != null:
		cb.items = ["资质排序", "等级排序", "赚速排序"]
	text("txt_patrons_num", "门客数量：%d" % heroes.size())
	text("txt_attr_name", "门客总赚钱：")
	text("txt_attr", _fmt(total) if c == null else c.format_number(total))
	# 职业页签：index 0 = 全部（-1），1..5 = 5 职业（原件 6 个按钮）
	for i in range(6):
		on("btn_occupation%d" % i, _on_career.bind(-1 if i == 0 else i - 1))
	_current_career = -1
	_on_career(-1)
	_bind_list(heroes)


func _bind_list(heroes: Array) -> void:
	var lst := find("list") as FGUIList
	if lst == null:
		push_warning("PatronsMainPage: 找不到 list")
		return
	lst.num_items = heroes.size()
	# 非虚拟列表：num_items 只是占位，卡片要自己逐张绑（同 bag_fgui_view.gd:279 口径）
	for i in range(heroes.size()):
		var item := lst.get_child_at(i) as FGUIComponent
		if item != null:
			_bind_card(item, heroes[i])


func _bind_card(item: FGUIComponent, h: Dictionary) -> void:
	var id := str(h.get("id", ""))
	item.name = "card_" + id
	text_of(item, "txtLevel", str(h.get("level", 1)))
	# 名字竖排：原件的 txtName 是 28×150 的竖条，按字换行
	var nm := str(h.get("name", id))
	text_of(item, "txtName", "\n".join(_chars(nm)))
	text_of(item, "txtName1", nm if nm.length() <= 2 else nm.substr(0, 2))
	# 品质底：8 页控制器 c1 的前 4 页对应 优秀/卓越/传奇/无双
	ctrl_of(item, "", "c1", clampi(int(h.get("quality", 0)), 0, 7))
	# 星级：starItem 有 5 个星位（n10..n14）
	var star := clampi(int(h.get("star", 0)), 0, 5)
	ctrl_of(item, "starItem", "c1", star)
	# 职业图标：occupationItem 的 n10..n15
	var cat := str(h.get("category", ""))
	var ci := CAREERS.find(cat)
	if ci >= 0:
		ctrl_of(item, "occupationItem", "c1", ci)
	# 未解锁也照样画立绘（原作就是灰蒙层压在立绘上，m04673），只把星条/职业章这类「已有」信息藏掉
	var owned: bool = bool(h.get("owned", true))
	_portrait(item, str(h.get("portrait", id)))
	if not owned:
		for cn in ["starItem", "occupationItem", "bgStar", "bgTitle"]:
			var co: FGUIObject = item.get_child(cn)
			if co != null:
				co.visible = false
	if _on_pick.is_valid():
		item.on_click(func(_ev = null) -> void:
			_on_pick.call(id))
	var rp: FGUIObject = item.get_child("imgRedPoint")
	if rp != null:
		rp.visible = bool(h.get("red", false))
	# imgCover 是「未解锁」灰蒙层：已拥有要去掉，未解锁要留着（原作未解锁就是立绘上压一层灰，m04673）
	var cover: FGUIObject = item.get_child("imgCover")
	if cover != null:
		var want_cover: bool = not bool(h.get("owned", true))
		cover.visible = want_cover
		_sync_visible(cover, want_cover)
	# 卡片品质底色：原件 bgItem 只有一张灰框，按品质给它加色（优秀/卓越/传奇/无双/神话）
	var q := clampi(int(h.get("quality", 0)), 0, QUALITY_COLORS.size() - 1)
	var bg := item.get_child("bgItem")
	if bg != null and (bg.node is CanvasItem):
		var n0 := bg.node.get_node_or_null("n0")
		if n0 is CanvasItem:
			(n0 as CanvasItem).modulate = QUALITY_COLORS[q]
	if not bool(h.get("owned", true)):
		text_of(item, "txtLevel", "")


# 原作卡片没有立绘子件（立绘由业务代码运行时塞），这里在品质底之上插一层 TextureRect
func _portrait(item: FGUIComponent, hero_id: String) -> void:
	if hero_id == "":
		return
	var tex: Texture2D = null
	for p in ["res://assets/portraits/heroes_card/%s.png" % hero_id, "res://assets/portraits/heroes/%s.png" % hero_id]:
		if ResourceLoader.exists(p):
			tex = load(p)
			break
	if tex == null:
		return
	var tex_rect := TextureRect.new()
	tex_rect.name = "Portrait"
	tex_rect.texture = tex
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.position = Vector2(0.0, CARD_Y)
	tex_rect.size = Vector2(CARD_W, CARD_H)
	item.node.add_child(tex_rect)
	# 立绘压在品质底/等级章之上、名牌与星条之下：bgItem 之后
	var bg := item.get_child("bgItem")
	if bg != null and bg.node != null:
		var idx := bg.node.get_index() + 1
		item.node.move_child(tex_rect, idx)


func _on_career(index: int) -> void:
	_current_career = index
	var career: String = "" if index < 0 else str(CAREERS[clampi(index, 0, CAREERS.size() - 1)])
	# 页签高亮：Main 的 c1 有 6 页（全部 + 5 职业）
	ctrl("", "c1", 0 if index < 0 else index + 1)
	if c == null:
		return
	var heroes: Array = _payload.get("heroes", []) if _payload is Dictionary else []
	var shown: Array = []
	for h in heroes:
		if career == "" or str(h.get("category", "")) == career:
			shown.append(h)
	_bind_list(shown)


func _chars(s: String) -> Array:
	var out: Array = []
	for i in range(s.length()):
		out.append(s[i])
	return out


func _fmt(n: int) -> String:
	var units: Array = [[1000000000000, "万亿"], [100000000, "亿"], [10000, "万"]]
	for u in units:
		if n >= int(u[0]):
			return "%.1f%s" % [float(n) / float(u[0]), str(u[1])]
	return str(n)


# ── 无状态小工具：给「列表卡片」这类非 FguiPage 子件的对象绑字段 ──
static func text_of(comp: FGUIComponent, child: String, v: String) -> void:
	var o: FGUIObject = comp.get_child(child)
	if o != null and ("text" in o):
		o.set("text", v)


static func ctrl_of(comp: FGUIComponent, child: String, ctl: String, idx: int) -> void:
	var target: FGUIComponent = comp if child == "" else comp.get_child(child) as FGUIComponent
	if target == null:
		return
	var ctl_obj: FGUIController = target.get_controller(ctl)
	if ctl_obj == null:
		return
	ctl_obj.selected_index = clampi(idx, 0, ctl_obj.page_names.size() - 1)