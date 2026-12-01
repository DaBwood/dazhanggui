# ============================================================
# 原件直载基类·FguiPage（2026-11-04 立）
# 一句话：把 generated/fairygui 里 813 个「原作组件」变成一行代码可用的页面，
#   子类只写 _bind() 绑数据，不再手搓控件、不再算坐标。
#
# 三层结构（全部由本类接管，子类不用管）：
#   self(FguiPage)  ── 全屏透明层，只负责挂载与缩放
#     _dim           ── 弹窗变暗底（MODE_POPUP 才有）
#     _holder        ── 裁剪容器（MODE_PAGE：夹在顶栏/底栏之间）
#       _back        ── 两侧留边的补底色
#       <原件节点>    ── FGUIPackage.create_object() 出来的整窗
#
# 用法：
#   class_name PatronsInfoPage
#   extends FguiPage
#   func _init(p_c: Node) -> void:
#       super._init(p_c, "Patrons", "Info")
#   func _bind() -> void:
#       text("txt_name", _patron["name"])
#       on("btn_close", _back)
#
#   # 打开
#   _page = PatronsInfoPage.new(c)
#   _page.ensure_built(c, FguiPage.MODE_PAGE)
#   _page.bind_with({"name": "李清照"})      # 先塞数据再 bind
#
# 组件名→包名的完整对照见 docs/fgui组件索引.md（自动生成，813 条）。
# ============================================================
class_name FguiPage
extends Control

const PKG_DIR := "res://assets/fgui/"
const WIN_SIZE := Vector2(750.0, 1334.0)   # 原作竖屏设计尺寸（12 个包统一口径）
# 整窗实际有内容的高度：1334 里底部约 94px 是留白。按 1240 定等比缩放基准，
# 既完整显示内容又不至于缩得过小（背包页已按这个口径验证过，沿用）。
const WIN_CONTENT_H := 1240.0

const MODE_PAGE := 0    # 整页：只占顶栏/底栏之间的夹心区（背包/挚友页形态）
const MODE_POPUP := 1   # 弹窗：整屏居中 + 变暗底（原件自带窗框，不再套 576×625 羊皮纸框）
const MODE_FULL := 2    # 全屏：铺满视口（登录/大活动形态）

# 包加载顺序。Basic 系/Items/Patrons 之间互相 preload（依赖成环），
# 只能按这个实测可用的固定顺序整包预载；FGUIPackage 按名去重，重复调用幂等。
const LOAD_ORDER: Array = [
	"Basic3", "Basic2", "Basic", "Items", "Patrons", "Common2",
	"Bag", "Beauty", "BeautyBook", "BeautyLooks", "BeautySkill", "AnimalsEntry",
]

var c: Node = null            # game_controller
var data = null               # GameData（p_c.data）
var pkg_name := ""            # 组件所属包，如 "Patrons"
var comp_name := ""           # 组件名，如 "Info"
var obj: FGUIComponent = null # 原件根组件（带 generated 包装类时就是 UI_PatronsInfo）
var bound := false            # _bind() 是否已跑过

var _holder: Control = null   # 裁剪/缩放容器
var _back: ColorRect = null   # 夹心区留边补底
var _dim: ColorRect = null    # 弹窗变暗底
var _mode := MODE_PAGE
var _built := false
var _resize_hooked := false
var _payload: Variant = null  # bind_with() 塞进来的数据，_bind() 里自取


func _init(p_c: Node, p_pkg: String, p_comp: String) -> void:
	c = p_c
	if p_c != null and "data" in p_c:
		data = p_c.data
	pkg_name = p_pkg
	comp_name = p_comp
	name = "Fgui_" + p_pkg + "_" + p_comp
	mouse_filter = Control.MOUSE_FILTER_PASS


# ── 对外主入口 ────────────────────────────────────────────
# 建（或复用）整窗并挂到 host 下。host 传 c 即挂全屏；成对调用 close() 释放。
func ensure_built(p_host: Control, p_mode: int = MODE_PAGE) -> bool:
	if _built and is_instance_valid(obj) and obj.node != null:
		_layout()
		_ensure_bound()
		return true
	_mode = p_mode
	if p_host != null and get_parent() == null:
		p_host.add_child(self)
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_PASS
	if not _ensure_packages():
		return false
	var pkg: FGUIPackage = FGUIPackage.get_by_name(pkg_name)
	if pkg == null:
		push_error("FguiPage: 包未注册 " + pkg_name)
		return false
	var created: FGUIObject = pkg.create_object(comp_name)
	if created == null:
		push_error("FguiPage: 组件创建失败 " + pkg_name + "/" + comp_name)
		return false
	obj = created as FGUIComponent
	if obj == null:
		push_error("FguiPage: " + pkg_name + "/" + comp_name + " 不是组件（GComponent）")
		return false
	_build_layers()
	obj.node.name = pkg_name + "_" + comp_name
	_holder.add_child(obj.node)
	if obj.node is Control:
		(obj.node as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	_normalize_touch(obj)
	_built = true
	_hook_resize()
	_layout()
	call_deferred("_layout")   # 首帧宿主矩形可能还没刷新（同背包页口径）
	_ensure_bound()
	return true


func bind_with(p_payload: Variant) -> void:
	_payload = p_payload
	bound = false
	if _built:
		_ensure_bound()


func close() -> void:
	_built = false
	if is_instance_valid(obj) and obj.node != null:
		obj.node.queue_free()
	obj = null
	if is_instance_valid(_holder):
		_holder.queue_free()
	_holder = null
	if is_instance_valid(_back):
		_back.queue_free()
	_back = null
	if is_instance_valid(_dim):
		_dim.queue_free()
	_dim = null
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


# ── 子类只需重写这个 ──────────────────────────────────────
# 在这里把数据填进原件：text() / icon() / on() / ctrl() / show_child() / hide_child()
func _bind() -> void:
	pass


# ── 取子件 / 绑事件 / 填数据 ───────────────────────────────
# 支持 "a/b/c" 多级路径；找不到返回 null（不报错，便于跨页复用同一份绑定代码）
# 子件名两种写法都认：原件的 closeItem / btnUpgrade（驼峰）和我们生成的 close_item（下划线）
func find(p_path: String) -> FGUIObject:
	if obj == null:
		return null
	var cur: FGUIObject = obj
	for seg in p_path.split("/", false):
		if cur == null:
			return null
		var comp := cur as FGUIComponent
		if comp == null:
			return null
		var one: FGUIObject = comp.get_child(seg)
		if one == null and seg.contains("_"):
			one = comp.get_child(_to_camel(seg))
		if one == null:
			one = comp.get_child(seg.to_lower())
		cur = one
	return cur


func _to_camel(p_s: String) -> String:
	var out := ""
	var up := false
	for i in range(p_s.length()):
		var ch := p_s[i]
		if ch == "_":
			up = true
			continue
		out += ch.to_upper() if up else ch
		up = false
	return out


func text(p_path: String, p_text: String) -> bool:
	var o := find(p_path)
	if o == null or not ("text" in o):
		return false
	o.set("text", p_text)
	return true


func icon(p_path: String, p_url: String) -> bool:
	var o := find(p_path)
	if o == null or not (o is FGUILoader):
		return false
	(o as FGUILoader).url = p_url
	return true


# 切控制器（页签/品质页）：p_comp_path 是组件路径（"" = 根组件），p_controller 是控制器名
func ctrl(p_comp_path: String, p_controller: String, p_index: int) -> bool:
	var comp := obj
	if p_comp_path != "":
		comp = find(p_comp_path) as FGUIComponent
	if comp == null:
		return false
	var one: FGUIController = comp.get_controller(p_controller)
	if one == null:
		push_warning("FguiPage: 找不到控制器 " + p_controller)
		return false
	one.selected_index = p_index
	return true


func show_child(p_path: String) -> void:
	var o := find(p_path)
	if o != null:
		o.visible = true


func hide_child(p_path: String) -> void:
	var o := find(p_path)
	if o != null:
		o.visible = false


# 给任意子件接点击：是按钮走 FGUI 的 on_click，否则给它的 Control 接 gui_input。
# 关键：回调存在 meta 里、只接一次原生信号（同名页面重 bind 时换 meta 即可），
# 否则「先 ensure_built（空 payload）再 bind_with（真 payload）」会把旧回调焊死
# （2026-11-04 门客详情关闭按钮踩过：关掉的是旧页，宿主页还藏着不回来）。
func on(p_path: String, p_cb: Callable) -> bool:
	var o := find(p_path)
	if o == null:
		push_warning("FguiPage: 找不到子件 " + p_path + "（" + pkg_name + "/" + comp_name + "）")
		return false
	return on_obj(o, p_cb)


# 同 on()，但直接对已有的 FGUIObject 接点击（列表项、panel 内同名字段都走这里）
func on_obj(o: FGUIObject, p_cb: Callable) -> bool:
	if o == null:
		return false
	# 整屏「点空白关闭」热区之类默认 touchable 的容器会被本函数打开（例如列表项），
	# 用完必须由调用方按需关回去；常规子件走 _normalize_touch 统一关闭。
	var btn := o as FGUIButton
	if btn != null:
		btn.set_meta("fgui_click_cb", p_cb)
		if not btn.has_meta("fgui_btn_bound"):
			btn.set_meta("fgui_btn_bound", true)
			btn.on_click(func() -> void:
				var cb: Callable = btn.get_meta("fgui_click_cb", Callable())
				if cb.is_valid():
					cb.call()
			)
		return true
	# 非按钮：走 FGUI 自己的 click 事件（先置 touchable，否则 hit_test 直接跳过它）。
	# 不能用 Control.gui_input：原件里常有一整屏 touchable 的「点空白关闭」按钮盖在所有子件之上，
	# Godot 原生输入会被它吃掉，子件的 gui_input 永远收不到（2026-11-04 实测）。
	o.touchable = true
	o.set_meta("fgui_click_cb", p_cb)
	if not o.has_meta("fgui_tap_bound"):
		o.set_meta("fgui_tap_bound", true)
		o.on("click", func() -> void:
			var cb: Callable = o.get_meta("fgui_click_cb", Callable())
			if cb.is_valid():
				cb.call()
		)
	return true


# 原件里大量「容器」默认 touchable，会把整屏的点击吃掉（FGUI hit_test 只挑 touchable 的对象，
# 而它盖在按钮上面）。统一策略：除了 FGUIButton，其余默认不可点；需要点的子件由 on() 单独打开。
func _normalize_touch(o: FGUIObject) -> void:
	if o == null:
		return
	if not (o is FGUIButton):
		o.touchable = false
	var comp := o as FGUIComponent
	if comp == null:
		return
	for ch in comp.children:
		_normalize_touch(ch)


# ── 内部：包 / 层 / 布局 ──────────────────────────────────
func _ensure_packages() -> bool:
	var target_index: int = LOAD_ORDER.find(pkg_name)
	if target_index < 0:
		target_index = LOAD_ORDER.size() - 1
	for i in range(target_index + 1):
		var one: String = LOAD_ORDER[i]
		if FGUIPackage.get_by_name(one) != null:
			continue
		if FGUIPackage.add_package(PKG_DIR + one + ".fui") == null:
			push_error("FguiPage: 包加载失败 " + one)
			return false
	# 目标包不在 LOAD_ORDER 里（Popup / Rank / Mansion 这类按页才用的包）时，依赖装完还要单独装它，
	# 否则这里静默返回 false，页面永远建不出来（m04673 信物页就是这个）
	if FGUIPackage.get_by_name(pkg_name) == null:
		if FGUIPackage.add_package(PKG_DIR + pkg_name + ".fui") == null:
			push_error("FguiPage: 包加载失败 " + pkg_name)
			return false
	return FGUIPackage.get_by_name(pkg_name) != null


func _build_layers() -> void:
	if _mode == MODE_POPUP and _dim == null:
		_dim = ColorRect.new()
		_dim.name = "Dim"
		_dim.color = Color(0.0, 0.0, 0.0, 0.55)
		_dim.mouse_filter = Control.MOUSE_FILTER_STOP
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_dim)
	if _holder == null:
		_holder = Control.new()
		_holder.name = "Holder"
		_holder.clip_contents = true
		_holder.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(_holder)
	if _mode == MODE_PAGE and _back == null:
		_back = ColorRect.new()
		_back.name = "Back"
		_back.color = Color(0.145, 0.137, 0.129)
		_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_holder.add_child(_back)


func _hook_resize() -> void:
	if _resize_hooked or c == null:
		return
	_resize_hooked = true
	var tree_root := c.get_tree().root
	if not tree_root.size_changed.is_connected(_layout):
		tree_root.size_changed.connect(_layout)
	# 顶栏/底栏是后设的：首次布局常跑在它们就位之前，补连接避免一直用 0 高度
	for bar_name in ["TopBar", "BottomNav"]:
		if c.has_node(bar_name):
			var bar: Control = c.get_node(bar_name)
			if not bar.resized.is_connected(_layout):
				bar.resized.connect(_layout)
			if not bar.visibility_changed.is_connected(_layout):
				bar.visibility_changed.connect(_layout)


func _layout() -> void:
	if not _built or obj == null or obj.node == null or not is_instance_valid(_holder):
		return
	var vs: Vector2 = c.get_viewport_rect().size
	if vs.x <= 0.0 or vs.y <= 0.0:
		return
	if _mode == MODE_PAGE:
		var top_h := 0.0
		if c.has_node("TopBar") and c.get_node("TopBar").visible:
			top_h = c.get_node("TopBar").size.y
		var bot_h := 0.0
		if c.has_node("BottomNav") and c.get_node("BottomNav").visible:
			bot_h = c.get_node("BottomNav").size.y
		var area := Rect2(Vector2(0.0, top_h), Vector2(vs.x, maxf(1.0, vs.y - top_h - bot_h)))
		var sc := minf(area.size.x / WIN_SIZE.x, area.size.y / WIN_CONTENT_H)
		_holder.position = area.position
		_holder.size = area.size
		if _back != null:
			_back.position = Vector2.ZERO
			_back.size = area.size
		obj.node.scale = Vector2(sc, sc)
		obj.node.position = Vector2((area.size.x - WIN_SIZE.x * sc) * 0.5, 0.0)
		return
	# POPUP / FULL：整窗等比铺在视口内（留 8px 呼吸边），居中
	var sc2 := minf((vs.x - 16.0) / WIN_SIZE.x, (vs.y - 16.0) / WIN_SIZE.y)
	_holder.position = Vector2.ZERO
	_holder.size = vs
	obj.node.scale = Vector2(sc2, sc2)
	obj.node.position = Vector2((vs.x - WIN_SIZE.x * sc2) * 0.5, (vs.y - WIN_SIZE.y * sc2) * 0.5)


func _ensure_bound() -> void:
	if bound:
		return
	bound = true
	_bind()
