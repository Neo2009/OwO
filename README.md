<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/owo-dark.png">
    <img src="docs/assets/owo-light.png" width="136" height="136" alt="OwO 熊猫图标">
  </picture>
  <h1>OwO</h1>

  [![版本](https://img.shields.io/badge/版本-v2.0.0-38775e?style=flat-square)](CHANGELOG.md)
  ![系统](https://img.shields.io/badge/macOS-14%2B-315375?style=flat-square&logo=apple)
  ![架构](https://img.shields.io/badge/芯片-Apple%20Silicon-8561ad?style=flat-square)
  [![灵感](https://img.shields.io/badge/灵感来自-Xee³-e5a34c?style=flat-square)](https://theunarchiver.com/xee)

  <p><strong>一款给 Mac 用的看图工具。打开一张，顺手翻完整个文件夹。</strong></p>
  <p>两个大写的 O 负责看，中间那个小写的 w 负责可爱。</p>
  <p><a href="#关于-owo">关于 OwO</a> · <a href="#主要功能">主要功能</a> · <a href="#快速上手">快速上手</a> · <a href="#开发路线图">开发路线图</a> · <a href="#许可证">许可证</a> · <a href="#给上游的掌声">给上游的掌声</a></p>
</div>

---

## 关于 OwO

猫打了个哈欠，我连拍了 37 张。现在有两个问题。

1. 哪张没糊？
2. 刚才那张没糊的去哪儿了？

我喜欢 [Xee³](https://theunarchiver.com/xee) 的一个小习惯。明明只打开了一张照片，按一下 <kbd>→</kbd>，同一个文件夹里的下一张就出来了。用久了，手指自己会去找那个键。

所以我参考它做了 **OwO**。在访达里随便挑一张图片，用 OwO 打开。你挑的那张会先显示，文件夹里的其他图片也已经排好队了。不用先全选，也不用把照片导入图库。

至于第二个问题，建议看到满意的那张就去「文件 → 标签」给它点个绿色。别太相信自己的记性。

## 主要功能

| 你想做的事 | OwO 里怎么做 |
| :--- | :--- |
| 📂 **把三天的旅行照连起来看** | 打开旅行总目录，勾选「浏览 → 包括子文件夹」。按名称、修改时间或文件大小排序，正着翻、倒着翻都行。 |
| 🔎 **看看焦点落在眼睛还是胡须上** | 按 <kbd>0</kbd> 看实际大小，用 <kbd>[</kbd> 和 <kbd>]</kbd> 细调缩放。看像素画时，试试「显示 → 放大时显示像素」。 |
| 🏷️ **边看边挑片** | 给照片打颜色标签、重命名、复制或移动到别处。挑出冠军以后，点「文件 → 用作桌面图片」。 |
| 🎲 **在旧照片里碰运气** | 按 <kbd>R</kbd> 随机看一张。手快按过头了？<kbd>⇧ R</kbd> 能沿着刚才的随机记录一张张退回去。 |
| 🎞️ **找出表情包最传神的那一帧** | 按 <kbd>⌥ 空格</kbd> 暂停动图，再从「帧」菜单前后逐帧看。 |
| 🖼️ **把参考图留在画布旁边** | 勾选「显示 → 浮在顶层」，切回绘图软件也能看到它。按 <kbd>⌘ N</kbd> 再开一扇窗口，可以并排看两张。 |
| 🍿 **让照片自己翻** | 幻灯片可顺放、倒放、随机放。切换间隔可以自己填，讲到某张照片时按 <kbd>⌃ 空格</kbd> 暂停。 |

**支持的图片格式**　`JPEG` · `PNG` · `HEIC` · `HEIF` · `WebP` · `GIF` · `TIFF` · `BMP`

<details>
<summary><strong>⌨️ 键盘速查 · 文件夹里有两千张图时请点这里</strong></summary>

| 操作 | 按键 |
| --- | --- |
| 打开图片或文件夹 | `⌘ O` |
| 上一张 / 下一张 | `←` / `→`，空格也能看下一张 |
| 后退 / 前进 10 张 | `⇧ Page Up` / `⇧ Page Down` |
| 后退 / 前进 100 张 | `⌃ Page Up` / `⌃ Page Down` |
| 第一张 / 最后一张 | `Home` / `End` |
| 缩小 / 放大 | `-` / `+` |
| 实际大小 / 适合屏幕 | `0` / `*` |
| 查看图片信息 | `⌘ I` |
| 在访达中显示 | `⌘ ⇧ F` |
| 切换全屏 | 打开图片后按回车 |

⌘ 是 Command，⇧ 是 Shift，⌃ 是 Control，⌥ 是 Option。

</details>

<details>
<summary><strong>📺 还有个藏在菜单里的小玩具</strong></summary>

打开「OwO → 风格 → 电视雪花」，图片加载时就能看见老电视没信号的样子。

如果你的 Mac 太快，可能得找一张特别大的图。

</details>

## 快速上手

需要一台搭载 **Apple Silicon**、运行 **macOS 14 或更高版本** 的 Mac。

### 下载应用

1. [下载 OwO v2.0.0（Apple Silicon）](https://github.com/Neo2009/OwO/releases/download/v2.0.0/OwO-v2.0.0-macOS-arm64.zip)，解压后将 `OwO.app` 拖进「应用程序」文件夹，打开 OwO。
2. 把图片或文件夹拖进欢迎页，也可以按 <kbd>⌘ O</kbd> 选择文件。下次打开 OwO，点「最近打开」里的条目就能再打开它。
3. 按 <kbd>←</kbd> 和 <kbd>→</kbd> 试试。想从头看到尾，按 <kbd>Home</kbd>，再按 <kbd>⌃ 空格</kbd> 播放幻灯片。

### 手里只有源码

准备好 Xcode 命令行工具、[Rust 与 Cargo](https://www.rust-lang.org/tools/install) 和 Python 3。在仓库根目录打开终端，执行以下命令。

```sh
cd app
cargo test --locked
sh package.sh
open target/OwO.app
```

生成的应用位于 `app/target/OwO.app`。打包脚本使用 Cargo 调试构建和本地临时签名，未经 Developer ID 签名或 Apple 公证。

想改翻到末尾时的处理逻辑，可以从 [main.rs](app/src/main.rs) 看起。想知道电视雪花怎么来的，去 [Viewer.swift](app/src/Viewer.swift) 里搜 `arc4random_buf`。

## 开发路线图

**[v2.0.0](CHANGELOG.md) · 已完成**

- [x] 在欢迎页查看和清除最近打开的记录
- [x] 按 <kbd>⌘ I</kbd> 分页查看图片信息和 EXIF 数据
- [x] 从单张图片开始浏览，支持子文件夹、排序和循环翻图
- [x] 精细缩放、动图逐帧查看、幻灯片播放
- [x] 在看图窗口里打标签、重命名、复制和移动文件

**接下来想试试 · 暂未排期**

- [ ] 大文件夹里先显示选中的照片，剩下的慢慢排队
- [ ] 记住上次看到哪一张，下次打开文件夹时接着看
- [ ] 给随机翻图加一个「这轮看过的先别来」选项

你最想让 OwO 替你省掉哪一步？欢迎在 Issues 里讲讲你平时怎么看图。

## 许可证

本仓库尚未指定开源许可证。如需在其他项目中使用代码、图标或重新分发应用，请先联系 [Neo2009](https://github.com/Neo2009)。

## 给上游的掌声

👏 给 **[Xee³](https://theunarchiver.com/xee)** 和它的开发者。

Xee³ 能直接浏览压缩包里的图片，也能让人一边看图一边整理文件。我最想带到 OwO 里的，还是那个小得很容易被忽略的设计——**打开哪一张，就从哪一张开始翻。**

这里的「上游」指的是设计灵感。OwO v2.0.0 浏览的是本地图片和文件夹，压缩包里的图片还得先解压。想直接翻压缩包，可以去试试 [Xee³](https://theunarchiver.com/xee)。

---

<div align="center">
  <sub>由 <a href="https://github.com/Neo2009">Neo2009</a> 维护 · 用 Swift 和 Rust 写成</sub><br>
  <sub>37 张里挑出了 1 张。剩下 36 张也没舍得删。OwO</sub>
</div>
