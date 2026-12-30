<div align="center">
  <img src="app/Icons/OwO-dark.png" width="112" alt="OwO">
  <h1>OwO</h1>
  <p>Mac 上的看图软件，参考 Xee³ 做的。</p>
  <p><a href="https://github.com/Neo2009/OwO/releases/download/v1.0.0/OwO-v1.0.0-macOS-arm64.zip"><strong>下载 v1.0.0</strong></a>　·　macOS 14 及以上　·　Apple Silicon</p>
</div>

## 关于 OwO

我一般是看完一张图，才想起来要看下一张。当然可以先在访达里全选，再按空格。可我点开第一张的时候，哪知道自己要看到第几张。

[Xee³](https://theunarchiver.com/xee) 的做法我就很喜欢。在访达里随便打开一张，按左右方向键就能接着翻同一个文件夹里的图。

我做 OwO，最想保留的就是这一点。

## 主要功能

- **跳着翻。** 按住 Shift 再按 Page Down，一次往后翻 10 张。把 Shift 换成 Control 就是 100 张。往前翻用 Page Up。
- **随机翻。** 按 R 随机看一张。连按了好几下，突然觉得刚才那张不错，按 Shift + R 可以一张张退回去。
- **连子文件夹一起翻。** 在「浏览」里勾选「包括子文件夹」就行。所有图片放在一起，按名称、修改时间或文件大小排序。
- **边看边整理。** 在「文件」菜单里可以直接改名、打访达标签，也可以把当前图片复制或移动到别的文件夹。

看动图时，按 Option + 空格可以暂停，再用「帧」菜单逐帧看。拿图片当参考的话，可以在「显示」里勾上「浮在顶层」。

支持 JPEG、PNG、HEIC、HEIF、WebP、GIF、TIFF 和 BMP。暂时不能直接看压缩包里的图。

<details>
<summary>常用快捷键</summary>

| 操作 | 快捷键 |
| --- | --- |
| 打开图片或文件夹 | `⌘ O` |
| 上一张、下一张 | `←`、`→` |
| 第一张、最后一张 | `Home`、`End` |
| 缩小、放大 | `-`、`+` |
| 精细缩放 | `[`、`]` |
| 实际大小、适合屏幕 | `0`、`*` |
| 查看图片信息 | `⌘ I` |
| 在访达中显示 | `⌘ ⇧ F` |
| 切换全屏 | 回车 |
| 播放或暂停幻灯片 | `⌃ 空格` |
| 播放或暂停动图 | `⌥ 空格` |

</details>

## 快速上手

在 [Releases](https://github.com/Neo2009/OwO/releases/latest) 里下载名字以 `macOS-arm64.zip` 结尾的文件，解压后把 `OwO.app` 拖进「应用程序」。

在访达里右键点一张图片，选「打开方式 → OwO」。如果想以后双击就用 OwO 打开，选中图片按 `⌘ I`，在「打开方式」里选 OwO，再点「全部更改」。这个设置按文件类型生效，JPEG 和 PNG 要分别设一次。

目前的安装包使用临时签名，未经 Apple 公证。

<details>
<summary>自己编译</summary>

需要 Xcode 命令行工具、[Rust 和 Cargo](https://www.rust-lang.org/tools/install) 以及 Python 3。在仓库根目录执行以下命令。

```sh
cd app
cargo test --locked
sh package.sh
open target/OwO.app
```

界面和看图逻辑主要在 [Viewer.swift](app/src/Viewer.swift) 里，翻页和缩放档位在 [main.rs](app/src/main.rs) 里。

</details>

## 开发路线图

[v1.0.0](CHANGELOG.md) 已发布。接下来有几个想法，还没定先做哪个。

- 大文件夹里先把点开的那张图显示出来，不用等整个目录扫完。
- 再次打开同一个文件夹时，接着上次的位置看。
- 随机浏览时，可以选一轮之内不重复。

## 许可证

OwO 暂未选定开源许可证。如需复用代码、图标或分发应用，请先联系 [Neo2009](https://github.com/Neo2009)。

## 给上游的掌声

谢谢 [Xee³](https://theunarchiver.com/xee) 的开发者。除了用方向键翻图，我还很喜欢它让人边看图边整理文件的做法。挑完图，原地就能把文件分好，省得回访达再找一遍。
