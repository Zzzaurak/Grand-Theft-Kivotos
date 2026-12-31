<div align="center">

# 侠盗基沃托斯

**Grand Theft Kivotos　·　夏日海湾**

中文单人动作冒险　/　六区连续驾驶　/　自由摄影

[开始游戏](#开始游戏)　·　[第一次出门](#第一次出门)　·　[海湾摄影](#海湾摄影)　·　[开发与测试](#开发与测试)

</div>

[![观看《桃井的经费说明会》｜小桃在晴空街区等你](docs/images/title.png)](docs/media/momoi.mp4)

<div align="center">

**[▶ 桃井的经费说明会](docs/media/momoi.mp4)**　·　2 分 42 秒　·　中文合成配音与字幕　·　[下载 MP4（1080p，36.8 MB）](https://github.com/Zzzaurak/Grand-Theft-Kivotos/raw/refs/heads/main/docs/media/momoi.mp4)

00:25 六区航拍　／　00:48 跨海追逐　／　00:59 白子的银行计划　／　01:38 后端如何结算

</div>

游戏开发部的预算又被卡住了。小桃决定把管经费的优香写成头号反派，拉上小绿、柚子、爱丽丝和凯伊，在游戏里抢回预算。

然后，活动室的门开了。

| 晴空街区 · 下穿骑楼 | 阿拜多斯 · 星海摩天轮 |
| :--- | :--- |
| ![驾驶敞篷车驶入晴空滨河街](docs/images/bay-arcade.jpg) | ![傍晚从栈道看摩天轮](docs/images/bay-wheel.jpg) |

从晴空开上千年的高台，或沿着桥下的路去海边。六个城区有 **25 个滨水入口**。途中可以靠边接单、叫车、追逐，或在街角换一位队员继续走。全篇包含 **53 项活动、10 张黄金卡带和 3 个结局**。

## 开始游戏

### 1. 准备环境

在项目根目录运行命令。路径中应能看到 `start.py`、`game/` 和 `backend/`。启动器只使用 Python 标准库。

| 玩什么 | 需要安装 |
| --- | --- |
| 浏览海湾、观看实时短片 | Python 3.9+、支持 Forward+ 的 Godot 4、首次生成载具用的 Blender |
| 完整游戏、任务与本地存档 | 上述工具，加上 JDK、sbt 和 PostgreSQL 命令行工具 |

开发环境使用 Godot 4.8、Blender 5.3、OpenJDK 27、sbt 1.10.7、PostgreSQL 18。第一次编译时 sbt 会获取项目依赖。PostgreSQL 需要包含 `initdb`、`pg_ctl`、`pg_isready`、`psql` 和 `createdb`。

### 2. 放入模型

[下载 BA-Motion-Swap 固定版本的源码 ZIP](https://github.com/MoChenAiMoYu/BA-Motion-Swap/archive/2d0abf2a8e2c848ee2b890c5f7b00239d044cf48.zip)（`2d0abf2`）。请仅使用你有权使用的素材。解压后，把里面的 **`models` 文件夹**复制到本项目的 **`material/`** 下，保留原文件名和目录层级。

```text
Grand-Theft-Kivotos/
├── start.py
└── material/
    ├── textures/
    └── models/
        ├── Momoi.glb
        ├── Iroha.glb
        └── furniture/
            └── my_abydosclassroom_01_cycle.glb
```

启动器只读取[模型清单](scripts/models.json)中的 283 个文件，包含 59 个角色、217 件家具和 7 个额外的载具底模。上游其他版本的同名模型可能不同。启动时会在本地校验 SHA-256 并列出缺失或不匹配的文件，无需把模型放进 Godot 编辑器。

### 3. 运行

```sh
python3 start.py --check
python3 start.py
```

Windows 可将 `python3` 换成 `py -3`。也可以双击 [启动游戏.bat](启动游戏.bat) 或 [启动游戏.command](启动游戏.command)。首次进入会调用 Blender 在本机生成 11 套载具，再由 Godot 导入资源。生成结果有效时，后续启动会跳过 Blender。

只想看风景，可以直接运行 `python3 start.py --city`。想跟着镜头巡游，用 `python3 start.py --film`。这两个入口无需数据库或账号，仍需准备模型。

<details>
<summary>工具找不到、缺模型或载具生成失败</summary>

- 将可执行文件加入 PATH，或用 `KIVOTOS_GODOT`、`KIVOTOS_BLENDER`、`KIVOTOS_JAVA`、`KIVOTOS_SBT` 指定对应程序。macOS 上的 Blender 路径通常为 `/Applications/Blender.app/Contents/MacOS/Blender`。
- `KIVOTOS_PG_BIN` 指向 PostgreSQL 的 `bin` 目录。完整游戏会在项目的 `.local/` 下建立独立本地数据库。关闭游戏后可运行 `python3 start.py --stop-db` 停止它。
- 如果整组模型缺失，检查是否多套了一层 `models/`。如果只有几个同名文件校验失败，请使用上面的固定版本，再运行 `python3 start.py --check`。
- 载具生成日志在 `.local/vehicles.log`。修复依赖后重新启动即可。删除 `.local/vehicles.json` 可强制重新生成载具。请勿整体删除 `.local/`，其中可能有存档。

</details>

## 第一次出门

**新存档**　标题画面按 **Enter** 打开档位，再按一次从任务白板开始序章。街头看到蓝星时，可以步行走近或停车按 **F** 接单。完成 M03 的骑行课后，去「特别挑战」看看白子的邀请。

**继续游戏**　返回标题或正常关窗后，在同一台电脑打开原档位，就能从离开的地方接着玩。队员、车况、弹药、通缉星级、时间和导航都会保留，车辆会停稳等你给油。任务中退出也能接着当前目标继续。

现场记录按档位保存在本机。没有可用记录时，已有存档会回到地下活动室。按 **P** 继续未结算的行动或查看推荐任务，按 **M** 选择要去的街区。

| 晴空街角的同学 | 白子的骑行课 | 彩虹桥上的追兵 |
| :--- | :--- | :--- |
| ![两位同学沿着商店外的人行道散步](docs/images/pedestrian-bags.png) | ![白子和日富美在银行门前](docs/images/shiroko.jpg) | ![驾驶虎丸冲过跨海彩虹大桥](docs/images/bridge.jpg) |

| 默认键位 | 操作 |
| --- | --- |
| WASD / Shift / 空格 | 移动、冲刺、跳跃，驾驶时可加速和漂移 |
| 1–5 / Q、E | 原地换人、轮换队员 |
| 左键 / 右键 / X / R | 射击、瞄准、施放技能、换弹 |
| F / K / P | 交互、切换可用方案、任务白板 |
| V / Y / H | 上下车、呼叫车库、鸣笛截停车辆 |
| M / Z | 查看地图、转向目标 |
| F1 / Esc | 操作与自定义键位、暂停或返回 |

在 M16–M21 和 B02 里可以带着任务跨区探索。点地图上的地点临时改道，到达后金色任务导航会恢复，也可以点「跟踪任务」提前返回。

**追逐中换区**　快速前往会把车停稳，保留车况、弹药、通缉星级和上传倒计时。漫游时回活动室可以暂停街上的追逐，出门后追逐继续。

**当心行人**　同学们分散走在街区四周的人行道上，普通街块在高画质下有 7 人，中画质下有 4 人。她们会因彩弹、爆炸或撞击受惊，短暂晕眩后会跑开，不计入关卡击破数。

## 海湾摄影

从标题或街头按 **F5** 进入取景器。按 **B** 打开分镜册，选一个机位，按空格停住船、云和烟花。用鼠标重新构图，按 **F2** 保存无界面的 4K 图片。按 **R** 进入或离开《潮汐线》的实时放映。拖动进度条回看街口，坦克的履带也会跟着车身一起倒转。

| 清晨 · 花店门前 | 夕照 · 向着夏至 |
| :--- | :--- |
| ![小桃和小绿在花店门口](docs/images/florist.jpg) | ![游船驶过沙洲灯塔](docs/images/solstice.jpg) |
| **入夜 · 蓝调入港** | **终景 · 万家灯火** |
| ![灯火映在河面](docs/images/blue.jpg) | ![海湾上空的花火](docs/images/finale.jpg) |

## 开发与测试

[Godot](game/src/) 处理输入、驾驶、战斗和镜头。[Scala 3 服务](backend/src/main/scala/services/) 在本机管理账号、任务、工作室和生涯。两端通过 [共享规则](content/contract.json) 和 [API 请求](game/src/apis/) 对齐任务流程。想了解结算与重试，可以从 [FinishRunMessage.scala](backend/src/main/scala/services/MissionService/api/FinishRunMessage.scala) 开始。

```sh
python3 start.py --smoke
python3 start.py --test resume
python3 start.py --test motion
python3 start.py --test roam
python3 start.py --test tour
python3 start.py --test fleet
python3 start.py --test bay
python3 start.py --test waterfront
python3 start.py --test all
```

`resume` 会重建游戏场景，检查跨档隔离、车辆与追逐恢复，以及本机记录损坏时的回退。模型清单和缓存检查可单独运行 `python3 scripts/test_assets.py`，无需安装 Blender 或放置模型。

只开发后端时，`python3 start.py --server-only` 和 `python3 start.py --test api` 可跳过模型与图形工具。也可以进入 `backend/` 运行 `sbt -batch test`。

## 素材与使用范围

本项目是《碧蓝档案》的非官方同人作品，与原作发行方无隶属关系。角色、名称和相关素材的权利归各自权利人所有。模型来源链接仅用于标明依赖。请勿将本地模型、生成的载具或含有这些素材的导出包一并上传。

城市和道路的生成脚本见 [art/](art/)。环境贴图采用 [Poly Haven CC0 素材](material/textures/LICENSE_CC0.md)，内置中文字体为 [Noto Sans CJK SC 的改名子集](game/assets/fonts/OFL.txt)。游戏配乐由 OpenAI Sound 生成并在本地剪辑。上述素材的许可各自适用。

### 演示视频与配音

《桃井的经费说明会》由 Godot 实机录制，直升机坠海是为影片单独拍摄的特别演出。片中小桃的中文旁白为 **AI 合成**，台词为本项目撰写，原作声优未参与本片录制。

- **合成工具**　使用 [RVC-Boss / GPT-SoVITS](https://github.com/RVC-Boss/GPT-SoVITS) 在本机逐句合成，框架代码采用 [MIT 许可证](https://github.com/RVC-Boss/GPT-SoVITS/blob/main/LICENSE)。
- **角色音色**　采用[白菜工厂1145号员工](https://space.bilibili.com/518098961)训练的才羽桃井模型。所用权重与 [UnlimitedBurst 分享的版本](https://huggingface.co/UnlimitedBurst/GPT-SoVITS) 中的 `才羽桃井-e10.ckpt` 和 `才羽桃井_e10_s310.pth` 一致。
- **日语参考音频**　选用《碧蓝档案》日语版小桃的大厅、登录和生日祝福语音。仓库仅收录演示成片，未附带配音权重和参考录音。框架的 MIT 许可不涵盖原作语音和角色权利。
