# FGUI 原件组件索引（自动生成，勿手改）

> **⚠️ 2026-12-01：仅作史料。** FairyGUI 运行时与原件包已删除，下表所有 `assets/fgui/*.fui` 路径都已不存在，`FguiPage.open()` 不可用；现行页面层见 `docs/页面清单.md` 开头的说明与 `ui/kit/parts_kit.gd`。

> 由 `generated/fairygui/**/*.gd`（FairyGUI Godot 代码生成产物）自动提取。**813 个组件 = 原作 UI 已全部拆好、子节点已命名绑定**，页面只需 `FguiPage.open()` 加载原件 + 填数据，不需要重画控件。

| 项 | 值 |
|---|---|
| 生成日期 | 2026-11-04 |
| 组件总数 | 813 |
| 包数 | 11 |
| 被项目代码引用 | 0 个（这就是「总在手搓」的原因） |

## 怎么用（三步）

```gdscript
# 1) 整窗页面：extends FguiPage，只写 _bind()
class_name PatronsInfoPage
extends FguiPage

func _bind() -> void:
	name_txt.find("txt_name").text = _patron["name"]     # 顶部名字
	on("btn_close", _back)                                # 关闭钮
	on("btn_up", _upgrade)                                # 升级钮

# 2) 打开：pkg + 组件名（见下表）
FguiPage.open(c, "Patrons", "Info", self, FguiPage.MODE_PAGE)

# 3) 弹窗：同一个组件，MODE_POPUP 自动套 576×625 弹窗外框
FguiPage.open(c, "Basic", "Common")
```

## 包总览

| 包 | 组件数 | 用途 | .fui |
|---|---|---|---|
| Patrons | 62 | 门客（列表/详情/升级/技能/觉醒/羁绊…） | `assets/fgui/Patrons.fui` |
| Beauty | 1 | 挚友（详情整窗） | `assets/fgui/Beauty.fui` |
| BeautyBook | 1 | 挚友图鉴/美名 | `assets/fgui/BeautyBook.fui` |
| BeautyLooks | 1 | 挚友换装 | `assets/fgui/BeautyLooks.fui` |
| BeautySkill | 10 | 挚友技能 | `assets/fgui/BeautySkill.fui` |
| AnimalsEntry | 34 | 灵兽/珍兽入口 | `assets/fgui/AnimalsEntry.fui` |
| Bag | 2 | 背包整窗 | `assets/fgui/Bag.fui` |
| Items | 53 | 通用道具格/物品展示 | `assets/fgui/Items.fui` |
| Basic | 539 | 基础控件（按钮/标题/页签/弹窗框/列表） | `assets/fgui/Basic.fui` |
| Basic2 | 81 | 基础控件二（说明条/品质/进度条） | `assets/fgui/Basic2.fui` |
| Basic3 | 29 | 基础控件三（门客名条/星级等专用件） | `assets/fgui/Basic3.fui` |

## Patrons（62 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `Acquire` | UI_PatronsAcquire | 9 | bg_icon / effect_ani_1 / effect_ani_2 / icon / icon_anchor_item / img_title / lab_tips / name_item |
| `Animals` | UI_PatronsAnimals | 21 | anchor_item / btn_change / btn_close / btn_next / btn_prev / btn_train / btn_true_form_back / btn_unsnatch |
| `AnimalsAlert` | UI_PatronsAnimalsAlert | 9 | btn_cancel / btn_close / btn_confirm / frame / frame_group / txt_cost / txt_group / txt_tips_1 |
| `AnimalsChange` | UI_PatronsAnimalsChange | 16 | animals_item / btn_close / btn_sort_1 / btn_sort_2 / com_group / frame / frame_group / list_1 |
| `ApprenticeChange` | UI_PatronsApprenticeChange | 8 | btn_close / btn_recruit / frame / frame_group / list / recruit_info_group / txt_cd / txt_tips |
| `ApprenticeContentItem` | UI_PatronsApprenticeContentItem | 10 | patrons_item / skill_list / txt_1 / txt_2 / txt_3 / txt_4 / txt_name / txt_tips |
| `ApprenticeConvertSuccess` | UI_PatronsApprenticeConvertSuccess | 4 | list / list_1 / txt_title_1 / c_1 |
| `ApprenticeSelect` | UI_PatronsApprenticeSelect | 9 | btn_close / btn_recruit / cost_icon / frame / frame_group / list / recruit_info_group / txt_cost |
| `ApprenticeTalent` | UI_PatronsApprenticeTalent | 23 | apprentice_skill_item / btn_close / btn_convert / btn_info / btn_info_1 / frame / frame_group / info_bg_1 |
| `ApprenticeTalentInfoPopup` | UI_PatronsApprenticeTalentInfoPopup | 5 | frame / list / txt_title / txt_title_1 / txt_title_2 |
| `ApprenticeTalentRulePopup` | UI_PatronsApprenticeTalentRulePopup | 14 | frame / list / list_1 / txt_rule_1 / txt_rule_2 / txt_rule_3 / txt_rule_4 / txt_talent_1 |
| `Blood` | UI_PatronsBlood | 15 | bg_icon / btn_touch / close_item / com_group / comm_group / icon / icon_anchor_item / list |
| `Break` | UI_PatronsBreak | 12 | btn_break / btn_close / btn_info / frame / frame_group / list / txt_attr_1 / txt_attr_2 |
| `BreakingDevil` | UI_PatronsBreakingDevil | 12 | bg_icon / btn_next / btn_prev / close_item / com_group / devil_pannel / icon / icon_anchor_item |
| `BreakingDevilSkillItem` | UI_PatronsBreakingDevilSkillItem | 4 | icon / img_effect / star_item / txt_unlock |
| `BreakSuccess` | UI_PatronsBreakSuccess | 7 | frame / frame_group / img_title / img_up / patrons_item / txt_attr / txt_attr_name |
| `BtnToken` | UI_PatronsBtnToken | 5 | ui_icon / img_red_point / img_state_new / spine_node / button |
| `BtnTrueForm` | UI_PatronsBtnTrueForm | 2 | img_red_point / button |
| `Comb` | UI_PatronsComb | 16 | btn_close / btn_info / btn_skill_upgrade / frame / frame_group / icon / img_prop_cost / list |
| `CombPractice` | UI_PatronsCombPractice | 26 | skill_panel / bg_icon / btn_change / btn_close_skill_desc / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_un_select_1 / btn_tab_un_select_2 |
| `CombPracticeChange` | UI_PatronsCombPracticeChange | 18 | arrow_item / bg_attr / btn_confirm / img_attr / info_panel / name_item / occupation_item / relation_item_0 |
| `CombPracticeIntroduce` | UI_PatronsCombPracticeIntroduce | 15 | arrow_item / bg_icon / btn_token / close_item / com_group / comm_group / head_list / icon_anchor_item |
| `CombPracticeSuccess` | UI_PatronsCombPracticeSuccess | 19 | anchor_item / arrow_item / bg_icon / btn_bg_touch / btn_confirm / comm_group / icon_anchor_item / icon_loader |
| `CombSuccess` | UI_PatronsCombSuccess | 12 | arrow_1 / arrow_2 / img_up_1 / img_up_2 / list / txt_a_vaule_1 / txt_a_vaule_2 / txt_attr_name_1 |
| `CricketAlert` | UI_PatronsCricketAlert | 9 | btn_cancel / btn_close / btn_confirm / frame / frame_group / txt_cost / txt_group / txt_tips_1 |
| `CricketChange` | UI_PatronsCricketChange | 17 | btn_close / btn_sort_1 / btn_sort_2 / com_group / cricket_item / frame / frame_group / list_1 |
| `Destiny` | UI_PatronsDestiny | 28 | beauty_group / bg_title / btn_close / btn_got / btn_goto / btn_next / btn_prev / btn_tab_selected_1 |
| `DestinyChoose` | UI_PatronsDestinyChoose | 4 | btn_close / frame / frame_group / list |
| `EnShiChoose` | UI_PatronsEnShiChoose | 13 | btn_bind / btn_close / btn_occupation_0 / btn_occupation_1 / btn_occupation_2 / btn_occupation_3 / btn_occupation_4 / btn_occupation_5 |
| `FishAlert` | UI_PatronsFishAlert | 9 | btn_cancel / btn_close / btn_confirm / frame / frame_group / txt_cost / txt_group / txt_tips_1 |
| `FishChange` | UI_PatronsFishChange | 17 | btn_close / btn_sort_1 / btn_sort_2 / com_group / fish_item / frame / frame_group / list_1 |
| `Identity` | UI_PatronsIdentity | 12 | bg_icon / close_item / com_group / comm_group / icon_1 / icon_1_anchor_item / info_bg / military_rank |
| `Info` | UI_PatronsInfo | 95 | anchor_item / animals_item / bg_animals_name / bg_attr / bg_cost / bg_cricket_name / bg_fish_name / bg_guardian_name |
| `Introduce` | UI_PatronsIntroduce | 60 | apprentice_item_group / apprentice_patrons_list / arrow_item / bg_attr / bg_icon / btn_apprentice_ling_xi / btn_breaking_devil / btn_cook_god |
| `IntroduceSkillItem` | UI_PatronsIntroduceSkillItem | 6 | effect_ani / icon / img_effect / img_new / star_item / txt_tips |
| `JinLan` | UI_PatronsJinLan | 20 | bg_title / btn_add / btn_close / btn_refresh / frame / frame_group / list / mulan |
| `JinLanChoose` | UI_PatronsJinLanChoose | 13 | btn_attack / btn_close / btn_occupation_0 / btn_occupation_1 / btn_occupation_2 / btn_occupation_3 / btn_occupation_4 / btn_occupation_5 |
| `Main` | UI_PatronsMain | 17 | bg_icon / btn_attr_info / btn_filter / btn_myth / btn_occupation_0 / btn_occupation_1 / btn_occupation_2 / btn_occupation_3 |
| `Practice` | UI_PatronsPractice | 23 | bg_icon / btn_apprentice_change / btn_apprentice_talent / btn_blood / btn_en_shi / btn_grace / btn_jin_lan / btn_qi_yue |
| `PracticePreview` | UI_PatronsPracticePreview | 5 | arrow_item / frame / info_panel / txt_desc / txt_name |
| `Promotion` | UI_PatronsPromotion | 25 | arrow_item / bg_icon / btn_next / btn_prev / btn_promotion / btn_skin_info / btn_touch / close_item |
| `PromotionSkinInfo` | UI_PatronsPromotionSkinInfo | 7 | bg_frame / frame / ui_group / list / txt_desc / txt_desc_title / c_1 |
| `PromotionSuccess` | UI_PatronsPromotionSuccess | 20 | anchor_item / bg_icon / btn_bg_touch / comm_group / icon / icon_anchor_item / img_title / img_title_2 |
| `QinHe` | UI_PatronsQinHe | 27 | animals_item / bg_animals_name / bg_title / btn_add / btn_close / btn_refresh / dowframe / frame |
| `QinHeChoose` | UI_PatronsQinHeChoose | 13 | btn_attack / btn_close / btn_occupation_0 / btn_occupation_1 / btn_occupation_2 / btn_occupation_3 / btn_occupation_4 / btn_occupation_5 |
| `Recruit` | UI_PatronsRecruit | 20 | bg_attr / bg_icon / bottom_group / btn_buy / btn_next / btn_patrons / btn_prev / btn_token |
| `Select` | UI_PatronsSelect | 15 | btn_cancel / btn_choose / btn_close / btn_occupation_0 / btn_occupation_1 / btn_occupation_2 / btn_occupation_3 / btn_occupation_4 |
| `SkillItem` | UI_PatronsSkillItem | 5 | effect_ani_1 / effect_ani_2 / icon / img_effect / star_item |
| `Stage` | UI_PatronsStage | 27 | btn_close / btn_next / btn_prev / btn_stage / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_un_select_1 / btn_tab_un_select_2 |
| `StageSuccess` | UI_PatronsStageSuccess | 10 | frame / frame_group / icon / img_arrow / img_title / img_up / patrons_item / txt_attr_1 |
| `StudyDownAni3` | UI_PatronsStudyDownAni3 | 0 | — |
| `Talent` | UI_PatronsTalent | 4 | btn_stage / frame / list / txt_tips |
| `TeachSkill` | UI_PatronsTeachSkill | 35 | btn_close / btn_info / btn_left / btn_look / btn_right / btn_ten_upgrade / btn_toggle_1 / btn_toggle_2 |
| `TeachSkillUnlock` | UI_PatronsTeachSkillUnlock | 9 | frame / frame_group / img_arrow / img_title / skill_item / teach_title_1 / teach_title_2 / txt_new |
| `TeachTitlePreview` | UI_PatronsTeachTitlePreview | 2 | frame / list |
| `Token` | UI_PatronsToken | 51 | bottom_group / btn_apprentice_ttbl / btn_close / btn_copy / btn_follower_qxgy / btn_info / btn_info_1 / btn_ten_toggle |
| `TrueForm` | UI_PatronsTrueForm | 21 | btn_close / btn_tab_1 / btn_tab_2 / head_1 / head_2 / head_3 / list_2 / name_item |
| `TrueFormPromotionSuccess` | UI_PatronsTrueFormPromotionSuccess | 15 | bg_icon / btn_bg_touch / effect_ani_1 / effect_ani_2 / img_title / list / name_item / skill_group |
| `TTBLEffectPopup` | UI_PatronsTtblEffectPopup | 8 | bg_1 / title_2 / txt_cur_add / txt_cur_tips / txt_desc / txt_get_add / txt_get_tips / txt_no_bind |
| `UpgradeSuccess` | UI_PatronsUpgradeSuccess | 7 | frame / frame_group / img_title / img_up / patrons_item / txt_attr / txt_attr_name |
| `Visit` | UI_PatronsVisit | 14 | bg_icon / btn_filter / btn_occupation_0 / btn_occupation_1 / btn_occupation_2 / btn_occupation_3 / btn_occupation_4 / btn_occupation_5 |
| `ZhenHuanTalent` | UI_PatronsZhenHuanTalent | 6 | frame / icon / img_line / txt_desc / txt_name / txt_tips |

## Beauty（1 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `Info` | UI_BeautyInfo | 40 | toggle_root / toggle_root_2 / bg_icon / bottom_com_group / btn_info / btn_looks / btn_next / btn_patronize |

## BeautyBook（1 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `Book` | UI_BeautyBookBook | 3 | bg_icon / close_item / list |

## BeautyLooks（1 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `Main` | UI_BeautyLooksMain | 6 | btn_close / btn_next / btn_prev / frame / skill_item_1 / skill_item_2 |

## BeautySkill（10 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `AutoUpgrade` | UI_BeautySkillAutoUpgrade | 24 | bg_info_1 / bg_info_2 / bg_info_3 / btn_add_1 / btn_all_upgrade_toggle / btn_all_upgrade_toggle_2 / btn_close / btn_info |
| `AutoUpgradeResult` | UI_BeautySkillAutoUpgradeResult | 11 | bg_info_1 / bg_info_2 / btn_close / icon / txt_close / txt_silver / txt_silver_cost / txt_stone |
| `Destiny` | UI_BeautySkillDestiny | 12 | beauty_name / btn_close / btn_go / btn_introduce / frame / frame_group / info_bg_4 / list_1 |
| `PatronCardCom` | UI_BeautySkillPatronCardCom | 3 | card / button / has |
| `Patrons` | UI_BeautySkillPatrons | 1 | frame |
| `PatronSelectView` | UI_BeautySkillPatronSelectView | 14 | btn_close / btn_confirm / btn_occupation_0 / btn_occupation_1 / btn_occupation_2 / btn_occupation_3 / btn_occupation_4 / btn_occupation_5 |
| `SelectTipView` | UI_BeautySkillSelectTipView | 8 | btn_close / cancel_btn / frame / ok_btn / tip_1 / tip_2 / tip_3 / c_1 |
| `Skill` | UI_BeautySkillSkill | 44 | beauty_name / btn_close / btn_info / btn_next / btn_prev / btn_select_small_1 / btn_select_small_2 / btn_select_small_3 |
| `SkillPatronItem` | UI_BeautySkillSkillPatronItem | 14 | bg_item / effect_ani / effect_ani_1 / effect_ani_2 / flower_frame / icon_item / img_add / img_cost |
| `SkillPatronItemSelf` | UI_BeautySkillSkillPatronItemSelf | 10 | bg_item / effect_ani / effect_ani_1 / effect_ani_2 / icon_item / img_cost / img_guess / img_mask |

## AnimalsEntry（34 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `Acquire` | UI_AnimalsEntryAcquire | 9 | bg_icon / effect_ani_1 / effect_ani_2 / icon / icon_anchor_item / img_title / lab_tips / name_item |
| `AnimalsHeadBgItem` | UI_AnimalsEntryAnimalsHeadBgItem | 1 | c_1 |
| `AnimalsItem` | UI_AnimalsEntryAnimalsItem | 21 | bg_item / card_load / down_effect_ani_1 / down_effect_ani_2 / icon / img_cover / img_lock / img_selected |
| `AnimalsItem2` | UI_AnimalsEntryAnimalsItem2 | 19 | bg_item / down_effect_ani_1 / down_effect_ani_2 / icon / kr_name_1 / kr_name_2 / kr_name_group / level_bg_item |
| `AutoRecycle` | UI_AnimalsEntryAutoRecycle | 7 | btn_close / btn_confirm / btn_switch / frame / frame_group / list / txt_tips |
| `AutoUpgrade` | UI_AnimalsEntryAutoUpgrade | 22 | bg_info_1 / bg_info_2 / bg_info_3 / btn_add_1 / btn_all_upgrade_toggle / btn_close / btn_info / btn_start |
| `AutoUpgradeResult` | UI_AnimalsEntryAutoUpgradeResult | 11 | bg_info_1 / bg_info_2 / btn_close / icon / txt_close / txt_silver / txt_silver_cost / txt_stone |
| `BgItem` | UI_AnimalsEntryBgItem | 0 | — |
| `BgItem` | UI_AnimalsEntryBgItemMtar53c | 0 | — |
| `Book` | UI_AnimalsEntryBook | 28 | anchor_item / bg_icon / bg_myth_hole_icon / bottom_com_group / btn_comb / btn_got / btn_info / btn_next |
| `Break` | UI_AnimalsEntryBreak | 10 | animals_item / btn_break / btn_close / frame / frame_group / icon / txt_attr_1 / txt_attr_2 |
| `BreakSuccess` | UI_AnimalsEntryBreakSuccess | 5 | animals_item / frame_group / img_arrow / txt_attr / txt_name |
| `BtnComb` | UI_AnimalsEntryBtnComb | 1 | button |
| `ChangePasswordConfirm` | UI_AnimalsEntryChangePasswordConfirm | 13 | bg_title / btn_cancel / btn_close / btn_confirm / frame / frame_group / txt_confirm_password / txt_input_confirm |
| `CreatePasswordConfirm` | UI_AnimalsEntryCreatePasswordConfirm | 7 | btn_close / btn_confirm / frame / frame_group / txt_confirm / txt_input_confirm / txt_tips |
| `Encryption` | UI_AnimalsEntryEncryption | 13 | btn_change / btn_close / btn_filter / btn_lock / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_un_select_1 / btn_tab_un_select_2 |
| `HideGetAnimalAni` | UI_AnimalsEntryHideGetAnimalAni | 6 | btn_close / btn_confirm / frame / frame_group / list / txt_tips |
| `Info` | UI_AnimalsEntryInfo | 50 | anchor_item / bg_cost / bg_icon / bg_myth_hole_icon / bg_patrons_name / bind_myth_item / bottom_com_group / btn_bone |
| `InputPasswordConfirm` | UI_AnimalsEntryInputPasswordConfirm | 7 | btn_close / btn_confirm / btn_relieve / frame / frame_group / txt_confirm / txt_input |
| `Main` | UI_AnimalsEntryMain | 7 | bg_icon / btn_animal_king / btn_book / btn_filter / btn_recycle / close_item / list |
| `ModifyAlert` | UI_AnimalsEntryModifyAlert | 9 | btn_cancel / btn_close / btn_confirm / btn_toggle / frame / frame_group / toggle / txt_tips |
| `ModifyConfirm` | UI_AnimalsEntryModifyConfirm | 6 | btn_cancel / btn_close / btn_confirm / frame / frame_group / txt_tips |
| `ModifyWarn` | UI_AnimalsEntryModifyWarn | 6 | btn_cancel / btn_close / btn_confirm / frame / frame_group / txt_tips |
| `Recycle` | UI_AnimalsEntryRecycle | 15 | btn_auto_setting / btn_close / btn_confirm / btn_filter / btn_protect / btn_relieve / btn_toggle / btn_toggle_2 |
| `RecycleAlert` | UI_AnimalsEntryRecycleAlert | 6 | btn_cancel / btn_close / btn_confirm / frame / frame_group / txt_tips |
| `RecycleConfirm` | UI_AnimalsEntryRecycleConfirm | 7 | btn_cancel / btn_close / btn_confirm / frame / frame_group / list / txt_tips |
| `RelieveConfirm` | UI_AnimalsEntryRelieveConfirm | 6 | btn_cancel / btn_close / btn_confirm / frame / frame_group / txt_tips |
| `SelectWuShuang` | UI_AnimalsEntrySelectWuShuang | 6 | btn_close / btn_confirm / frame / frame_group / list / txt_tips |
| `SkillItem` | UI_AnimalsEntrySkillItem | 8 | bg_attr / img_effect / img_red_point / max_effect_ani / myth_hole_max_level_node / txt_attr / c_1 / is_myth |
| `SkillItemSmall` | UI_AnimalsEntrySkillItemSmall | 5 | bg_attr / bg_skill / txt_attr / c_1 / is_myth |
| `Study` | UI_AnimalsEntryStudy | 17 | animals_item_1 / animals_item_2 / btn_close / btn_study / btn_toggle_1 / btn_toggle_2 / frame / frame_group |
| `StudySuccess` | UI_AnimalsEntryStudySuccess | 3 | animals_item / frame_group / skill_item |
| `TrueFormSkillInfoPopup` | UI_AnimalsEntryTrueFormSkillInfoPopup | 5 | frame / txt_lv / txt_lv_max / txt_skill_add / txt_tip |
| `Visit` | UI_AnimalsEntryVisit | 4 | bg_icon / btn_filter / close_item / list |

## Bag（2 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `BoxSummary` | UI_BagBoxSummary | 4 | btn_close / frame / frame_group / list |
| `Main` | UI_BagMain | 16 | bg_icon / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 / btn_tab_un_select_1 / btn_tab_un_select_2 / btn_tab_un_select_3 / close_item |

## Items（53 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `AnimalsItem` | UI_ItemsAnimalsItem | 2 | bg_item / icon |
| `AnniversaryGiftItem` | UI_ItemsAnniversaryGiftItem | 6 | img_mask / item / item_choose / c_1 / c_2 / t_0 |
| `BagItem1` | UI_ItemsBagItem1 | 6 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / txt_count |
| `BagItem1_2` | UI_ItemsBagItem12 | 6 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / txt_count |
| `BagItem1_3` | UI_ItemsBagItem13 | 8 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / img_mask / txt_count |
| `BagItem1_select` | UI_ItemsBagItem1Select | 7 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / txt_count / c_1 |
| `BagItem2` | UI_ItemsBagItem2 | 5 | bg_count / bg_item / effect_ani / icon / txt_count |
| `BagItem2_1` | UI_ItemsBagItem21 | 6 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / txt_count |
| `BagItem3` | UI_ItemsBagItem3 | 8 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / img_mask / txt_count |
| `BagItem3_1` | UI_ItemsBagItem31 | 7 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / txt_count |
| `BagItem3_2` | UI_ItemsBagItem32 | 9 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / img_mask / txt_count |
| `BagItem3_3` | UI_ItemsBagItem33 | 11 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / img_mask / img_must |
| `BagItem4` | UI_ItemsBagItem4 | 7 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / txt_count |
| `BagItem4_1` | UI_ItemsBagItem41 | 9 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / img_mask / txt_count |
| `BagItem4_2` | UI_ItemsBagItem42 | 7 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / txt_count |
| `BagItem5` | UI_ItemsBagItem5 | 10 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / img_mask / img_mask_2 |
| `BagItemPlus` | UI_ItemsBagItemPlus | 6 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / txt_count |
| `BagMainItem` | UI_ItemsBagMainItem | 7 | bg_count / bg_item / effect_ani / icon / img_limited_time / img_red_point / txt_count |
| `BagMainItem1` | UI_ItemsBagMainItem1 | 5 | bg_count / bg_item / effect_ani / icon / img_red_point |
| `BagMainItem2` | UI_ItemsBagMainItem2 | 1 | txt_count |
| `ChooseBagItem` | UI_ItemsChooseBagItem | 4 | bag_item / btn_change / img_got / c_1 |
| `ChooseBagItem1` | UI_ItemsChooseBagItem1 | 3 | bag_item / btn_change / c_1 |
| `ChooseBagItem2` | UI_ItemsChooseBagItem2 | 3 | bag_item / btn_change / c_1 |
| `ChooseBagItem3` | UI_ItemsChooseBagItem3 | 3 | bag_item / btn_change / c_1 |
| `ChooseBagItem4` | UI_ItemsChooseBagItem4 | 3 | bag_item / btn_change / c_1 |
| `ChooseBagItem5` | UI_ItemsChooseBagItem5 | 2 | bag_item / c_1 |
| `ChooseBagItem5_1` | UI_ItemsChooseBagItem51 | 3 | bag_item / btn_change / c_1 |
| `cookBoyBagItem` | UI_ItemsCookBoyBagItem | 8 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_got / txt_count / t_0 |
| `cookBoyItem` | UI_ItemsCookBoyItem | 3 | img_mask / item / t_0 |
| `CricketItem` | UI_ItemsCricketItem | 2 | bg_item / icon |
| `CurioBagItem` | UI_ItemsCurioBagItem | 12 | bg_count / bg_item / effect_ani / effect_ani_2 / icon / img_full / img_new / progress |
| `FishItem` | UI_ItemsFishItem | 7 | bg_count / bg_item / icon / img_reduce / img_reduce_touch / txt_count / c_1 |
| `GoodsBgItem` | UI_ItemsGoodsBgItem | 1 | c_1 |
| `GoodsShowItem1` | UI_ItemsGoodsShowItem1 | 3 | bg_item / effect_ani / icon |
| `GoodsShowItem1_select` | UI_ItemsGoodsShowItem1Select | 5 | bg_item / effect_ani / icon / img_mask / c_1 |
| `GoodsShowItem2` | UI_ItemsGoodsShowItem2 | 3 | bg_item / effect_ani / icon |
| `GoodsShowItem3` | UI_ItemsGoodsShowItem3 | 4 | bg_item / effect_ani / effect_ani_2 / icon |
| `GoodsShowItem4` | UI_ItemsGoodsShowItem4 | 4 | bg_item / effect_ani / icon / img_got |
| `GoodsShowItem5` | UI_ItemsGoodsShowItem5 | 6 | bg_item / effect_ani / icon / img_got / img_red_point / t_0 |
| `kowloonItem` | UI_ItemsKowloonItem | 6 | bg_count / bg_item / effect_ani / icon / img_got / txt_count |
| `RateGoodsItem` | UI_ItemsRateGoodsItem | 2 | item / rate |
| `Select` | UI_ItemsSelect | 10 | btn_close / btn_toggle / btn_use / frame / list / select_1 / select_img / txt_info |
| `Select1` | UI_ItemsSelect1 | 8 | btn_close / btn_item_1 / btn_item_2 / btn_use / list / txt_desc / txt_desc_1 / c_1 |
| `SmallBagItem` | UI_ItemsSmallBagItem | 7 | bg_count / bg_item / effect_ani / icon / img_got / img_mask / txt_count |
| `SpecialBagItem1` | UI_ItemsSpecialBagItem1 | 5 | bg_count / bg_item / effect_ani / icon / txt_count |
| `SpecialBagItem2` | UI_ItemsSpecialBagItem2 | 6 | bg_count / bg_item / effect_ani / icon / img_got / txt_count |
| `SpecialBagItem3` | UI_ItemsSpecialBagItem3 | 6 | bg_count / bg_item / effect_ani / icon / img_got / txt_count |
| `SpecialBagItem4` | UI_ItemsSpecialBagItem4 | 6 | bg_count / bg_item / effect_ani / icon / img_got / txt_count |
| `TombBagItem` | UI_ItemsTombBagItem | 6 | bg_count / bg_item / effect_ani / icon / txt_count / c_1 |
| `warOrderItem` | UI_ItemsWarOrderItem | 6 | bg_count / bg_item / icon / txt_count / c_1 / t_0 |
| `warOrderSmallItem` | UI_ItemsWarOrderSmallItem | 6 | bg_count / bg_item / icon / txt_count / c_1 / t_0 |
| `WineryItem` | UI_ItemsWineryItem | 6 | bg_count / bg_item / effect_ani / icon / txt_count / c_1 |
| `WineryItem1` | UI_ItemsWineryItem1 | 7 | bg_count / bg_item / effect_ani / icon / img_got / txt_count / c_1 |

## Basic（539 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `ActivityEntranceTime` | UI_BasicActivityEntranceTime | 1 | txt |
| `ActivityInformView` | UI_BasicActivityInformView | 3 | anim / hide / show |
| `AdvertiseDialogItem` | UI_BasicAdvertiseDialogItem | 3 | txt_desc / word_bg / t_0 |
| `AnchorItem` | UI_BasicAnchorItem | 0 | — |
| `AnchorItem1` | UI_BasicAnchorItem1 | 0 | — |
| `AnimalsHeadBgItem` | UI_BasicAnimalsHeadBgItem | 2 | c_1 / c_2 |
| `AnimalsLevelBgItem` | UI_BasicAnimalsLevelBgItem | 1 | c_1 |
| `AnniversaryWishItem` | UI_BasicAnniversaryWishItem | 1 | t_0 |
| `AnniversaryWishWidgetItem` | UI_BasicAnniversaryWishWidgetItem | 5 | txt_1 / txt_2 / txt_3 / t_0 / t_1 |
| `AntiqueNewChatItem` | UI_BasicAntiqueNewChatItem | 28 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |
| `AntiqueSkillAni` | UI_BasicAntiqueSkillAni | 7 | effect_ani / icon / txt_count / t_0 / t_1 / t_2 / t_3 |
| `AreaActivityChatFullItemLeft` | UI_BasicAreaActivityChatFullItemLeft | 4 | base / img_pos / txt_area_name / c_1 |
| `AreaActivityChatFullItemRight` | UI_BasicAreaActivityChatFullItemRight | 4 | base / img_pos / txt_area_name / c_1 |
| `assistantShap` | UI_BasicAssistantShap | 3 | btn_birthday / skeleton_container / taunt_item |
| `BanquetChatFullItemLeft` | UI_BasicBanquetChatFullItemLeft | 3 | base / content / c_1 |
| `BanquetChatFullItemRight` | UI_BasicBanquetChatFullItemRight | 3 | base / content / c_1 |
| `BanquetChatItem` | UI_BasicBanquetChatItem | 6 | btn_touch_banquet / img_banquet_finish / txt_banquet_content / txt_banquet_go / txt_banquet_name / txt_banquet_tips |
| `BanquetJoinAni` | UI_BasicBanquetJoinAni | 3 | item / t_0 / t_1 |
| `BanquetJoinItem` | UI_BasicBanquetJoinItem | 5 | txt_1 / txt_2 / txt_name / txt_value / t_0 |
| `BattleRoleItem` | UI_BasicBattleRoleItem | 2 | icon / role_item |
| `beautyEffectItem` | UI_BasicBeautyEffectItem | 1 | item |
| `BeautyEscortItem` | UI_BasicBeautyEscortItem | 4 | bg_item / guitar_icon / icon_item / txt_attr |
| `BeautyExpWidget` | UI_BasicBeautyExpWidget | 2 | icon / txt_count |
| `BeautyFundChatFullItemLeft` | UI_BasicBeautyFundChatFullItemLeft | 3 | base / content / c_1 |
| `BeautyFundChatFullItemRight` | UI_BasicBeautyFundChatFullItemRight | 3 | base / content / c_1 |
| `BeautyFundChatItem` | UI_BasicBeautyFundChatItem | 3 | btn_touch / txt_go / txt_tips |
| `BeautyGlamourAddAni` | UI_BasicBeautyGlamourAddAni | 2 | txt_count / t_0 |
| `BeautyHigherFundChatFullItemLeft` | UI_BasicBeautyHigherFundChatFullItemLeft | 3 | base / content / c_1 |
| `BeautyHigherFundChatFullItemRight` | UI_BasicBeautyHigherFundChatFullItemRight | 3 | base / content / c_1 |
| `BeautyHigherFundChatItem` | UI_BasicBeautyHigherFundChatItem | 3 | btn_touch / txt_go / txt_tips |
| `BeautyIntimacyAddAni` | UI_BasicBeautyIntimacyAddAni | 2 | txt_count / t_0 |
| `BeautyIntimacyItem` | UI_BasicBeautyIntimacyItem | 4 | bg_item / icon_item / txt_attr / c_1 |
| `BiaojuInformItem` | UI_BasicBiaojuInformItem | 10 | ab_v / ab_v_tip / go_to / loader / qu_icon / res_icon / title / ab_status |
| `BtnAchieve` | UI_BasicBtnAchieve | 2 | img_red_point / button |
| `BtnActivity` | UI_BasicBtnActivity | 6 | effect / effect_bg / ui_icon / img_red_point / loading_item / button |
| `BtnAdd` | UI_BasicBtnAdd | 1 | button |
| `BtnAlpha` | UI_BasicBtnAlpha | 1 | button |
| `btnBeautySkinPre` | UI_BasicBtnBeautySkinPre | 1 | button |
| `btnBig1` | UI_BasicBtnBig1 | 3 | img_consume / txt_consume / button |
| `BtnBig1` | UI_BasicBtnBig1Amlh10x | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnBig2` | UI_BasicBtnBig2 | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnBig3` | UI_BasicBtnBig3 | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnBlack` | UI_BasicBtnBlack | 3 | img_red_point / ui_title / button |
| `BtnBlack` | UI_BasicBtnBlackCfz51Wv | 2 | cover / button |
| `BtnBuy1` | UI_BasicBtnBuy1 | 2 | coin / ui_title |
| `BtnBuy2` | UI_BasicBtnBuy2 | 1 | ui_title |
| `BtnCashGift` | UI_BasicBtnCashGift | 1 | txt_time |
| `btnCenter` | UI_BasicBtnCenter | 2 | txt_consume / button |
| `BtnChannelSelected` | UI_BasicBtnChannelSelected | 2 | ui_title / button |
| `BtnChannelUnSelect` | UI_BasicBtnChannelUnSelect | 2 | ui_title / button |
| `BtnChatClose` | UI_BasicBtnChatClose | 1 | button |
| `BtnClose1` | UI_BasicBtnClose1 | 2 | effect_ani / button |
| `BtnClose2` | UI_BasicBtnClose2 | 1 | button |
| `BtnClose3` | UI_BasicBtnClose3 | 1 | button |
| `BtnCoinAdd` | UI_BasicBtnCoinAdd | 1 | button |
| `BtnCollection` | UI_BasicBtnCollection | 4 | effect_ani / img_collection / img_red_point / button |
| `BtnComb` | UI_BasicBtnComb | 3 | effect_ani / img_red_point / button |
| `BtnCommonActivity` | UI_BasicBtnCommonActivity | 6 | effect_ani / ui_icon / img_red_point / loading_item / txt_activity_id / button |
| `BtnCost1` | UI_BasicBtnCost1 | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnCost2` | UI_BasicBtnCost2 | 3 | btn_cover / ui_title / button |
| `BtnCost3` | UI_BasicBtnCost3 | 4 | btn_cover / ui_icon / ui_title / button |
| `BtnCost4` | UI_BasicBtnCost4 | 4 | btn_cover / ui_icon / ui_title / button |
| `BtnCost5` | UI_BasicBtnCost5 | 1 | ui_title |
| `btnFetters` | UI_BasicBtnFetters | 1 | button |
| `BtnGetWay11` | UI_BasicBtnGetWay11 | 1 | button |
| `BtnGetWayNew` | UI_BasicBtnGetWayNew | 2 | ui_icon / button |
| `BtnGoodIdea` | UI_BasicBtnGoodIdea | 2 | img_red_point / button |
| `BtnGot` | UI_BasicBtnGot | 1 | button |
| `BtnHelp` | UI_BasicBtnHelp | 1 | button |
| `BtnHuge1` | UI_BasicBtnHuge1 | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnHunt` | UI_BasicBtnHunt | 3 | effect_ani / img_red_point / button |
| `BtnInfo` | UI_BasicBtnInfo | 1 | button |
| `BtnInfo1` | UI_BasicBtnInfo1 | 1 | button |
| `BtnInfoScale` | UI_BasicBtnInfoScale | 1 | button |
| `BtnInfoScale1` | UI_BasicBtnInfoScale1 | 1 | button |
| `btnLeft` | UI_BasicBtnLeft | 2 | img_red_point / button |
| `btnLeft_s` | UI_BasicBtnLeftS | 2 | img_red_point / button |
| `btnMiddle1` | UI_BasicBtnMiddle1Nmahn20 | 3 | img_consume / txt_consume / button |
| `BtnMiddle1` | UI_BasicBtnMiddle1 | 4 | btn_cover / img_red_point / ui_title / button |
| `btnMiddle2` | UI_BasicBtnMiddle2Gk0Ko4f | 3 | img_consume / txt_consume / button |
| `BtnMiddle2` | UI_BasicBtnMiddle2 | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnMiddle3` | UI_BasicBtnMiddle3 | 4 | btn_cover / img_red_point / ui_title / button |
| `btnNextBanquet` | UI_BasicBtnNextBanquet | 1 | button |
| `BtnOccupation0` | UI_BasicBtnOccupation0 | 5 | img_red_point / num_group / numbg / txt_num / button |
| `BtnOccupation1` | UI_BasicBtnOccupation1 | 5 | img_red_point / num_group / numbg / txt_num / button |
| `BtnOccupation2` | UI_BasicBtnOccupation2 | 5 | img_red_point / num_group / numbg / txt_num / button |
| `BtnOccupation3` | UI_BasicBtnOccupation3 | 5 | img_red_point / num_group / numbg / txt_num / button |
| `BtnOccupation4` | UI_BasicBtnOccupation4 | 5 | img_red_point / num_group / numbg / txt_num / button |
| `BtnOccupation5` | UI_BasicBtnOccupation5 | 5 | img_red_point / num_group / numbg / txt_num / button |
| `btnPatronSkinPre` | UI_BasicBtnPatronSkinPre | 1 | button |
| `BtnRandom` | UI_BasicBtnRandom | 1 | button |
| `BtnRank` | UI_BasicBtnRank | 1 | button |
| `BtnReturn` | UI_BasicBtnReturn | 1 | button |
| `BtnRichtxt` | UI_BasicBtnRichtxt | 3 | btn_cover / ui_title / button |
| `BtnRichtxt2` | UI_BasicBtnRichtxt2 | 5 | btn_cover / loader / num / ui_title / button |
| `btnRight` | UI_BasicBtnRight | 2 | img_red_point / button |
| `btnRight_s` | UI_BasicBtnRightS | 2 | img_red_point / button |
| `BtnSearch` | UI_BasicBtnSearch | 1 | button |
| `BtnShow` | UI_BasicBtnShow | 1 | button |
| `btnSkip` | UI_BasicBtnSkip | 1 | button |
| `btnSkipPlot` | UI_BasicBtnSkipPlot | 1 | button |
| `BtnSmall1` | UI_BasicBtnSmall1 | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnSmall2` | UI_BasicBtnSmall2 | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnSmall3` | UI_BasicBtnSmall3 | 4 | btn_cover / img_red_point / ui_title / button |
| `BtnStrong` | UI_BasicBtnStrong | 2 | img_red_point / button |
| `BtnSub` | UI_BasicBtnSub | 1 | button |
| `BtnTab4` | UI_BasicBtnTab4 | 3 | ui_icon / img_red_point / ui_title |
| `BtnTabSelected1` | UI_BasicBtnTabSelected1 | 3 | img_red_point / ui_title / button |
| `BtnTabSelected1_1` | UI_BasicBtnTabSelected11 | 4 | img_red_point / ui_title / button / c_select |
| `BtnTabSelected2` | UI_BasicBtnTabSelected2 | 2 | ui_title / button |
| `BtnTabSelected3` | UI_BasicBtnTabSelected3 | 2 | ui_title / button |
| `BtnTabSelected4` | UI_BasicBtnTabSelected4 | 2 | ui_title / button |
| `BtnTabSelected4_1` | UI_BasicBtnTabSelected41 | 2 | ui_title / c_1 |
| `BtnTabSelected5` | UI_BasicBtnTabSelected5 | 2 | ui_title / button |
| `BtnTabSelected6_SingeSelect` | UI_BasicBtnTabSelected6SingeSelect | 3 | red_dot / ui_title / button |
| `BtnTabSelected6SingeSelect` | UI_BasicBtnTabSelected6SingeSelectQ54d7Pxztv | 3 | img_red_point / ui_title / button |
| `BtnTabUnselect1` | UI_BasicBtnTabUnselect1 | 3 | img_red_point / ui_title / button |
| `BtnTabUnselect2` | UI_BasicBtnTabUnselect2 | 2 | ui_title / button |
| `BtnTabUnselect3` | UI_BasicBtnTabUnselect3 | 2 | ui_title / button |
| `BtnTabUnselect4` | UI_BasicBtnTabUnselect4 | 3 | img_red_point / ui_title / button |
| `BtnTabUnselect5` | UI_BasicBtnTabUnselect5 | 3 | img_red_point / ui_title / button |
| `btnTask` | UI_BasicBtnTask | 2 | img_red_point / button |
| `BtnToggle` | UI_BasicBtnToggle | 1 | button |
| `BtnToggleAlpha` | UI_BasicBtnToggleAlpha | 1 | button |
| `BtnToggleBlack` | UI_BasicBtnToggleBlack | 1 | button |
| `BtnToggleBlackExt` | UI_BasicBtnToggleBlackExt | 1 | button |
| `BtnToggleBlackTitle` | UI_BasicBtnToggleBlackTitle | 2 | ui_title / button |
| `btnTreasuresPreview` | UI_BasicBtnTreasuresPreview | 2 | eff_ani / img_red_point |
| `Build` | UI_BasicBuild | 1 | touch |
| `BuildContainer` | UI_BasicBuildContainer | 207 | ad_item / businessman_item / ui_mask / trade_item / young_and_dangerous_item / ani_container / antique_item / antique_spine_item |
| `BuildInfoItem` | UI_BasicBuildInfoItem | 2 | txt_attr / txt_name |
| `buildOccupationItem` | UI_BasicBuildOccupationItem | 1 | c_1 |
| `BusinessChatFullItemLeft` | UI_BasicBusinessChatFullItemLeft | 3 | base / content / c_1 |
| `BusinessChatFullItemRight` | UI_BasicBusinessChatFullItemRight | 3 | base / content / c_1 |
| `BusinessChatItem` | UI_BasicBusinessChatItem | 4 | btn_touch_business / business_npc_icon / txt_business_go / txt_business_tips |
| `CashCouponTips` | UI_BasicCashCouponTips | 2 | txt_num / txt_tips_1 |
| `CatMonsterAni` | UI_BasicCatMonsterAni | 2 | txt_count / t_0 |
| `ChatBiaojuInformItem` | UI_BasicChatBiaojuInformItem | 3 | base / content / has_message |
| `ChatComTroopItem` | UI_BasicChatComTroopItem | 10 | other_chat_loader / left / right / system_content_group / time_group / txt_system_content / txt_time / chat_dir |
| `ChatFullItemLeft` | UI_BasicChatFullItemLeft | 1 | base |
| `ChatFullItemRight` | UI_BasicChatFullItemRight | 1 | base |
| `ChatFullItemSystem` | UI_BasicChatFullItemSystem | 1 | base |
| `ChatItem` | UI_BasicChatItem | 44 | bg_chat_1 / bg_chat_2 / bg_identity_1 / bg_identity_2 / bg_translation / box_icon_1 / box_icon_2 / btn_translation |
| `ChatItemBase` | UI_BasicChatItemBase | 44 | bg_chat_1 / bg_chat_2 / bg_identity_1 / bg_identity_2 / bg_translation / box_icon_1 / box_icon_2 / btn_translation |
| `ChatItemBaseLeft` | UI_BasicChatItemBaseLeft | 34 | bg_identity / box_icon / btn_translation / chat_bg_item / chat_title / chu_han_flag / expression_item / flag_item |
| `ChatItemBaseRight` | UI_BasicChatItemBaseRight | 27 | bg_identity / box_icon / chat_bg_item / chat_title / chu_han_flag / expression_item / flag_item / honer_icon |
| `ChatItemBaseSystem` | UI_BasicChatItemBaseSystem | 6 | system_content_group / time_group / txt_system_content / txt_system_title / txt_time / c_2 |
| `ChatMiniItem` | UI_BasicChatMiniItem | 6 | bg_channel / bg_chat_mini / img_chat_bubble / txt_channel / txt_chat_content / txt_chat_name |
| `ChatPanel` | UI_BasicChatPanel | 35 | btn_close / btn_expression / btn_recruit / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 / btn_tab_selected_4 |
| `chatTitle` | UI_BasicChatTitle | 5 | icon / img_kowloon / img_tomb / spine_container / c_1 |
| `ChildItem` | UI_BasicChildItem | 2 | bg_item / icon_item |
| `ChildItem` | UI_BasicChildItemQehmh2k | 2 | bg_item / icon_item |
| `ChildrenChatFullItemLeft` | UI_BasicChildrenChatFullItemLeft | 3 | base / content / c_1 |
| `ChildrenChatFullItemRight` | UI_BasicChildrenChatFullItemRight | 3 | base / content / c_1 |
| `ChildrenChatItem` | UI_BasicChildrenChatItem | 9 | btn_touch_children / child_item / occupation_item / txt_children_earn_speed / txt_children_name / txt_children_rank / txt_children_tips / txt_children_title |
| `ChildrenEarnSpeedAddAni` | UI_BasicChildrenEarnSpeedAddAni | 2 | txt_count / t_0 |
| `ChuangDangBtnAnim` | UI_BasicChuangDangBtnAnim | 3 | img / img_pass_road / movie_clip |
| `ChuHanChatFullItemLeft` | UI_BasicChuHanChatFullItemLeft | 2 | base / content |
| `ChuHanChatFullItemRight` | UI_BasicChuHanChatFullItemRight | 2 | base / content |
| `ChuHanChatItem` | UI_BasicChuHanChatItem | 6 | base_icon / btn_touch / city_item / txt_go / txt_tips / c_1 |
| `ChuHanChatItem` | UI_BasicChuHanChatItemQma0Pxzq1 | 29 | bg_chat_mini / btn_arrow / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 |
| `ClassificationItem` | UI_BasicClassificationItem | 1 | c_1 |
| `ClassificationSmallItem` | UI_BasicClassificationSmallItem | 1 | c_1 |
| `ClickGuideAni` | UI_BasicClickGuideAni | 3 | hit_area / t_0 / t_1 |
| `ClinicBuildUnlockItem` | UI_BasicClinicBuildUnlockItem | 3 | effect_2 / effect_container / hit_area |
| `CoinItem` | UI_BasicCoinItem | 1 | c_1 |
| `ComboBox1` | UI_BasicComboBox1 | 2 | title / button |
| `ComboBox2` | UI_BasicComboBox2 | 2 | title / button |
| `ComboBox3` | UI_BasicComboBox3 | 2 | title / button |
| `ComboBox4` | UI_BasicComboBox4 | 2 | title / button |
| `ComboBox5` | UI_BasicComboBox5 | 2 | title / button |
| `ComboBox6` | UI_BasicComboBox6 | 2 | title / button |
| `ComboBox7` | UI_BasicComboBox7 | 2 | title / button |
| `CommonAreaActivityChatItem` | UI_BasicCommonAreaActivityChatItem | 27 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_pos / btn_send / btn_tab_selected_1 / btn_tab_selected_2 |
| `CommonChatItem1` | UI_BasicCommonChatItem1 | 7 | bg_identity_3 / honer_item_3 / icon_item_3 / txt_identity_3 / txt_name_3 / txt_server_3 / vip_item_3 |
| `CommonChatItem2` | UI_BasicCommonChatItem2 | 7 | bg_identity_4 / honer_item_4 / icon_item_4 / txt_identity_4 / txt_name_4 / txt_server_4 / vip_item_4 |
| `CommonCloseItem1` | UI_BasicCommonCloseItem1 | 3 | btn_close / txt_title / t_0 |
| `CommonCloseItem2` | UI_BasicCommonCloseItem2 | 4 | btn_close / btn_help / txt_title / t_0 |
| `CommonCloseItem3` | UI_BasicCommonCloseItem3 | 4 | btn_close / btn_help / txt_title / t_0 |
| `CommonGuide` | UI_BasicCommonGuide | 17 | btn_skip / btn_touch / dialog_panel / finger_cover_group / finger_item / group_dialog_2 / img_cover_1 / img_cover_2 |
| `commonSpineItem` | UI_BasicCommonSpineItem | 0 | — |
| `CricketFundChatFullItemLeft` | UI_BasicCricketFundChatFullItemLeft | 3 | base / content / c_1 |
| `CricketFundChatFullItemRight` | UI_BasicCricketFundChatFullItemRight | 3 | base / content / c_1 |
| `CricketFundChatItem` | UI_BasicCricketFundChatItem | 3 | btn_touch / txt_go / txt_tips |
| `CricketOutputAddAni` | UI_BasicCricketOutputAddAni | 3 | item / t_0 / t_1 |
| `CrossStoneArtChatItem` | UI_BasicCrossStoneArtChatItem | 3 | btn_touch / txt_go / txt_tips |
| `CrossStoneArtKillBossAni` | UI_BasicCrossStoneArtKillBossAni | 3 | item / t_0 / t_1 |
| `CrossStoneArtReinforceAni` | UI_BasicCrossStoneArtReinforceAni | 3 | item / t_0 / t_1 |
| `CurioChatFullItemLeft` | UI_BasicCurioChatFullItemLeft | 3 | base / content / c_1 |
| `CurioChatFullItemRight` | UI_BasicCurioChatFullItemRight | 3 | base / content / c_1 |
| `CurioChatItem` | UI_BasicCurioChatItem | 6 | icon_img / star_item / txt_name / txt_num / txt_wanted_go / txt_wanted_tips |
| `CurioScoreAddAni` | UI_BasicCurioScoreAddAni | 3 | item / t_0 / t_1 |
| `DaoMuCurioAddAni` | UI_BasicDaoMuCurioAddAni | 3 | item / t_0 / t_1 |
| `DefendTeamAtkAddAni` | UI_BasicDefendTeamAtkAddAni | 3 | item / t_0 / t_1 |
| `dialogItem` | UI_BasicDialogItem | 5 | left / normal / right / txt_desc / c_1 |
| `DialogView` | UI_BasicDialogView | 15 | bg / bg_name / btn_touch / lab_tips / left_role_view / mine_role_view / txt_dialog / txt_name |
| `DiamondAddAni` | UI_BasicDiamondAddAni | 2 | txt_count / t_0 |
| `DouLuoHelpChatFullItemLeft` | UI_BasicDouLuoHelpChatFullItemLeft | 3 | base / content / c_1 |
| `DouLuoHelpChatFullItemRight` | UI_BasicDouLuoHelpChatFullItemRight | 3 | base / content / c_1 |
| `DouLuoHelpChatItem` | UI_BasicDouLuoHelpChatItem | 6 | btn_touch_help / event_icon / icon_item / img_lose_effect / txt_go_help / txt_help_content |
| `DownArrowItem` | UI_BasicDownArrowItem | 1 | t_0 |
| `DunHuangHelpChatFullItemLeft` | UI_BasicDunHuangHelpChatFullItemLeft | 3 | base / content / c_1 |
| `DunHuangHelpChatFullItemRight` | UI_BasicDunHuangHelpChatFullItemRight | 3 | base / content / c_1 |
| `DunHuangHelpChatItem` | UI_BasicDunHuangHelpChatItem | 6 | btn_touch_help / event_icon / icon_item / img_lose_effect / txt_go_help / txt_help_content |
| `EarnMoneyFundChatFullItemLeft` | UI_BasicEarnMoneyFundChatFullItemLeft | 3 | base / content / c_1 |
| `EarnMoneyFundChatFullItemRight` | UI_BasicEarnMoneyFundChatFullItemRight | 3 | base / content / c_1 |
| `EarnMoneyFundChatItem` | UI_BasicEarnMoneyFundChatItem | 3 | btn_touch / txt_go / txt_tips |
| `EarnSpeedAddAni` | UI_BasicEarnSpeedAddAni | 3 | item / t_0 / t_1 |
| `EffectActivity` | UI_BasicEffectActivity | 1 | effect |
| `EffectActivityCrossServer` | UI_BasicEffectActivityCrossServer | 2 | effect_line / effect_thunder |
| `EffectActivityJZ` | UI_BasicEffectActivityJz | 2 | effect_line / effect_thunder |
| `EffectActivityRankTime` | UI_BasicEffectActivityRankTime | 2 | effect_eyes / effect_mouse |
| `EffectBgActivityRankTime` | UI_BasicEffectBgActivityRankTime | 1 | effect_fire |
| `EmployeeAddAni` | UI_BasicEmployeeAddAni | 2 | txt_count / t_0 |
| `EmptyItem` | UI_BasicEmptyItem | 0 | — |
| `EnergyAddAni` | UI_BasicEnergyAddAni | 2 | txt_count / t_0 |
| `EscortChatItem` | UI_BasicEscortChatItem | 28 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |
| `Frame1` | UI_BasicFrame1 | 1 | ui_title |
| `Frame2` | UI_BasicFrame2 | 1 | ui_title |
| `Frame3` | UI_BasicFrame3 | 0 | — |
| `Frame4` | UI_BasicFrame4 | 0 | — |
| `Frame5` | UI_BasicFrame5 | 1 | ui_title |
| `Frame6` | UI_BasicFrame6 | 2 | bg / ui_title |
| `Frame7` | UI_BasicFrame7 | 1 | ui_title |
| `FundChatFullItemLeft` | UI_BasicFundChatFullItemLeft | 3 | base / content / c_1 |
| `FundChatFullItemRight` | UI_BasicFundChatFullItemRight | 3 | base / content / c_1 |
| `FundChatItem` | UI_BasicFundChatItem | 3 | btn_touch / txt_go / txt_tips |
| `FurnaceWelfare` | UI_BasicFurnaceWelfare | 2 | txt_furnace_addition / visit_record_bg |
| `GoldAddAni` | UI_BasicGoldAddAni | 2 | txt_count / t_0 |
| `GoodsAddAni` | UI_BasicGoodsAddAni | 3 | icon / txt_count / t_0 |
| `GoodsAddAni1` | UI_BasicGoodsAddAni1 | 3 | icon / txt_count / t_0 |
| `GuideAni` | UI_BasicGuideAni | 2 | hit_area / t_0 |
| `GuideRoleView` | UI_BasicGuideRoleView | 2 | icon / role_item |
| `HateAni` | UI_BasicHateAni | 3 | item / t_0 / t_1 |
| `HateItem` | UI_BasicHateItem | 4 | txt_1 / txt_name / txt_value / t_0 |
| `HeadBgItem` | UI_BasicHeadBgItem | 1 | c_1 |
| `HeadIconItem` | UI_BasicHeadIconItem | 2 | icon / ui_mask |
| `HeadIconItem` | UI_BasicHeadIconItemQehmh2l | 2 | icon / ui_mask |
| `HeadIconItem1` | UI_BasicHeadIconItem1 | 2 | icon / ui_mask |
| `HeadIconItem2` | UI_BasicHeadIconItem2 | 4 | bg_head / head_frame / head_icon / img_red_point |
| `HeadIconItem3` | UI_BasicHeadIconItem3 | 5 | bg_effect / bg_head / head_frame / head_icon / img_red_point |
| `HeadIconItem4` | UI_BasicHeadIconItem4 | 2 | icon / ui_mask |
| `HeadIconItem5` | UI_BasicHeadIconItem5 | 2 | icon / ui_mask |
| `HeadIconItem6` | UI_BasicHeadIconItem6 | 1 | icon_item |
| `HeadItem1` | UI_BasicHeadItem1 | 4 | bg_item / icon_item / img_legend / txt_name |
| `HeadItem2` | UI_BasicHeadItem2 | 3 | bg_item / icon_item / img_legend |
| `HeadItem3` | UI_BasicHeadItem3 | 3 | bg_item / icon_item / txt_name |
| `HegemonyChatItem` | UI_BasicHegemonyChatItem | 30 | desc_item / bg_chat_mini / btn_arrow / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 |
| `HegemonyChatItem` | UI_BasicHegemonyChatItemOkhbpxzl0 | 10 | base_icon / btn_touch / flag_loader / icon_item / occupation_item / txt_dec / txt_go / txt_name |
| `HegemonyChatItemLeft` | UI_BasicHegemonyChatItemLeft | 2 | base / content |
| `HegemonyChatItemRight` | UI_BasicHegemonyChatItemRight | 2 | base / content |
| `HeroHelpChatItem` | UI_BasicHeroHelpChatItem | 7 | btn_touch_help / head_icon / patrons_item / txt_end / txt_go_help / txt_help_content / c_1 |
| `HeroHelpChatItemLeft` | UI_BasicHeroHelpChatItemLeft | 3 | base / content / c_1 |
| `HeroHelpChatItemRight` | UI_BasicHeroHelpChatItemRight | 3 | base / content / c_1 |
| `HonerItem` | UI_BasicHonerItem | 3 | com_spine_title / single_honer_icon / title |
| `HSIslandDiscoverItem` | UI_BasicHsIslandDiscoverItem | 6 | head_icon / img_win / txt_1 / txt_2 / t_0 / t_1 |
| `HStarItem1` | UI_BasicHStarItem1 | 1 | c_1 |
| `HStarItem2` | UI_BasicHStarItem2 | 1 | c_1 |
| `HStarItem3` | UI_BasicHStarItem3 | 1 | c_1 |
| `HStarItem4` | UI_BasicHStarItem4 | 1 | c_1 |
| `IconItem` | UI_BasicIconItem | 1 | icon |
| `IdentityLvItem` | UI_BasicIdentityLvItem | 2 | num_1 / num_2 |
| `IdentityLvItem2` | UI_BasicIdentityLvItem2 | 2 | num_1 / num_2 |
| `IdentityModifyCityItem` | UI_BasicIdentityModifyCityItem | 3 | img_bg_1 / img_bg_2 / txt_city |
| `IdentityModifyMainItem` | UI_BasicIdentityModifyMainItem | 3 | img_bg_1 / img_bg_2 / txt_main |
| `IdentityRewardItem` | UI_BasicIdentityRewardItem | 5 | bg_item / icon_item / img_cover / img_selected / txt_name |
| `IngotsAddAni` | UI_BasicIngotsAddAni | 2 | txt_count / t_0 |
| `IngotsSpecialWidget` | UI_BasicIngotsSpecialWidget | 2 | btn_ingots_add / txt_ingots_count |
| `IngotsWidget` | UI_BasicIngotsWidget | 2 | btn_ingots_add / txt_ingots_count |
| `InvestmentChatItem` | UI_BasicInvestmentChatItem | 28 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |
| `ItemAddAni` | UI_BasicItemAddAni | 3 | icon / txt_count / t_0 |
| `JiaSiChatItem` | UI_BasicJiaSiChatItem | 26 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |
| `JiuZhouEntryState` | UI_BasicJiuZhouEntryState | 1 | c_1 |
| `Jump` | UI_BasicJump | 27 | bg_input_1 / bg_input_2 / bg_input_3 / bg_input_4 / bg_input_5 / bg_input_6 / btn_close / btn_done_1 |
| `LeftArrowItem` | UI_BasicLeftArrowItem | 1 | t_0 |
| `LikeAni` | UI_BasicLikeAni | 3 | item / t_0 / t_1 |
| `LikeItem` | UI_BasicLikeItem | 4 | txt_1 / txt_name / txt_value / t_0 |
| `LionJumpChatFullItemLeft` | UI_BasicLionJumpChatFullItemLeft | 4 | base / content / img_end / c_1 |
| `LionJumpChatFullItemRight` | UI_BasicLionJumpChatFullItemRight | 4 | base / content / img_end / c_1 |
| `LionJumpChatItem` | UI_BasicLionJumpChatItem | 7 | btn_goto / btn_touch / icon / loading_item / txt_go / txt_left_time / txt_tips |
| `LivePopItem` | UI_BasicLivePopItem | 4 | txt_1 / txt_2 / t_0 / t_1 |
| `LoaderWidget` | UI_BasicLoaderWidget | 3 | btn_ingots_add / icon / txt_ingots_count |
| `LoaderWidgetMax` | UI_BasicLoaderWidgetMax | 3 | btn_ingots_add / icon / txt_ingots_count |
| `Main` | UI_BasicMain | 91 | ad_box_item / anchor_item_1 / anchor_item_2 / anchor_item_3 / anchor_item_4 / anchor_item_5 / animals_time_display_item / base_layer_1 |
| `MainChatItem` | UI_BasicMainChatItem | 4 | chat_group / chat_item / chat_panel / c_1 |
| `MammonSkillAni` | UI_BasicMammonSkillAni | 7 | bg / effect_ani / icon / t_0 / t_1 / t_2 / t_3 |
| `ManorAni` | UI_BasicManorAni | 3 | item / t_0 / t_1 |
| `ManorItem` | UI_BasicManorItem | 4 | txt_1 / txt_name / txt_value / t_0 |
| `ManorOutputAddAni` | UI_BasicManorOutputAddAni | 3 | item / t_0 / t_1 |
| `Marquee` | UI_BasicMarquee | 3 | ui_group / marquee_item / c_1 |
| `MissionItem1` | UI_BasicMissionItem1 | 23 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_coin |
| `MissionItem10` | UI_BasicMissionItem10 | 18 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem11` | UI_BasicMissionItem11 | 20 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem12` | UI_BasicMissionItem12 | 22 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem15` | UI_BasicMissionItem15 | 25 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_coin |
| `MissionItem16` | UI_BasicMissionItem16 | 12 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / txt_earn |
| `MissionItem17` | UI_BasicMissionItem17 | 21 | bg_corner / bg_item / bg_star / btn_info / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / effect |
| `MissionItem17_1` | UI_BasicMissionItem171 | 20 | bg_corner / bg_item / bg_star / btn_info / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / frame |
| `MissionItem18` | UI_BasicMissionItem18 | 20 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / effect / frame |
| `MissionItem19` | UI_BasicMissionItem19 | 22 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_coin |
| `MissionItem2` | UI_BasicMissionItem2 | 21 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_coin |
| `MissionItem20` | UI_BasicMissionItem20 | 22 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / icon_ling |
| `MissionItem21` | UI_BasicMissionItem21 | 17 | bg_corner / bg_item / bg_star / btn_info / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon |
| `MissionItem22` | UI_BasicMissionItem22 | 19 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem23` | UI_BasicMissionItem23 | 26 | bg_corner / bg_item / bg_star / cost_icon / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon |
| `MissionItem24` | UI_BasicMissionItem24 | 23 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_coin |
| `MissionItem25` | UI_BasicMissionItem25 | 18 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem26` | UI_BasicMissionItem26 | 14 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / level_bg_item |
| `MissionItem27` | UI_BasicMissionItem27 | 19 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem3` | UI_BasicMissionItem3 | 22 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem4` | UI_BasicMissionItem4 | 21 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem5` | UI_BasicMissionItem5 | 19 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem6` | UI_BasicMissionItem6 | 16 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem7` | UI_BasicMissionItem7 | 20 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_cover |
| `MissionItem8` | UI_BasicMissionItem8 | 20 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_free |
| `MissionItem9` | UI_BasicMissionItem9 | 25 | bg_corner / bg_item / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon / img_coin |
| `MissionItemBank` | UI_BasicMissionItemBank | 26 | bg_corner / bg_item / bg_skill / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon |
| `MissionSpineItem` | UI_BasicMissionSpineItem | 1 | skeleton_container |
| `MulanChatItem` | UI_BasicMulanChatItem | 9 | bg_icon / btn_touch_go / icon_1 / img_bug / txt_bug_num / txt_content / txt_go / c_1 |
| `MultProgressBarWithBg` | UI_BasicMultProgressBarWithBg | 4 | bar / bar_bg / effect_img / progress_bg |
| `NewbieGuideAni` | UI_BasicNewbieGuideAni | 2 | hit_area / t_0 |
| `NewbieGuideWithoutAni` | UI_BasicNewbieGuideWithoutAni | 2 | hit_area / t_0 |
| `NirvanaAddAni` | UI_BasicNirvanaAddAni | 3 | item / t_0 / t_1 |
| `NirvanaChatFullItemLeft` | UI_BasicNirvanaChatFullItemLeft | 3 | base / content / c_1 |
| `NirvanaChatFullItemRight` | UI_BasicNirvanaChatFullItemRight | 3 | base / content / c_1 |
| `NirvanaChatItem` | UI_BasicNirvanaChatItem | 5 | btn_touch / flag_item / go_item / txt_content / c_1 |
| `NirvanaDeclareItem` | UI_BasicNirvanaDeclareItem | 4 | head_icon / txt_1 / t_0 / t_1 |
| `NoticeItem` | UI_BasicNoticeItem | 2 | system_content_group / txt_system_content |
| `NoviceGuide` | UI_BasicNoviceGuide | 18 | btn_skip / btn_skip_plot / btn_touch / dialog_panel / finger_cover_group / finger_item / group_dialog / head_bg |
| `npcItemLeft` | UI_BasicNpcItemLeft | 2 | spine_node / taunt_item |
| `npcItemRight` | UI_BasicNpcItemRight | 2 | spine_node / taunt_item |
| `NumItem` | UI_BasicNumItem | 1 | c_1 |
| `NumItem2` | UI_BasicNumItem2 | 1 | c_1 |
| `OccupationItem1` | UI_BasicOccupationItem1 | 1 | c_1 |
| `OccupationItem2` | UI_BasicOccupationItem2 | 1 | c_1 |
| `OccupationItem3` | UI_BasicOccupationItem3 | 1 | c_1 |
| `OccupationItem4` | UI_BasicOccupationItem4 | 1 | c_1 |
| `OnekeyLvUp` | UI_BasicOnekeyLvUp | 2 | btn_info / btn_toggle |
| `OreWarBlowoutChatFullItemLeft` | UI_BasicOreWarBlowoutChatFullItemLeft | 3 | base / content / c_1 |
| `OreWarBlowoutChatFullItemRight` | UI_BasicOreWarBlowoutChatFullItemRight | 3 | base / content / c_1 |
| `OreWarBlowoutChatItem` | UI_BasicOreWarBlowoutChatItem | 3 | btn_touch / txt_go / txt_tips |
| `OreWarGotChatFullItemLeft` | UI_BasicOreWarGotChatFullItemLeft | 3 | base / content / c_1 |
| `OreWarGotChatFullItemRight` | UI_BasicOreWarGotChatFullItemRight | 3 | base / content / c_1 |
| `OreWarGotChatItem` | UI_BasicOreWarGotChatItem | 3 | btn_touch / txt_go / txt_tips |
| `OreWarLoseChatFullItemLeft` | UI_BasicOreWarLoseChatFullItemLeft | 3 | base / content / c_1 |
| `OreWarLoseChatFullItemRight` | UI_BasicOreWarLoseChatFullItemRight | 3 | base / content / c_1 |
| `OreWarLoseChatItem` | UI_BasicOreWarLoseChatItem | 3 | btn_touch / txt_go / txt_tips |
| `OreWarPatronsItem` | UI_BasicOreWarPatronsItem | 19 | bg_corner / bg_item / bg_name / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon |
| `PatronsCombItem1` | UI_BasicPatronsCombItem1 | 4 | bg_item / icon_item / img_effect / txt_name |
| `PatronsCombItem2` | UI_BasicPatronsCombItem2 | 4 | bg_item / icon_item / img_up / txt_name |
| `PatronsEarnSpeedItem1` | UI_BasicPatronsEarnSpeedItem1 | 4 | bg_item / icon_item / img_up / txt_attr |
| `PatronsEarnSpeedItem2` | UI_BasicPatronsEarnSpeedItem2 | 3 | bg_item / icon_item / txt_attr |
| `PatronsEarnSpeedItem3` | UI_BasicPatronsEarnSpeedItem3 | 5 | bg_item / icon_item / img_up / reward_icon / txt_attr |
| `PatronsEarnSpeedItem4` | UI_BasicPatronsEarnSpeedItem4 | 5 | bg_item / guitar_icon / icon_item / img_up / txt_attr |
| `PatronsEarnSpeedItem5` | UI_BasicPatronsEarnSpeedItem5 | 5 | bg_item / icon_item / img_up / reward_icon / txt_attr |
| `PatronsEarnSpeedItem6` | UI_BasicPatronsEarnSpeedItem6 | 4 | bg_item / icon_item / img_up / txt_attr |
| `PatronsExpWidget` | UI_BasicPatronsExpWidget | 2 | icon / txt_count |
| `PatronsHeadBgItem` | UI_BasicPatronsHeadBgItem | 1 | c_1 |
| `PatronsItem` | UI_BasicPatronsItem | 23 | bg_corner / bg_item / bg_name / bg_star / down_effect_ani_1 / down_effect_ani_2 / down_effect_ani_3 / icon |
| `PatronsItem` | UI_BasicPatronsItemDe8l1Hk | 3 | icon / role_item / skeleton_container |
| `PatronsItem1` | UI_BasicPatronsItem1 | 4 | bg_item / icon_item / img_add / c_1 |
| `PatronsItem10` | UI_BasicPatronsItem10 | 4 | bg_item / icon_item / img_effect / img_red_point |
| `PatronsItem11` | UI_BasicPatronsItem11 | 7 | bg_attr / bg_item / hp_bar / icon_item / img_add / txt_attr / c_1 |
| `PatronsItem12` | UI_BasicPatronsItem12 | 4 | bg_item / effect_ani / icon_item / txt_name |
| `PatronsItem2` | UI_BasicPatronsItem2 | 3 | bg_item / icon_item / img_add |
| `PatronsItem3` | UI_BasicPatronsItem3 | 4 | bg_item / icon_item / img_add / img_legend |
| `PatronsItem4` | UI_BasicPatronsItem4 | 8 | bg_attr / bg_item / icon_item / img_add / img_lock / txt_attr / txt_level / txt_unlock |
| `PatronsItem5` | UI_BasicPatronsItem5 | 7 | bg_item / exchange / head_mask / icon_item / img_add / img_lock / img_myth |
| `PatronsItem6` | UI_BasicPatronsItem6 | 5 | bg_attr / bg_item / icon_item / img_add / txt_attr |
| `PatronsItem7` | UI_BasicPatronsItem7 | 5 | bg_attr / bg_item / icon_item / img_legend / txt_attr |
| `PatronsItem8` | UI_BasicPatronsItem8 | 8 | bg_attr / bg_item / icon_item / img_add / img_lock / txt_attr / txt_level / txt_unlock |
| `PatronsItem9` | UI_BasicPatronsItem9 | 3 | bg_item / effect_ani / icon_item |
| `PatronsLevelBgItem` | UI_BasicPatronsLevelBgItem | 1 | c_1 |
| `PatronsRelationItem1` | UI_BasicPatronsRelationItem1 | 3 | bg_item / icon_item / img_effect |
| `PatronsRelationItem2` | UI_BasicPatronsRelationItem2 | 2 | bg_item / icon_item |
| `PatronsRelationItem3` | UI_BasicPatronsRelationItem3 | 3 | bg_item / icon_item / img_effect |
| `PatronsUnionChamber` | UI_BasicPatronsUnionChamber | 8 | bg_attr / bg_item / icon_item / img_legend / position_item / txt_attr / txt_name / c_1 |
| `PeakContextChatFullItemLeft` | UI_BasicPeakContextChatFullItemLeft | 3 | base / content / c_1 |
| `PeakContextChatFullItemRight` | UI_BasicPeakContextChatFullItemRight | 3 | base / content / c_1 |
| `PeakContextChatItem` | UI_BasicPeakContextChatItem | 5 | btn_touch / img_bag / img_icon / txt_go / txt_tips |
| `PeakContextPopItem` | UI_BasicPeakContextPopItem | 5 | icon_item / txt_1 / txt_2 / t_0 / t_1 |
| `PeakTitleItem` | UI_BasicPeakTitleItem | 8 | title_icon / title_icon_1 / txt_lv / txt_name / txt_name_2 / c_1 / c_2 / c_3 |
| `playerBg` | UI_BasicPlayerBg | 2 | icon_loader / spine_com |
| `Preview` | UI_BasicPreview | 7 | bg_icon / btn_info / close_item / honer_item / role_item / txt_desc / txt_skins_name |
| `PrivilegeChatFullItem1Left` | UI_BasicPrivilegeChatFullItem1Left | 3 | base / content / c_1 |
| `PrivilegeChatFullItem1Right` | UI_BasicPrivilegeChatFullItem1Right | 3 | base / content / c_1 |
| `PrivilegeChatFullItem2Left` | UI_BasicPrivilegeChatFullItem2Left | 3 | base / content / c_1 |
| `PrivilegeChatFullItem2Right` | UI_BasicPrivilegeChatFullItem2Right | 3 | base / content / c_1 |
| `PrivilegeChatItem1` | UI_BasicPrivilegeChatItem1 | 3 | btn_touch_privilege_1 / txt_privilege_content_1 / txt_privilege_tips_1 |
| `PrivilegeChatItem2` | UI_BasicPrivilegeChatItem2 | 3 | btn_touch_privilege_2 / txt_privilege_content_2 / txt_privilege_tips_2 |
| `ProgressBar1` | UI_BasicProgressBar1 | 2 | bar / effect_img |
| `ProgressBar2` | UI_BasicProgressBar2 | 2 | bar / effect_img |
| `ProgressBar3` | UI_BasicProgressBar3 | 2 | bar / effect_img |
| `ProgressBar4` | UI_BasicProgressBar4 | 2 | bar / effect_img |
| `ProgressBar5` | UI_BasicProgressBar5 | 3 | bar / effect_img / progress_bg |
| `ProgressBarWithBg1` | UI_BasicProgressBarWithBg1 | 3 | bar / effect_img / progress_bg |
| `ProgressBarWithBg2` | UI_BasicProgressBarWithBg2 | 3 | bar / effect_img / progress_bg |
| `ProgressBarWithBg3` | UI_BasicProgressBarWithBg3 | 3 | bar / effect_img / progress_bg |
| `ProgressBarWithBg4` | UI_BasicProgressBarWithBg4 | 3 | bar / effect_img / progress_bg |
| `ProgressBarWithBg4_dark` | UI_BasicProgressBarWithBg4Dark | 2 | bar / progress_bg |
| `QuechangChatItem` | UI_BasicQuechangChatItem | 28 | bg_chat_mini / btn_arrow / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 |
| `QuechangItem` | UI_BasicQuechangItem | 6 | icon_item_1 / txt_info_1 / txt_info_2 / txt_name / txt_server / txt_time |
| `R18Logo` | UI_BasicR18Logo | 0 | — |
| `rankItemBg` | UI_BasicRankItemBg | 3 | icon_loader / spine_com / spine_com_2 |
| `RankTopItem1` | UI_BasicRankTopItem1 | 1 | c_1 |
| `RankTopItem2` | UI_BasicRankTopItem2 | 1 | c_1 |
| `RankTopItem3` | UI_BasicRankTopItem3 | 1 | c_1 |
| `RecruitChatFloatItem` | UI_BasicRecruitChatFloatItem | 5 | btn_touch / flag_item / txt_content / txt_go / txt_union_info |
| `RecruitChatFullItem` | UI_BasicRecruitChatFullItem | 3 | base / content / c_1 |
| `RecruitChatFullItemLeft` | UI_BasicRecruitChatFullItemLeft | 3 | base / content / c_1 |
| `RecruitChatFullItemRight` | UI_BasicRecruitChatFullItemRight | 3 | base / content / c_1 |
| `RecruitChatItem` | UI_BasicRecruitChatItem | 5 | btn_touch / flag_item / txt_content / txt_go / txt_union_info |
| `RedDotCom` | UI_BasicRedDotCom | 2 | img_red_point / red_dot_sta |
| `RelationItem1` | UI_BasicRelationItem1 | 4 | bg_item / icon_item / img_red_point / txt_name |
| `RelationItem2` | UI_BasicRelationItem2 | 3 | bg_item / icon_item / txt_name |
| `RichTextChatItem` | UI_BasicRichTextChatItem | 26 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |
| `RightArrowItem` | UI_BasicRightArrowItem | 1 | t_0 |
| `RoleItem` | UI_BasicRoleItem | 3 | head_icon / icon / skeleton_container |
| `RoleMaskItem` | UI_BasicRoleMaskItem | 3 | head_icon / icon / skeleton_container |
| `sadFrogGuide` | UI_BasicSadFrogGuide | 3 | btn_touch / dialog_panel / img_cover_0 |
| `SceneNewChatItem` | UI_BasicSceneNewChatItem | 29 | desc_item / bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 |
| `SceneNoticeItem` | UI_BasicSceneNoticeItem | 16 | desc_item / bg_chat_mini / bg_notice_content / bg_notice_title / btn_alpha_touch / btn_close / btn_open / btn_show |
| `SceneNoticeItem2` | UI_BasicSceneNoticeItem2 | 16 | desc_item / bg_chat_mini / bg_notice_content / bg_notice_title / btn_alpha_touch / btn_close / btn_open / btn_show |
| `SceneNoticeItem3` | UI_BasicSceneNoticeItem3 | 18 | bg_chat_mini / bg_notice_content / bg_notice_title / btn_alpha_touch / btn_close / btn_open / btn_show / btn_touch |
| `SceneNoticeItem4` | UI_BasicSceneNoticeItem4 | 18 | bg_chat_mini / bg_notice_content / bg_notice_title / btn_alpha_touch / btn_close / btn_open / btn_show / btn_touch |
| `SeaKingChatFullItemLeft` | UI_BasicSeaKingChatFullItemLeft | 3 | base / content / c_1 |
| `SeaKingChatFullItemRight` | UI_BasicSeaKingChatFullItemRight | 3 | base / content / c_1 |
| `SeaKingChatItemLeft` | UI_BasicSeaKingChatItemLeft | 6 | bg_icon / btn_apply / txt_title / c_1 / c_2 / c_3 |
| `SeaKingChatItemRight` | UI_BasicSeaKingChatItemRight | 7 | bg_icon / btn_apply / txt_member / txt_title / c_1 / c_2 / c_3 |
| `SeaSalyerPowerAddAni` | UI_BasicSeaSalyerPowerAddAni | 3 | item / t_0 / t_1 |
| `SeasonWarInfo` | UI_BasicSeasonWarInfo | 1 | txt_no |
| `SecretVolumeChatFullItemLeft` | UI_BasicSecretVolumeChatFullItemLeft | 3 | base / content / c_1 |
| `SecretVolumeChatFullItemRight` | UI_BasicSecretVolumeChatFullItemRight | 3 | base / content / c_1 |
| `SecretVolumeChatItem` | UI_BasicSecretVolumeChatItem | 3 | btn_touch_secret_volume / txt_secret_volume_go / txt_secret_volume_tips |
| `ShanShuiChatItem` | UI_BasicShanShuiChatItem | 7 | btn_touch_help / icon_item / loader / txt_go_help / txt_help_content / is_complete / type |
| `ShowTipsAni` | UI_BasicShowTipsAni | 4 | txt_desc / txt_ext / c_1 / t_0 |
| `SilverCostWidget` | UI_BasicSilverCostWidget | 1 | txt_count |
| `SimpleGuide` | UI_BasicSimpleGuide | 2 | guide_item / c_1 |
| `SketelonContainerItem` | UI_BasicSketelonContainerItem | 1 | skeleton_container |
| `skipAni` | UI_BasicSkipAni | 4 | btn_toggle / toggle_group / txt_tip / txt_toggle |
| `Slider` | UI_BasicSlider | 4 | bar / bg / effect_item / grip |
| `SmallHonerItem` | UI_BasicSmallHonerItem | 3 | com_spine_title / single_honer_icon / title |
| `SonHaiChatItem` | UI_BasicSonHaiChatItem | 7 | btn_touch_help / icon_item / loader / txt_go_help / txt_help_content / is_complete / type |
| `SpecailCoolWinterBuild` | UI_BasicSpecailCoolWinterBuild | 5 | spine_1 / spine_2 / touch / txt_close_tip / t_0 |
| `SpecailCoolWinterBuildContainer` | UI_BasicSpecailCoolWinterBuildContainer | 67 | ani_container / bank_ani_spine_container / bank_icon / bank_spine_container / bank_touch_item / build_icon_105000 / build_icon_105001 / build_icon_105002 |
| `SpringStBanquetChatItem` | UI_BasicSpringStBanquetChatItem | 1 | txt_desc |
| `SpringStBanquetChatItemLeft` | UI_BasicSpringStBanquetChatItemLeft | 3 | base / content / c_1 |
| `SpringStBanquetChatItemRight` | UI_BasicSpringStBanquetChatItemRight | 3 | base / content / c_1 |
| `SpringStChangeChatItem` | UI_BasicSpringStChangeChatItem | 5 | bag_item / btn_cancel / btn_send / txt_desc / c_1 |
| `SpringStChangeChatItemLeft` | UI_BasicSpringStChangeChatItemLeft | 3 | base / content / c_1 |
| `SpringStChangeChatItemRight` | UI_BasicSpringStChangeChatItemRight | 3 | base / content / c_1 |
| `SpringWishItem` | UI_BasicSpringWishItem | 1 | t_0 |
| `SpringWishWidgetItem` | UI_BasicSpringWishWidgetItem | 5 | txt_1 / txt_2 / txt_3 / t_0 / t_1 |
| `StarItem1` | UI_BasicStarItem1 | 1 | c_1 |
| `StarItem2` | UI_BasicStarItem2 | 1 | c_1 |
| `StarItem3` | UI_BasicStarItem3 | 1 | c_1 |
| `StarItem4` | UI_BasicStarItem4 | 1 | c_1 |
| `StarSmall2Item` | UI_BasicStarSmall2Item | 1 | c_1 |
| `StarSmall3Item` | UI_BasicStarSmall3Item | 1 | c_1 |
| `StarSmall4Item` | UI_BasicStarSmall4Item | 1 | c_1 |
| `StoneArtChatFullItemLeft` | UI_BasicStoneArtChatFullItemLeft | 3 | base / content / c_1 |
| `StoneArtChatFullItemRight` | UI_BasicStoneArtChatFullItemRight | 3 | base / content / c_1 |
| `StoneArtChatItem` | UI_BasicStoneArtChatItem | 3 | btn_touch / txt_go / txt_tips |
| `StoneArtChatItem1` | UI_BasicStoneArtChatItem1 | 26 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |
| `StoneArtChatItem2` | UI_BasicStoneArtChatItem2 | 26 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |
| `StoneArtChatItem3` | UI_BasicStoneArtChatItem3 | 26 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |
| `StoneArtKillBossAni` | UI_BasicStoneArtKillBossAni | 3 | item / t_0 / t_1 |
| `StoneArtReinforceAni` | UI_BasicStoneArtReinforceAni | 3 | item / t_0 / t_1 |
| `SuiTangChatFullItem` | UI_BasicSuiTangChatFullItem | 2 | base / content |
| `SuiTangChatItem` | UI_BasicSuiTangChatItem | 30 | bg_chat_mini / btn_arrow / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 |
| `SuiTangChatItem` | UI_BasicSuiTangChatItemV0j8Pxzpd | 4 | btn_touch / city_item / txt_go / txt_tips |
| `SuiTangCityItem` | UI_BasicSuiTangCityItem | 4 | city_icon / spine / txt_name / c_1 |
| `SuiTangTopPlayerItem` | UI_BasicSuiTangTopPlayerItem | 13 | base_group / city_tar_get_1 / city_tar_get_2 / icon_item / notice_bg / txt_content / txt_name / txt_notice |
| `SyncLvUp` | UI_BasicSyncLvUp | 2 | btn_info / btn_toggle |
| `systemOpenActivityTimeBar` | UI_BasicSystemOpenActivityTimeBar | 1 | txt_cd |
| `TaskFinishedAni` | UI_BasicTaskFinishedAni | 3 | com_group / txt_desc / t_0 |
| `TaskItem` | UI_BasicTaskItem | 9 | big_task / effect_ani / task_touch_1 / task_touch_2 / task_txt_condition / task_txt_name / c_1 / c_2 |
| `TavernBuildUnlockItem` | UI_BasicTavernBuildUnlockItem | 4 | effect_2 / effect_container / hit_area / img_red_point |
| `TavernGoldAddAni` | UI_BasicTavernGoldAddAni | 3 | item / t_0 / t_1 |
| `TavernSliverAddAni` | UI_BasicTavernSliverAddAni | 3 | item / t_0 / t_1 |
| `TeachTitleItem` | UI_BasicTeachTitleItem | 10 | effect_ani / img_red_point / loading_item / size_1 / spine_5 / spine_6 / spine_7 / spine_8 |
| `TeamFunChatFullItemLeft` | UI_BasicTeamFunChatFullItemLeft | 3 | base / content / c_1 |
| `TeamFunChatFullItemRight` | UI_BasicTeamFunChatFullItemRight | 3 | base / content / c_1 |
| `TeamFunChatItemLeft` | UI_BasicTeamFunChatItemLeft | 12 | bg_icon / btn_apply / btn_cancel / img_icon / txt_member / txt_price / txt_time_tips / txt_timeout |
| `TeamFunChatItemRight` | UI_BasicTeamFunChatItemRight | 12 | bg_icon / btn_apply / btn_cancel / img_icon / txt_member / txt_price / txt_time_tips / txt_timeout |
| `thiefItem` | UI_BasicThiefItem | 1 | spine_container |
| `thiefTouchItem` | UI_BasicThiefTouchItem | 5 | btn_reward / btn_talk_event / dialoge_item / hourglass_pop / knock |
| `TipsLabel` | UI_BasicTipsLabel | 2 | ui_title / t_0 |
| `titleItem1` | UI_BasicTitleItem1 | 3 | loader / txt_level / c_1 |
| `TombDiscoverItem` | UI_BasicTombDiscoverItem | 5 | head_icon / txt_1 / txt_2 / t_0 / t_1 |
| `TombDrapHelpChatItem` | UI_BasicTombDrapHelpChatItem | 3 | btn_touch_help / txt_go_help / txt_help_content |
| `TombDrapHelpFullItemLeft` | UI_BasicTombDrapHelpFullItemLeft | 5 | base / content / img_end / img_helped / c_1 |
| `TombDrapHelpFullItemRight` | UI_BasicTombDrapHelpFullItemRight | 5 | base / content / img_end / img_helped / c_1 |
| `TombReliefChatItem` | UI_BasicTombReliefChatItem | 3 | btn_touch_help / txt_go_help / txt_help_content |
| `TombReliefItemLeft` | UI_BasicTombReliefItemLeft | 5 | base / content / img_end / img_helped / c_1 |
| `TombReliefItemRight` | UI_BasicTombReliefItemRight | 5 | base / content / img_end / img_helped / c_1 |
| `TongBaoWidget` | UI_BasicTongBaoWidget | 2 | btn_tong_bao_add / txt_tong_bao_count |
| `TongBingChatFullItemLeft` | UI_BasicTongBingChatFullItemLeft | 2 | base / content |
| `TongBingChatFullItemRight` | UI_BasicTongBingChatFullItemRight | 2 | base / content |
| `TongBingChatItem` | UI_BasicTongBingChatItem | 30 | bg_chat_mini / btn_arrow / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 |
| `TongBingChatItem` | UI_BasicTongBingChatItemQso2Xzid | 6 | base_icon / btn_touch / city_item / txt_go / txt_tips / c_1 |
| `TongBingTopPlayerItem` | UI_BasicTongBingTopPlayerItem | 13 | base_group / city_tar_get_1 / city_tar_get_2 / icon_item / notice_bg / txt_content / txt_name / txt_notice |
| `touchItem` | UI_BasicTouchItem | 0 | — |
| `touchSkeItem` | UI_BasicTouchSkeItem | 1 | item |
| `touchTitleItem` | UI_BasicTouchTitleItem | 1 | txt_go |
| `TradePickEntryState` | UI_BasicTradePickEntryState | 1 | c_1 |
| `TuSuChatFullItemLeft` | UI_BasicTuSuChatFullItemLeft | 2 | base / content |
| `TuSuChatFullItemRight` | UI_BasicTuSuChatFullItemRight | 2 | base / content |
| `TuSuChatItem` | UI_BasicTuSuChatItem | 5 | btn_touch / item_loader / loading_item / txt_go / txt_tips |
| `TwinsAddAni` | UI_BasicTwinsAddAni | 3 | item / t_0 / t_1 |
| `TwinsChatFullItemLeft` | UI_BasicTwinsChatFullItemLeft | 4 | content / time_group / txt_time / c_1 |
| `TwinsChatFullItemRight` | UI_BasicTwinsChatFullItemRight | 4 | content / time_group / txt_time / c_1 |
| `TwinsChatItem` | UI_BasicTwinsChatItem | 3 | icon / txt_tips / c_1 |
| `unionHonerLvCom` | UI_BasicUnionHonerLvCom | 1 | icon |
| `UnionStrongHoldAssistChatFullItemLeft` | UI_BasicUnionStrongHoldAssistChatFullItemLeft | 3 | base / content / c_1 |
| `UnionStrongHoldAssistChatFullItemRight` | UI_BasicUnionStrongHoldAssistChatFullItemRight | 3 | base / content / c_1 |
| `UnionStrongHoldAssistChatItem` | UI_BasicUnionStrongHoldAssistChatItem | 2 | btn_touch / txt_tips |
| `UnionWelfareBoxAni` | UI_BasicUnionWelfareBoxAni | 3 | item / t_0 / t_1 |
| `UnionWelfareBoxChatFullItemLeft` | UI_BasicUnionWelfareBoxChatFullItemLeft | 3 | base / content / c_1 |
| `UnionWelfareBoxChatFullItemRight` | UI_BasicUnionWelfareBoxChatFullItemRight | 3 | base / content / c_1 |
| `UnionWelfareBoxChatItem` | UI_BasicUnionWelfareBoxChatItem | 5 | btn_go / spine_node / txt_go / txt_tips / c_1 |
| `UpArrowItem` | UI_BasicUpArrowItem | 1 | t_0 |
| `VipExpItem` | UI_BasicVipExpItem | 2 | img_vip_exp / ui_title |
| `VipWidget` | UI_BasicVipWidget | 1 | c_1 |
| `visitRecordItem` | UI_BasicVisitRecordItem | 1 | visit_record_bg |
| `VStarItem1` | UI_BasicVStarItem1 | 1 | c_1 |
| `WantedChatFullItemLeft` | UI_BasicWantedChatFullItemLeft | 3 | base / content / c_1 |
| `WantedChatFullItemRight` | UI_BasicWantedChatFullItemRight | 3 | base / content / c_1 |
| `WantedChatItem` | UI_BasicWantedChatItem | 3 | btn_touch_wanted / txt_wanted_go / txt_wanted_tips |
| `WantedWidget` | UI_BasicWantedWidget | 2 | icon / txt_count |
| `WantedWidget2` | UI_BasicWantedWidget2 | 2 | icon / txt_count |
| `WaSheFriendAni` | UI_BasicWaSheFriendAni | 3 | item / t_0 / t_1 |
| `WaterMarginPointAni` | UI_BasicWaterMarginPointAni | 2 | txt_count / t_0 |
| `WingRoomAddAni` | UI_BasicWingRoomAddAni | 3 | item / t_0 / t_1 |
| `WingRoomFengshuiAddAni` | UI_BasicWingRoomFengshuiAddAni | 4 | item / t_0 / t_1 / t_2 |
| `WingRoomFriendsChatFullItemLeft` | UI_BasicWingRoomFriendsChatFullItemLeft | 5 | base / content / img_end / img_got / c_1 |
| `WingRoomFriendsChatFullItemRight` | UI_BasicWingRoomFriendsChatFullItemRight | 5 | base / content / img_end / img_got / c_1 |
| `WingRoomFriendsChatItem` | UI_BasicWingRoomFriendsChatItem | 4 | btn_touch / loading_item / txt_go / txt_tips |
| `XiuxianChatItem` | UI_BasicXiuxianChatItem | 27 | bg_chat_mini / btn_close / btn_expression / btn_open / btn_send / btn_tab_selected_1 / btn_tab_selected_2 / btn_tab_selected_3 |

## Basic2（81 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `ArrowItem` | UI_Basic2ArrowItem | 2 | img_arrow / t_0 |
| `ArrowNoTransitionItem` | UI_Basic2ArrowNoTransitionItem | 1 | img_arrow |
| `BntTryst` | UI_Basic2BntTryst | 2 | img_red_point / button |
| `BoxCricleItem2` | UI_Basic2BoxCricleItem2 | 4 | ani_item / img_red_point / c_1 / t_0 |
| `BoxItem1` | UI_Basic2BoxItem1 | 4 | ani_item / img_red_point / c_1 / t_0 |
| `BoxItem2` | UI_Basic2BoxItem2 | 4 | ani_item / img_red_point / c_1 / t_0 |
| `BoxItem3` | UI_Basic2BoxItem3 | 4 | ani_item / img_red_point / c_1 / t_0 |
| `BoxNoBgItem1` | UI_Basic2BoxNoBgItem1 | 3 | ani_item / img_red_point / c_1 |
| `BoxNoBgItem2` | UI_Basic2BoxNoBgItem2 | 4 | ani_item / img_red_point / c_1 / t_0 |
| `BoxNoBgItem3` | UI_Basic2BoxNoBgItem3 | 3 | ani_item / img_red_point / c_1 |
| `BoxNoBgItem4` | UI_Basic2BoxNoBgItem4 | 4 | ani_item / img_red_point / c_1 / t_0 |
| `BtnBanquetRank` | UI_Basic2BtnBanquetRank | 1 | button |
| `BtnBanquetRecord` | UI_Basic2BtnBanquetRecord | 1 | button |
| `BtnBeauty` | UI_Basic2BtnBeauty | 1 | button |
| `BtnBook` | UI_Basic2BtnBook | 1 | button |
| `BtnBuilding1` | UI_Basic2BtnBuilding1 | 4 | img_red_point / ui_title / txt_name / button |
| `BtnBuilding2` | UI_Basic2BtnBuilding2 | 4 | img_red_point / ui_title / txt_name / button |
| `BtnBuilding3` | UI_Basic2BtnBuilding3 | 4 | img_red_point / ui_title / txt_name / button |
| `BtnBuilding4` | UI_Basic2BtnBuilding4 | 4 | img_red_point / ui_title / txt_name / button |
| `BtnChange` | UI_Basic2BtnChange | 1 | button |
| `BtnCloseOrange` | UI_Basic2BtnCloseOrange | 1 | button |
| `BtnCloseRed` | UI_Basic2BtnCloseRed | 1 | button |
| `BtnCloseRedBig` | UI_Basic2BtnCloseRedBig | 1 | button |
| `BtnCloseRedLight` | UI_Basic2BtnCloseRedLight | 1 | button |
| `BtnCloseYellowLight` | UI_Basic2BtnCloseYellowLight | 1 | button |
| `BtnClosing` | UI_Basic2BtnClosing | 2 | img_red_point / button |
| `BtnEnter` | UI_Basic2BtnEnter | 2 | img_red_point / button |
| `BtnEvent` | UI_Basic2BtnEvent | 1 | button |
| `BtnGo` | UI_Basic2BtnGo | 1 | button |
| `BtnGo2` | UI_Basic2BtnGo2 | 1 | button |
| `BtnGot` | UI_Basic2BtnGot | 1 | button |
| `BtnHistroy` | UI_Basic2BtnHistroy | 2 | img_red_point / loading_item |
| `BtnIdentity` | UI_Basic2BtnIdentity | 1 | button |
| `BtnInfoDark` | UI_Basic2BtnInfoDark | 1 | button |
| `BtnLeft` | UI_Basic2BtnLeft | 1 | button |
| `BtnList` | UI_Basic2BtnList | 1 | button |
| `BtnOperate` | UI_Basic2BtnOperate | 2 | ui_title / button |
| `BtnPreBeauty` | UI_Basic2BtnPreBeauty | 2 | img_red_point / button |
| `BtnPreCloth` | UI_Basic2BtnPreCloth | 3 | eff_ani / img_red_point / button |
| `BtnPrepare` | UI_Basic2BtnPrepare | 2 | img_red_point / button |
| `BtnRandom` | UI_Basic2BtnRandom | 1 | button |
| `BtnRank` | UI_Basic2BtnRank | 2 | img_red_point / button |
| `BtnRecord` | UI_Basic2BtnRecord | 2 | img_red_point / button |
| `BtnRecycle` | UI_Basic2BtnRecycle | 1 | button |
| `BtnRename` | UI_Basic2BtnRename | 1 | button |
| `BtnReward` | UI_Basic2BtnReward | 2 | img_red_point / button |
| `BtnRight` | UI_Basic2BtnRight | 1 | button |
| `BtnSearch` | UI_Basic2BtnSearch | 2 | ui_title / button |
| `BtnSelf` | UI_Basic2BtnSelf | 2 | img_red_point / button |
| `BtnSend` | UI_Basic2BtnSend | 1 | ui_title |
| `BtnShop` | UI_Basic2BtnShop | 2 | img_red_point / button |
| `BtnShowReward1` | UI_Basic2BtnShowReward1 | 3 | effect_ani / img_red_point / button |
| `BtnShowReward2` | UI_Basic2BtnShowReward2 | 4 | box_item / effect_ani / img_red_point / button |
| `BtnShowReward3` | UI_Basic2BtnShowReward3 | 6 | effect_ani / img_red_point / button / c_1 / t_0 / t_1 |
| `BtnShowReward4` | UI_Basic2BtnShowReward4 | 4 | effect_ani / img_red_point / button / t_0 |
| `BtnShowReward5` | UI_Basic2BtnShowReward5 | 2 | button / t_0 |
| `BtnSkillAdd` | UI_Basic2BtnSkillAdd | 2 | img_red_point / button |
| `BtnSkinFramentRepair` | UI_Basic2BtnSkinFramentRepair | 1 | img_red_point |
| `BtnSuit` | UI_Basic2BtnSuit | 2 | img_red_point / button |
| `BtnSuit2` | UI_Basic2BtnSuit2 | 2 | img_red_point / button |
| `BtnSuit3` | UI_Basic2BtnSuit3 | 2 | img_red_point / button |
| `BtnSuit4` | UI_Basic2BtnSuit4 | 2 | img_red_point / button |
| `BtnSwitch` | UI_Basic2BtnSwitch | 4 | img_block / txt_state_1 / txt_state_2 / button |
| `BtnSwitchLanguage` | UI_Basic2BtnSwitchLanguage | 2 | txt_language / button |
| `BtnTask` | UI_Basic2BtnTask | 1 | img_red_point |
| `BtnTwins` | UI_Basic2BtnTwins | 1 | img_red_point |
| `com_legend` | UI_Basic2ComLegend | 1 | img_myth |
| `DescItem` | UI_Basic2DescItem | 2 | bg_desc / txt_desc |
| `Frame1` | UI_Basic2Frame1 | 1 | ui_title |
| `GoodsItem` | UI_Basic2GoodsItem | 3 | goods_item / img_select / c_1 |
| `IdentityItem` | UI_Basic2IdentityItem | 2 | goods_item / img_select |
| `MainItem1` | UI_Basic2MainItem1 | 8 | btn_employ / btn_toggle / img_cost / img_full / txt_attr / txt_attr_name / txt_cost / txt_toggle |
| `MainItem2` | UI_Basic2MainItem2 | 8 | btn_upgrade / img_arrow / img_cost / img_max / txt_attr_1 / txt_attr_2 / txt_attr_name / txt_cost |
| `MainItem3` | UI_Basic2MainItem3 | 6 | patrons_item_1 / patrons_item_2 / patrons_item_3 / patrons_item_4 / patrons_item_5 / txt_title |
| `MainItem4` | UI_Basic2MainItem4 | 11 | txt_attr_1 / txt_attr_2 / txt_attr_3 / txt_attr_4 / txt_attr_5 / txt_attr_name_1 / txt_attr_name_2 / txt_attr_name_3 |
| `RewardBoxItem` | UI_Basic2RewardBoxItem | 6 | box_item / effect_ani / img_bg / img_effect / img_red_point / t_0 |
| `RewardBoxItem2` | UI_Basic2RewardBoxItem2 | 6 | box_item / effect_ani / img_bg / img_effect / img_red_point / txt_title |
| `RewardIconFlyItem` | UI_Basic2RewardIconFlyItem | 2 | effect_ani / icon |
| `SkillItem` | UI_Basic2SkillItem | 13 | bg_attr / bg_skill / bg_skill_empty / effect_ani_1 / effect_ani_2 / img_effect / img_intimacy / img_lock |
| `TipsLabel` | UI_Basic2TipsLabel | 2 | ui_title / t_0 |
| `UnionRewardItem` | UI_Basic2UnionRewardItem | 6 | bg / content_item_1 / content_item_2 / content_item_3 / content_item_4 / txt_rank |

## Basic3（29 个）

| 组件 | 类名 | 子件 | 主要子件（前 8） |
|---|---|---|---|
| `AnimalsBgItem` | UI_Basic3AnimalsBgItem | 2 | myth_spine / c_1 |
| `AnimalsNameItem` | UI_Basic3AnimalsNameItem | 8 | bg_study_level / kr_name_group / quality_item / txt_name / txt_name_1 / txt_name_2 / txt_study_level / ui_name |
| `BeautyBgItem` | UI_Basic3BeautyBgItem | 2 | peer_less_ani / c_1 |
| `BeautyNameItem` | UI_Basic3BeautyNameItem | 6 | kr_name_group / quality_item / txt_name / txt_name_1 / txt_name_2 / ui_name |
| `btnInfoCricketTitle` | UI_Basic3BtnInfoCricketTitle | 2 | title_comp / button |
| `BuildNameItem1` | UI_Basic3BuildNameItem1 | 11 | bg_info_7 / full_tip / img_red_point / kr_name_group / loading_item / txt_full_tip / txt_name / txt_name_1 |
| `BuildNameItem2` | UI_Basic3BuildNameItem2 | 7 | img_red_point / kr_name_group / txt_level / txt_name / txt_name_1 / txt_name_2 / ui_name |
| `BuildNameItem3` | UI_Basic3BuildNameItem3 | 8 | bg_info_7 / img_red_point / kr_name_group / loading_item / txt_name / txt_name_1 / txt_name_2 / ui_name |
| `BuildNameItem4` | UI_Basic3BuildNameItem4 | 8 | bg_info_7 / img_red_point / kr_name_group / txt_level / txt_name / txt_name_1 / txt_name_2 / ui_name |
| `BuildNameItem5` | UI_Basic3BuildNameItem5 | 8 | bg_info_7 / img_red_point / kr_name_group / loading_item / txt_name / txt_name_1 / txt_name_2 / ui_name |
| `CricketNameItem` | UI_Basic3CricketNameItem | 4 | quality_item / txt_lv / txt_name / c_1 |
| `CricketNameItem1` | UI_Basic3CricketNameItem1 | 3 | quality_item / txt_name / c_1 |
| `CurioNameItem` | UI_Basic3CurioNameItem | 9 | bg_study_level / kr_name_group / quality_item / txt_name / txt_name_1 / txt_name_2 / txt_study_level / lv_c_2 |
| `EmptyComp` | UI_Basic3EmptyComp | 1 | skeleton_container |
| `Frame1` | UI_Basic3Frame1 | 1 | ui_title |
| `Frame2` | UI_Basic3Frame2 | 1 | ui_title |
| `Frame3` | UI_Basic3Frame3 | 0 | — |
| `Frame4` | UI_Basic3Frame4 | 1 | ui_title |
| `IdentityItem` | UI_Basic3IdentityItem | 3 | txt_name / c_1 / t_0 |
| `InfoBgItem` | UI_Basic3InfoBgItem | 1 | c_1 |
| `PatronsBgItem` | UI_Basic3PatronsBgItem | 1 | c_1 |
| `PatronsNameItem` | UI_Basic3PatronsNameItem | 6 | kr_name_group / quality_item / txt_name / txt_name_1 / txt_name_2 / ui_name |
| `QualityItem` | UI_Basic3QualityItem | 6 | effect_ani_1 / effect_ani_2 / effect_ani_3 / txt_add / c_1 / c_2 |
| `QualityItem` | UI_Basic3QualityItemOn6228 | 3 | e_10 / e_9 / c_1 |
| `skeletonContainer` | UI_Basic3SkeletonContainer | 0 | — |
| `UnionFlagItem` | UI_Basic3UnionFlagItem | 9 | flag_decoration / flag_head / flag_single / flag_surface / honer_lv_icon / img_circle / preview / c_1 |
| `UnionFlagItem2` | UI_Basic3UnionFlagItem2 | 1 | flag_item |
| `UnionPositionItem` | UI_Basic3UnionPositionItem | 1 | c_1 |
| `VerticalTitle` | UI_Basic3VerticalTitle | 3 | spine_comp / txt_title / c_1 |

