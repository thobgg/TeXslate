<p align="center">
  <img src="./docs/wordmark.png" alt="TeXslate" width="440">
</p>

<p align="center"><strong>面向 Android 的原生 LaTeX/XeTeX 编辑器 —— 平板优先。</strong></p>

<p align="center">🇬🇧 <a href="./README.md">English</a> · 🇩🇪 <a href="./README.de.md">Deutsch</a> · 🇨🇳 <strong>简体中文</strong></p>

<p align="center"><a href="https://f-droid.org/packages/de.bgg_home.texslate/"><img src="https://fdroid.gitlab.io/artwork/badge/get-it-on.png" alt="Get it on F-Droid" height="80"></a></p>

直接在平板上编写 LaTeX，并在一旁实时查看 PDF 渲染结果 —— 无需终端、完全本地、无需配套电脑。TeXslate 将编辑器、**设备端**编译器和 PDF 预览整合进一个原生 Android 应用中，并提供本地化错误输出以及**可选的** AI 助手（自备 API 密钥，默认关闭）。

应用提供**英语（默认）、德语和简体中文**界面；它会根据你的设备语言自动调整。

![TeXslate：左侧为带语法高亮的 LaTeX 编辑器，右侧为实时 PDF 预览，自动编译](./docs/screenshots/01-editor-vorschau.png)

_平板上的分屏视图：左侧为 LaTeX 编辑器，右侧为实时渲染的 PDF —— 一个真实的多文件项目（`\input`），通过归纳法证明一般二项式定理，在本地经 Tectonic 编译。_

![TeXslate：\setmainfont 按名称解析内置字体和系统字体](./docs/screenshots/04-fonts-setmainfont.png)

_按名称使用字体：`\setmainfont{TeX Gyre Termes}` 等可直接使用 —— 内置的 Latin Modern 和 TeX Gyre 字体再加上你的 Android 系统字体，都可按名称解析。_

![TeXslate：LaTeX 插入面板，从底部弹出，包含结构、环境和数学分类](./docs/screenshot-palette.jpg)

_触控面板：一键插入常用构建块（环境、数学符号、结构） —— 光标会自动落到正确位置。_

![TeXslate：多文件项目的目录树侧边栏](./docs/screenshots/02-datei-sidebar.png)

_多文件项目：项目文件夹以侧边栏（目录树）提供，点击即可切换文件 —— 支持从子文件夹 `\input` ，也支持引入 `.bib` 文件。_

![TeXslate：可选的 AI 助手，带预览确认](./docs/screenshots/03-ki-assistent.png)

_可选的 AI 助手（BYOK）：选中一段你看不懂的 LaTeX 表达式，让它逐行解释（此处为高斯积分）。它的作用是澄清源代码，不是通用聊天机器人。在你于预览对话框中确认之前，不会发送任何内容。_

## 功能特性

- **编辑器**：支持 LaTeX 语法高亮（TextMate 语法）以及触控面板，可插入常用构建块、环境和数学符号，光标会自动落到正确位置。
- **设备端编译器**（Tectonic/XeTeX） —— 无需终端、无需云端。可选择输入时**自动编译**。辅助文件在多次运行之间保留（为含目录或交叉引用的文档省去一整轮编译时间），项目文件仅在发生变化时才会被复制。
- **PDF 预览**：平板上并排显示（分屏视图，分隔条可拖动），窄屏上则以标签页形式呈现。
- **点击 PDF，跳转到源码**（SyncTeX）：点击预览中的某个位置，光标会跳到此处排版所对应的源代码行，在一个自动换行的段落内也是如此，此时同一排版行的左右两半来自不同的源代码行。
- **按名称使用字体**：`\setmainfont{…}` 可离线工作 —— 一组精选字体（如 Latin Modern Roman、TeX Gyre Termes/Pagella/Heros、**DejaVu Sans**）已内置并可按名称解析，Android 系统字体以及你放入应用字体文件夹的任何 `.otf`/`.ttf` 字体文件也可解析。缺失的字体会被替换而非中止编译 —— 参见[来自桌面的文档](#来自桌面的文档)。
- **本地化错误提示**：常见的 TeX 消息会被改写成界面语言中简短易读的句子；点击即可跳转到出错行，面板阅读完毕后可关闭。
- **中文及其他 CJK 语言**：`ctex` 和 `xeCJK` 均可使用。硬编码 Windows 字体（`宋体`、`黑体`、`楷体`、`微软雅黑`）的模板会使用 TeX 发行版中的免费 **Fandol** 字体排版，因此设备上无需安装任何 CJK 系统字体。已用 [CUMCMThesis](https://github.com/latexstudio/CUMCMThesis)（全国大学生数学建模竞赛 LaTeX 论文模板）验证。
- **索引**：`\printindex` 可用 —— TeXslate 会自行构建索引（子条目、排序键、页码范围），因为引擎不附带 `makeindex`。
- **多文件项目**：项目文件夹侧边栏（目录树），点击切换文件，支持 `\input`/`\include` 和参考文献（`bibtex`；`biblatex` 配合 `backend=bibtex`，或论文版中配合 `backend=biber` —— 参见[版本](#版本)）。
- **编辑舒适性**：查找与替换（含正则）、跳转到行、**文档大纲**（像 Kile 一样跳转到章节）、对一行或选区切换注释、以及可拖动的滚动滑块。
- **向导与模板**：文档和表格向导、精选模板（Beamer、论文、信件、考试）以及**你自己的模板** —— 将当前文档保存并命名为模板（离线且内部存储），随时可以重新加载或删除。
- **分享与保存**：分享 PDF 和/或 `.tex` 源文件，导出 PDF，并通过存储访问框架打开和保存文件。
- **AI 助手（可选，需主动启用）**：可使用你自己的 API 密钥（BYOK），支持 Anthropic、OpenAI 或 Google Gemini；上下文可取自选中内容或整篇文档；支持在对话中继续追问（会附带最近几轮内容，让模型保持上下文）；任意编译错误处均可直接使用“解释错误”；结果可插入、替换或复制。每次调用前都会强制显示预览确认对话框。密钥在本地加密保存（使用 Android Keystore）。核心应用可完全离线使用，助手会以界面语言回复。
- **关于页面**（溢出菜单）：版本、开发者、许可证及内置开源组件。

## 来自桌面的文档

市面上大多数 `.tex` 文件是为**电脑上的 pdfLaTeX** 编写的，而 TeXslate 运行的是 XeTeX。应用会自行弥合这些差异。它绝不改动**你的原始文件**：仅重写每次编译运行的工作副本，每次更改都会报告，错误面板中的行号仍然有效。

| 桌面端的差异 | TeXslate 的处理方式 |
|---|---|
| `Arial`、`Times New Roman`、`Calibri`、`Consolas`……不存在 | 替换为匹配的内置字体族（约 60 个名称已映射，未知名称将通过启发式规则处理） |
| `\usepackage[latin1]{inputenc}` | 跳过 —— XeTeX 本就读取 UTF-8 |
| 文件为 Latin-1 编码 | 正确读取（此前保存时变音符号会丢失） |
| `\usepackage[pdftex]{hyperref}` | 将驱动选项切换为 `xetex` |
| 文档中写 `Figure.PDF`，磁盘上是 `figure.pdf` | 匹配文件名大小写（Windows/macOS 忽略大小写，Android 不会） |
| 中文模板中的 `宋体`、`黑体`、`楷体`…… | 使用 TeX 发行版中的免费 Fandol 字体排版 —— 无需 CJK 系统字体 |
| 字体硬编码在**文档类**而非正文中 | 同样会在那里替换（许多大学和期刊的文档类硬编码 Times New Roman） |
| `.eps` 图 | 插入带标签的占位符 —— 文档可以编译，仅图片区域留空（EPS 需要 Ghostscript）。若旁边有 `.pdf` 文件，则使用该文件 |

已用来自 CTAN、GitHub 和 arXiv 的 **18 份真实文档**验证 —— 文章、带附属文件的论文、Beamer 演示、书籍、简历、信件、图表、IEEE/Elsevier/美国物理学会（REVTeX）的期刊文档类、AMS 数学、配合 biber 的 `biblatex` 以及校勘版（reledmac）。全部 18 份均可编译，无崩溃。该集合作为回归测试运行，参见 [`docs/CORPUS.md`](./docs/CORPUS.md)。

## 为什么做这个

目前没有任何一款开源的 Android 应用能将编辑器、PDF 预览和**设备端、离线、支持 XeTeX** 的编译器整合在一个应用中。Android 上确实已有 LaTeX 编辑器 —— 缺少的是 *开源 + 真正在设备上编译，无需云端或 PC* 这一组合：

- **Termux + TeX Live / Tectonic**：功能完整，但纯终端使用，入门门槛相应较高。
- **VerbTeX**（最知名的直接对照产品）：专有软件，且编译总是在别处进行。免费版会将你的项目发送到 Verbosus **云端**（需要账号 + 互联网），而“VerbTeX Local”需要你在**同一网络中的 PC** 上运行服务器。TeXslate 正是切入这一点。
- 仅公式渲染器（例如 jlatexmath）：缺少完整引擎。

## 技术栈

| 组件 | 技术 |
|---------------|------------|
| UI | Jetpack Compose（Kotlin），通过 `WindowSizeClass` 实现自适应布局 |
| 编辑器 | [`sora-editor`](https://github.com/Rosemoe/sora-editor) —— 语法高亮 |
| 编译器 | [Tectonic](https://tectonic-typesetting.github.io/)（Rust，MIT），通过 `cargo-ndk` 构建为 `.so`，Rust ↔ Kotlin 的 JNI 桥接 |
| PDF 渲染 | Android `PdfRenderer`（内置） |
| 文件访问 | 存储访问框架（SAF），通过 `FileProvider` 分享 |
| AI 助手 | 可选，BYOK —— Anthropic · OpenAI · Gemini，基于 `HttpURLConnection`（无需额外网络库依赖）；密钥通过 Android Keystore 加密 |

**ABI 目标：** `arm64-v8a`（真实设备）+ `x86_64`（模拟器），各自打包为独立 APK（ABI 拆分）。`armeabi-v7a`（较旧的 32 位设备）仍待支持。

## 状态

🧪 **Beta** —— 可在真实设备上使用（Galaxy Tab S8 Ultra、S9、S5e；Android 11 和 16）。路线图与里程碑：参见 [`PROJECT.md`](./PROJECT.md)。

- [x] **M0** —— 概念验证（Rust↔Kotlin 桥接，首次在本地生成 PDF）
- [x] **M1** —— 基础编辑器 + 编译循环
- [x] **M2** —— PDF 预览 + 平板分屏视图
- [x] **M3** —— 实时/自动编译与用户体验
- [x] **附加功能** —— 向导与模板、分享 PDF/`.tex`、本地化错误提示、按名称使用字体
- [x] **MA —— AI 助手** —— 可选的 BYOK 助手（Anthropic · OpenAI · Gemini）、“解释错误”
- [x] **M4** —— 项目管理（多文件、参考文献）
- [x] **ME** —— 编辑舒适性（查找与替换、跳转到行、注释）+ TeX 品牌
- [x] **MR** —— alpha 发布：签名 APK，在三台设备上验证；英语 + 德语 UI
- [x] **MB —— biber** —— `biblatex` 配合 `backend=biber` 在设备上运行（论文版，交叉编译的 Perl 运行时 + biber 2.17）
- [x] **MK —— 来自别处的文档** —— 字体替换、`inputenc`/驱动选项、Latin-1、文件名大小写、EPS 占位符、索引、CJK/中文；已在三台设备上用来自 CTAN、GitHub 和 arXiv 的 18 份真实文档验证
- [x] **M5** —— F-Droid 发布（[f-droid.org](https://f-droid.org/packages/de.bgg_home.texslate/)，可复现构建）
- [ ] **M6** —— Play Store 发布（可选）

> AI 助手**默认关闭**且完全可选。只有当你启用它并添加自己的 API 密钥后，应用才会与外部服务通信（F-Droid 反特性 `NonFreeNetwork`）。不启用它时，TeXslate 完全离线且开源。

## 版本

TeXslate 从同一代码库构建为两个版本（Gradle product flavors）。修复和功能位于共享的 `main` 源集中，因此两个版本都具备；`thesis` flavor 仅额外添加 biber。

- **core** —— 基础应用（约 48 MB）。参考文献使用 `bibtex`（`backend=bibtex`）；如果文档请求 biber，预检会解释这一点。不捆绑二进制文件，兼容 F-Droid。构建：`installCoreDebug` / `assembleCoreRelease`。
- **thesis** —— core 加上捆绑的 biber 运行时（Perl 5.36.3 + XS + biber 2.17，为 Android 交叉编译，约 14 MB），因此 `biblatex` 配合 `backend=biber` 可在设备上运行。构建：`installThesisDebug` / `assembleThesisRelease`。运行时二进制文件单独提供，参见 [`app/src/thesis/README.md`](./app/src/thesis/README.md)。

当前版本在代码中可通过 `BuildConfig.HAS_BIBER` 获取。

![TeXslate 论文版：在平板上编译使用 backend=biber 的 biblatex，显示排序后的数字参考文献](./docs/screenshots/05-biblatex-biber.png)

_平板上的 biber（论文版）：内置的 `Bibliography (biber)` 模板 —— 使用 backend=biber 的 biblatex、`\textcite`/`\parencite` 以及排序后的数字参考文献，由交叉编译的 biber（Perl + biber 2.17）在设备上解析。_

## 🧪 招募 Beta 测试者！

TeXslate 已在开发者的设备上运行 —— 现在需要**你的**设备。如果你写 LaTeX 并拥有一台 Android 平板或手机，五分钟就能帮上大忙：

1. 从 [**Releases**](https://github.com/thobgg/TeXslate/releases) 页面安装最新 APK（见下文）。
2. 编译任意文档 —— 首次编译会下载一次 TeX 包（约 1–2 分钟）。
3. 告诉我们结果如何：[**测试者反馈**](https://github.com/thobgg/TeXslate/issues/new?template=tester_feedback.yml)（两分钟，无需发现 bug）或[**错误报告**](https://github.com/thobgg/TeXslate/issues/new?template=bug_report.yml)。开放问题和想法可前往 [**Discussions**](https://github.com/thobgg/TeXslate/discussions)。

目前特别有价值的反馈：**非三星设备**、手机（标签页布局比平板分屏视图更新）、Android 8–10，以及真实文档（论文、Beamer 演示、`biblatex` 参考文献）。_德语反馈同样欢迎。_

## 安装（beta）

- **[F-Droid](https://f-droid.org/packages/de.bgg_home.texslate/)** —— core 基础应用（除 biber 外的所有功能），由 F-Droid 从源码构建，并与这里的发布版使用相同密钥签名，因此你可以在两者之间切换而无需重新安装。

完整版本（含 biber）及所有构建均位于 [**Releases**](https://github.com/thobgg/TeXslate/releases) 页面：

- **平板/手机：** `…-arm64-v8a.apk` · **模拟器：** `…-x86_64.apk`
- **自动更新：** 在 [Obtainium](https://github.com/ImranR98/Obtainium) 中将此仓库添加为源 —— beta 期间推荐的安装方式。
- 要求：**Android 8.0+**，允许“安装未知来源应用”。

> **首次编译**会通过网络一次性下载 TeX 包（约 1–2 分钟）；界面会显示提示。之后 TeXslate 完全离线工作。

## 原生构建（Tectonic）

原生库（`rust/` → `libtexslate_native.so`）内嵌 Tectonic 编译器。Tectonic 需要为 Android 交叉编译的 C 栈（ICU、HarfBuzz、FreeType、graphite2、libpng、fontconfig） —— 我们使用 **vcpkg** 作为 `TECTONIC_DEP_BACKEND`。

**一次性设置：**

```bash
# Rust + Android 目标 + cargo-ndk
rustup target add x86_64-linux-android aarch64-linux-android
cargo install cargo-ndk

# NDK：通过 Android Studio → SDK Manager → SDK Tools → “NDK (Side by side)”

# 主机工具（Debian/Ubuntu）
sudo apt install -y cmake ninja-build pkg-config autoconf automake \
  libtool libtool-bin bison gperf autoconf-archive

# 为目标 Android triplet 安装 vcpkg + C 栈（示例：模拟器 = x64-android）
export VCPKG_ROOT=~/.local/share/texslate/vcpkg
git clone https://github.com/microsoft/vcpkg "$VCPKG_ROOT" && "$VCPKG_ROOT"/bootstrap-vcpkg.sh
ANDROID_NDK_HOME=~/Android/Sdk/ndk/<version> "$VCPKG_ROOT"/vcpkg install --triplet x64-android \
  "harfbuzz[core,freetype,graphite2,icu,png]" freetype graphite2 icu libpng fontconfig
# 真实平板还需：--triplet arm64-android
```

**构建：**

```bash
./build-native.sh                    # x86_64（模拟器）
./build-native.sh x86_64 arm64-v8a   # 两者（arm64 需要 arm64-android 栈）
./gradlew :app:assembleDebug         # 为每个 ABI 构建一个 APK（ABI 拆分）
./gradlew :app:installDebug          # 安装与设备匹配的变体
```

该脚本会将 `libtexslate_native.so` **和** `libc++_shared.so` 放入 `app/src/main/jniLibs/<abi>/`（HarfBuzz/ICU 是 C++ 编写，需要 NDK 运行时）。

**ABI 拆分**会为每种架构生成独立 APK（每个原生 Tectonic 库约 60 MB），例如 `app/build/outputs/apk/debug/` 下的 `app-arm64-v8a-debug.apk`（约 80 MB，用于平板）和 `app-x86_64-debug.apk`（用于模拟器）。

> **状态：** `x86_64`（模拟器）和 `arm64-v8a`（真实设备）已构建并测试 —— arm64 构建可在 Galaxy Tab S8 Ultra、S9（Android 16）和 Tab S5e（Android 11）上运行，包括本地编译。`armeabi-v7a`（32 位）仍待支持。

## 许可证

TeXslate 是自由软件：你可以根据自由软件基金会发布的 [GNU 通用公共许可证](./LICENSE) 条款（许可证第 3 版，或你选择的任何更新版本）重新分发和/或修改它（`GPL-3.0-or-later`）。与 Tectonic（MIT）兼容。源代码保持自由；仍允许通过 Play Store 分发。

### 第三方 / 捆绑资源

- **捆绑字体**（`app/src/main/assets/fonts/`）：随附 **Latin Modern Roman/Sans/Mono/Math** 和 **TeX Gyre Termes/Pagella/Heros**，以便 `\setmainfont{…}`、`\setsansfont{…}`、`\setmonofont{…}` 和 `\setmathfont{Latin Modern Math}` 可按名称解析它们。它们采用 **GUST Font License（基于 LPPL）** 许可；许可证文本包含在 [`app/src/main/assets/fonts/GUST-FONT-LICENSE.txt`](./app/src/main/assets/fonts/GUST-FONT-LICENSE.txt)。
- **DejaVu Sans**（`app/src/main/assets/fonts/DejaVuSans*.ttf`）：因其广泛的字符覆盖（符号、希腊文、西里尔文）以及它是最常被请求的字体族之一而捆绑。自由许可证（Bitstream Vera / 公共领域补充）；文本包含在 [`app/src/main/assets/fonts/DEJAVU-LICENSE.txt`](./app/src/main/assets/fonts/DEJAVU-LICENSE.txt)。
- **biber 运行时**（仅 `thesis` 版本，`app/src/thesis/`）：交叉编译的 Perl 5.36.3 + XS 链（Text::BibTeX/btparse、XML::LibXML/XSLT 等）以及 **biber 2.17**。biber 和 Perl 是自由软件（**Artistic/GPL**）；这就是运行时仅随 GPLv3 的 `thesis` 版本提供而不随 `core` 提供的原因。
- **LaTeX/TeX TextMate 语法**（`app/src/main/assets/textmate/latex/`）：`LaTeX.tmLanguage.json`、`TeX.tmLanguage.json` 和 `language-configuration.json` 来自 **[jlelong/vscode-latex-basics](https://github.com/jlelong/vscode-latex-basics)**，采用 **MIT 许可证**。版权所有 © jlelong/vscode-latex-basics 贡献者。完整文本：[`app/src/main/assets/textmate/latex/LICENSE-vscode-latex-basics.txt`](./app/src/main/assets/textmate/latex/LICENSE-vscode-latex-basics.txt)。最小改动（MIT 允许）：在 `TeX.tmLanguage.json` 中移除了模式 `(?<=^\s*)`（`\if…\fi` 规则中的可变长度后行断言），因为 sora-editor 使用的 `joni` 正则引擎（Java 版 Oniguruma 移植） —— 与 VS Code 中的 Oniguruma 不同 —— 不支持可变长度后行断言，否则会破坏整个语法高亮。
- **sora-editor**（编辑器视图）是一个依赖项（LGPL v2.1），**未修改该库** —— 符合 LGPL。
- **编辑器配色方案**（`app/src/main/assets/textmate/themes/`）：“Quiet Light”（浅色）和“Darcula”（深色）来自 sora-editor 示例资源 / 底层 VS Code 主题，并以 TextMate JSON 格式加载。
