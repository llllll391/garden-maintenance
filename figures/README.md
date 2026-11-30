# 图件源文件说明

| 目录/文件 | 用途 |
| --- | --- |
| png/ | 已渲染的 PNG，可直接插入 Word（报告中使用的是这一套） |
| src/*.puml | PlantUML 源，可用于 plantuml.com 或 IDE 插件渲染，也可作为 processon 重绘时的结构参照 |
| src/*.mmd | Mermaid 源（E-R 图），可在 mermaid.live、Typora、Obsidian 中直接渲染 |

## 与报告的对应关系

| 图号 | 文件 |
| --- | --- |
| 图 3-1／3-2 | fig3-1_uc.png／fig3-1_l1_robust.png |
| 图 3-3／3-4 | fig3-3_uc.png／fig3-3_l2_robust.png |
| 图 3-5／3-6 | fig3-5_uc.png／fig3-5_l3_robust.png |
| 图 3-7／3-8 | fig3-7_uc.png／fig3-7_l4_robust.png |
| 图 3-9／3-10 | fig3-9_uc.png／fig3-9_l5_robust.png |
| 图 4-1—4-5 | fig4-1_l1_er.png … fig4-5_l5_er.png |
| 图 4-6 | fig4-6_global_er.png（横向 A4 排版） |

## 在 processon 中使用的建议

processon 不直接导入 PlantUML／Mermaid，建议：

1. 新建“UML 图”→ 用例图，按 `src/uc_l*.puml` 的参与者、用例清单逐项摆放（本报告 PNG 已给出布局参照）；
2. 鲁棒图用“UML 图”→ 对象图，`boundary`/`control`/`entity` 三种图元在 processon 的 UML 组件库中分别对应边界类、控制类、实体类；
3. E-R 图用“流程图”或“UML 类图”绘制 Chen 记号：矩形实体、椭圆属性、菱形联系，基数写在连线两端（`src/er_*.mmd` 给出了实体、属性、基数清单）。

重绘后请把文件名按报告图号命名，替换 png/ 目录内同名文件即可。
