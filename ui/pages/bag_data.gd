class_name BagData
extends RefCounted

## 背包数据整理（零件库版 2026-12-01）
## 只做「背包里有什么、每格显示什么」，不碰任何 UI。FGUI 版（ui/pages/bag_fgui_view.gd）
## 里同样的逻辑内联在渲染函数里，这里抽出来给零件库版用；FGUI 版验收下线后即成为唯一实现。
## 数据口径与 FGUI 版逐条对齐（同一套 ITEM_CONFIG / item_icon_map / costume_configs）。

const COS_PREFIX := "cos:"                              # 背包里服装道具的伪 id 前缀
const ITEM_ICON_DIR := "res://assets/items/icons/"       # 道具图标库（原作 6 位图标 id 命名）
const COS_ICON_DIR := "res://assets/costumes/icons/"     # 服装图标（<skin_id>.png）
const ICON_MAP_PATH := "res://data/item_icon_map.json"   # 工程道具 id -> 图标 id + quality
## 「活动」页签数据源：活动限定产出的道具 id（原作由活动系统下发，本工程暂无活动玩法，按清单列举）
const EVENT_ITEM_IDS: Array = ["lottery_ticket"]

var c      # game_controller 根脚本
var data   # GameData

var _icon_map: Dictionary = {}
var _cos_index: Dictionary = {}
var _icon_path_cache: Dictionary = {}
var _recipes: Array = []

func _init(p_c):
	c = p_c
	data = p_c.data
	_load_icon_map()

## 合成配方由 bag_page 注入（COMPOSE_RECIPES 是页面常量，避免这里反向依赖页面类）
func set_recipes(p_recipes: Array) -> void:
	_recipes = p_recipes

func _load_icon_map() -> void:
	if not FileAccess.file_exists(ICON_MAP_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ICON_MAP_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		var m: Variant = (parsed as Dictionary).get("map", {})
		if typeof(m) == TYPE_DICTIONARY:
			_icon_map = m

# ---------------- 三个页签的条目 ----------------

## tab: 0=道具 1=活动 2=合成。返回「道具 id」或「配方字典」数组。
func tab_entries(tab: int) -> Array:
	match tab:
		1:
			return _owned_item_ids(true)
		2:
			return _recipes.duplicate()
	return _owned_item_ids(false)

## 已拥有道具 id 列表；only_event=true 时只取 EVENT_ITEM_IDS 里的（活动页签）
func _owned_item_ids(only_event: bool) -> Array:
	var out: Array = []
	var src: Array = EVENT_ITEM_IDS if only_event else data.ITEM_CONFIG.keys()
	for item_id in src:
		if not data.ITEM_CONFIG.has(item_id):
			continue
		var cfg: Dictionary = data.ITEM_CONFIG[item_id]
		if bool(cfg.get("hide_in_bag", false)):
			continue
		if count_of(str(item_id)) <= 0:
			continue
		out.append(str(item_id))
	# 已解锁的门客服装也当道具陈列（挚友服装暂不进背包：换装界面还没做）
	if not only_event:
		out.append_array(_owned_cos_item_ids())
	return out

# ---------------- 单条查询 ----------------

func count_of(item_id: String) -> int:
	if item_id.begins_with(COS_PREFIX):
		return 1
	if item_id == "lottery_ticket":
		return int(data.lottery_ticket)
	return int(data.items.get(item_id, 0))

## 合成条目的现有份数：珍兽走珍兽仓，道具走背包
func recipe_count(recipe: Dictionary) -> int:
	var out_id := str(recipe.get("output", ""))
	if str(recipe.get("output_type", "")) == "beast":
		if data.has_method("get_beast_instance_count"):
			return int(data.get_beast_instance_count(out_id))
		return int(data.beasts.get(out_id, 0))
	return count_of(out_id)

## 格子显示名：道具表名 > 服装名 > 珍兽名 > 兜底 id
func display_name(item_id: String, recipe: Dictionary = {}) -> String:
	var nm := ""
	if item_id.begins_with(COS_PREFIX):
		nm = str(_cos_meta(item_id).get("name", ""))
	else:
		nm = str((data.ITEM_CONFIG.get(item_id, {}) as Dictionary).get("name", ""))
	if nm == "" and str(recipe.get("output_type", "")) == "beast":
		nm = beast_name(item_id)
	if nm == "":
		nm = item_id
	return nm

## 图标贴图路径（空串＝无图标，格子退化为「名字小标签」）
func icon_path(item_id: String) -> String:
	if _icon_path_cache.has(item_id):
		return _icon_path_cache[item_id]
	var found := ""
	if item_id.begins_with(COS_PREFIX):
		var skin := str(_cos_meta(item_id).get("skin", ""))
		if skin != "" and FileAccess.file_exists(COS_ICON_DIR + skin + ".png"):
			found = COS_ICON_DIR + skin + ".png"
	else:
		var ent: Dictionary = _icon_map.get(item_id, {})
		var icon_id := str(ent.get("icon", ""))
		if icon_id != "" and FileAccess.file_exists(ITEM_ICON_DIR + icon_id + ".png"):
			found = ITEM_ICON_DIR + icon_id + ".png"
	_icon_path_cache[item_id] = found
	return found

## 品质页码 0-6（0=未知/白底），对应零件 Items/goodsItemBg1..7
func quality_page(item_id: String) -> int:
	var q := 0
	if item_id.begins_with(COS_PREFIX):
		q = _cos_quality_tier(str(_cos_meta(item_id).get("quality", "")))
	else:
		q = int((_icon_map.get(item_id, {}) as Dictionary).get("quality", 0))
	return clampi(q, 0, 6)

func beast_name(beast_id: String) -> String:
	if data.has_method("get_beast_config"):
		var cfg: Dictionary = data.get_beast_config(beast_id)
		if not cfg.is_empty():
			return str(cfg.get("name", beast_id))
	return beast_id

# ---------------- 服装 ----------------

func _owned_cos_item_ids() -> Array:
	var out: Array = []
	var heroes: Dictionary = data.costume_configs.get("hero_costumes", {})
	for hero_id in heroes.keys():
		for cfg in heroes[hero_id]:
			var cos_id := str((cfg as Dictionary).get("id", ""))
			if cos_id == "":
				continue
			if data.costume_system.is_hero_cos_unlocked(hero_id, cos_id):
				out.append(COS_PREFIX + cos_id)
	return out

func _cos_meta(item_id: String) -> Dictionary:
	var cos_id := item_id.substr(COS_PREFIX.length())
	if _cos_index.is_empty():
		var heroes: Dictionary = data.costume_configs.get("hero_costumes", {})
		for hero_id in heroes.keys():
			for cfg in heroes[hero_id]:
				_cos_index[str((cfg as Dictionary).get("id", ""))] = {
					"hero": hero_id,
					"name": str((cfg as Dictionary).get("name", "")),
					"quality": str((cfg as Dictionary).get("quality", "")),
					"skin": str((cfg as Dictionary).get("skin", "")),
				}
	return _cos_index.get(cos_id, {})

## 服装品质名 -> 品质底页号（素装绿/华服橙/锦衣红/堇书深红，其余蓝）
func _cos_quality_tier(quality_name: String) -> int:
	match quality_name:
		"素装":
			return 2
		"华服":
			return 4
		"锦衣":
			return 5
		"堇书":
			return 6
	return 3
