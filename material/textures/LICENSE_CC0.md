# CC0 环境纹理与纯天空全景素材清单（Poly Haven）

本目录收录了从 [Poly Haven](https://polyhaven.com/) 官方公共 API 下载的 **CC0 1.0 Public Domain** 免费无版权限制素材，专用于消除基沃托斯城市场景的“纯色无纹理积木感”并升级全景天空盒，可供 Blender (`art/`) 与 Godot (`game/src/world/`) 直接平铺或三平面（Triplanar）映射使用。

> 许可声明：所有素材均采用 **Creative Commons Zero (CC0 1.0 Universal)** 公有领域许可（https://polyhaven.com/license），可自由修改、着色、随游戏源码与独立包分发。

## 1. 四时段纯天空全景（`skies/`，2048×1024 Equirectangular JPG）

| 文件 | Poly Haven 原素材 | 对应游戏时段 | 建议用途 |
| :--- | :--- | :--- | :--- |
| `skies/sky_morning.jpg` | `kloofendal_48d_partly_cloudy_puresky` | 晴朗清晨 | 碧蓝晴空与蓬松云朵（可叠轻微日系高饱和调色） |
| `skies/sky_afternoon.jpg` | `citrus_orchard_puresky` | 烈日午后 | 通透高光午后晴空 |
| `skies/sky_sunset.jpg` | `belfast_sunset_puresky` | 桃色黄昏 | 暖金紫粉晚霞（GTA 6 招牌黄昏氛围） |
| `skies/sky_night.jpg` | `qwantani_night_puresky` | 霓虹深夜 | 清澈深蓝星空夜幕 |

## 2. 九套无缝 PBR 材质贴图（`surfaces/<type>/`，1024×1024 `albedo.jpg` + `normal.jpg` + `roughness.jpg`）

| 目录 | Poly Haven 原素材 | 建议映射表面 | 风格化调色提示 |
| :--- | :--- | :--- | :--- |
| `surfaces/asphalt/` | `asphalt_02` | 全城机动车道柏油路面 | `albedo_color` 叠合各区蓝灰/暖灰基调，保留颗粒与法线 |
| `surfaces/sidewalk/` | `concrete_pavement` | 人行道、商业街方砖与高架路面 | 叠合浅白/浅米色，避免发脏，突出柔和接缝 |
| `surfaces/plaster/` | `plastered_wall_02` | 晴空街区、千年科技城、圣三一建筑外墙 | 叠合二次元明快墙色，提供微妙灰泥质感而非纯平面 |
| `surfaces/brick/` | `brick_wall_02` | 格黑娜工业港与复古街铺墙面 | 暖红棕/暗紫调色 |
| `surfaces/corrugated/` | `corrugated_iron` | 格黑娜集装箱、仓库屋顶、工业设施 | 配合较高 `metallic` 与微高光 |
| `surfaces/metal/` | `blue_metal_plate` | 千年科技城外立面、艾利都核心塔、高架钢构 | 适合科技蓝白/暗靛蓝金属面 |
| `surfaces/sand/` | `coast_sand_01` | 阿拜多斯阳光海滩与沙地 | 叠暖米金色，体现细沙波纹法线 |
| `surfaces/cobble/` | `cobblestone_pavement` | 圣三一古典高街广场与喷泉地面 | 优雅欧式暖白石砖 |
| `surfaces/deck/` | `brown_planks_05` | 翡翠星辰号游轮甲板、海滨栈道 | 暖木甲板纹理与木纹法线 |
