<p align="center">
  <img src="./docs/wordmark.png" alt="TeXslate" width="440">
</p>

<p align="center"><strong>Native LaTeX/XeTeX editor for Android — tablet-first.</strong></p>

<p align="center">🇬🇧 <strong>English</strong> · 🇩🇪 <a href="./README.de.md">Deutsch</a> · 🇨🇳 <a href="./README.zh-CN.md">简体中文</a></p>

<p align="center"><a href="https://f-droid.org/packages/de.bgg_home.texslate/"><img src="https://fdroid.gitlab.io/artwork/badge/get-it-on.png" alt="Get it on F-Droid" height="80"></a></p>

Write LaTeX right on your tablet and watch the PDF render live beside it — no
terminal, no cloud, no companion PC. TeXslate combines an editor, an **on-device**
compiler and a PDF preview in one native Android UI, with localized error output
and an **optional** AI assistant (bring your own API key, off by default).

The app ships in **English (default), German and Simplified Chinese**; it follows
your device language automatically.

![TeXslate: LaTeX editor with syntax highlighting on the left, live PDF preview on the right, auto-compile](./docs/screenshots/01-editor-vorschau.png)

_Split view on a tablet: the LaTeX editor on the left, the live-rendered PDF on the right — a real multi-file project (`\input`) proving the general binomial theorem by induction, compiled locally via Tectonic._

![TeXslate: \setmainfont resolves bundled and system fonts by name](./docs/screenshots/04-fonts-setmainfont.png)

_Fonts by name: `\setmainfont{TeX Gyre Termes}` and friends just work — bundled Latin Modern & TeX Gyre plus your Android system fonts, all resolvable by name._

![TeXslate: LaTeX insert palette as a bottom sheet with Structure, Environments, Math categories](./docs/screenshot-palette.jpg)

_Touch palette: insert common building blocks with one tap (environments, math symbols, structure) — the cursor lands in the right place automatically._

![TeXslate: project-tree sidebar for multi-file projects](./docs/screenshots/02-datei-sidebar.png)

_Multi-file projects: the project folder as a sidebar (file tree), switch files with a tap — `\input` from subfolders and `.bib` included._

![TeXslate: optional AI assistant with preview confirmation](./docs/screenshots/03-ki-assistent.png)

_Optional AI assistant (BYOK): select a piece of LaTeX you don't understand and have it explained line by line (here the Gaussian integral). It clarifies source code — it is not a general chatbot. Nothing is sent until you confirm in the preview dialog._

## Features

- **Editor** with LaTeX syntax highlighting (TextMate grammar) and a touch palette
  for common building blocks, environments and math symbols; the cursor lands in
  the right place automatically.
- **On-device compiler** (Tectonic/XeTeX) — no terminal, no cloud. Optional
  **auto-compile** as you type. Auxiliary files are kept between runs (saving a
  full pass for documents with a table of contents or cross-references), and
  project files are only copied when they have changed.
- **PDF preview** alongside (tablet split view with a draggable divider) or as a
  tab on narrow displays.
- **Tap the PDF, land in the source** (SyncTeX): tap a spot in the preview and the
  cursor jumps to the line it was typeset from — inside a wrapped paragraph too,
  where the left and the right half of one typeset line come from different source
  lines.
- **Fonts by name**: `\setmainfont{…}` works offline — a curated set (Latin
  Modern Roman, TeX Gyre Termes/Pagella/Heros, **DejaVu Sans**) is bundled and
  resolvable by name, as are your Android system fonts and any `.otf`/`.ttf` you
  drop into the app's font folder. Missing fonts are substituted instead of
  aborting the compile — see [Documents from your desktop](#documents-from-your-desktop).
- **Localized errors**: the most common TeX messages are rewritten as short,
  readable sentences in the UI language; tapping jumps to the error line, and the
  panel can be dismissed once you have read it.
- **Chinese and other CJK languages**: `ctex` and `xeCJK` work. Templates that
  hard-wire Windows fonts (`SimSun`, `黑体`, `KaiTi`, `Microsoft YaHei`) are typeset
  with the free **Fandol** fonts from the TeX bundle, so no CJK system font has to be
  present on the device. Verified with
  [CUMCMThesis](https://github.com/latexstudio/CUMCMThesis), the template of the
  Chinese national mathematical modeling contest.
- **Index**: `\printindex` works — TeXslate builds the index itself (sub-entries, sort
  keys, page ranges), because the engine ships no `makeindex`.
- **Multi-file projects**: project-folder sidebar (file tree), tap to switch files,
  `\input`/`\include` and bibliography (`bibtex`; `biblatex` with `backend=bibtex`,
  or `backend=biber` in the thesis edition — see [Editions](#editions)).
- **Editor comfort**: search & replace (incl. regex), go to line, **document
  outline** (jump to sections like in Kile), toggle comment for a line or a
  selection, a grabbable scroll thumb.
- **Wizards & templates**: document and table wizards, curated templates (Beamer,
  thesis, letter, exam) plus **your own templates** — save the current document as
  a named template (offline, internal storage) and reload or delete it anytime.
- **Share & save**: share the PDF and/or the `.tex` source, export the PDF, open
  and save files via the Storage Access Framework.
- **AI assistant (optional, opt-in)**: your own API key (**BYOK**) for Anthropic,
  OpenAI or Google Gemini; context is a selection or the whole document;
  **follow-up questions in a conversation** (the last rounds are included so the
  model keeps context); **“Explain error”** right on any compile error;
  insert/replace or copy the result. A mandatory preview dialog before every call.
  Keys stay **encrypted locally** (Android Keystore). The core app works
  **fully offline**, and the assistant replies in the UI language.
- **About screen** (overflow menu): version, developer, license and the bundled
  open-source components.

## Documents from your desktop

Most `.tex` files out there are written for **pdfLaTeX on a computer**, while
TeXslate runs XeTeX. The app bridges those differences itself. It never touches
**your file**: only the working copy for that one compile run is rewritten, every
change is reported, and line numbers in the error panel stay valid.

| What differs on the desktop | What TeXslate does |
|---|---|
| `Arial`, `Times New Roman`, `Calibri`, `Consolas` … are not there | substitutes a matching bundled family (~60 names mapped, unknown ones via a heuristic) |
| `\usepackage[latin1]{inputenc}` | skips it — XeTeX reads UTF-8 anyway |
| file is Latin-1 encoded | is read correctly (umlauts used to be lost on save) |
| `\usepackage[pdftex]{hyperref}` | switches the driver option to `xetex` |
| `Figure.PDF` in the document, `figure.pdf` on disk | matches the file name case (Windows/macOS ignore case, Android does not) |
| `SimSun`, `黑体`, `KaiTi` … in a Chinese template | typeset with the free Fandol fonts from the TeX bundle — no CJK system font needed |
| the font is hard-wired in the **document class**, not the text | substituted there as well (many university and journal classes hard-wire Times New Roman) |
| `.eps` figures | inserts a labelled placeholder — the document compiles, only the figure area stays empty (EPS would need Ghostscript). If a `.pdf` sits next to it, that one is used |

Verified against **18 real documents** from CTAN, GitHub and arXiv — articles,
papers with side files, a Beamer talk, a book, a CV, a letter, plots, the journal
classes of IEEE, Elsevier and the American Physical Society (REVTeX), AMS
mathematics, `biblatex` with biber, and critical editions (reledmac). All 18
compile, no crashes. The collection runs as a regression test, see
[`docs/CORPUS.md`](./docs/CORPUS.md).

## Why

There is no open-source Android app that combines an editor, a PDF preview and an
**on-device, offline, XeTeX-capable** compiler in one UI. LaTeX editors for
Android do exist — what is missing is the combination of *open source + compiles
truly on the device, without a cloud or a PC*:

- **Termux + TeX Live / Tectonic**: fully capable, but pure terminal use with a
  correspondingly high barrier to entry.
- **VerbTeX** (the best-known direct comparison): proprietary, and the compile
  always happens elsewhere. The free version sends your project to the Verbosus
  **cloud** (account + internet required), and “VerbTeX Local” needs a server you
  run on a **PC on the same network**. This is exactly where TeXslate comes in.
- Formula-only renderers (e.g. jlatexmath): they lack a full engine.

## Tech stack

| Component     | Technology |
|---------------|------------|
| UI            | Jetpack Compose (Kotlin), adaptive layouts via `WindowSizeClass` |
| Editor        | [`sora-editor`](https://github.com/Rosemoe/sora-editor) — syntax highlighting |
| Compiler      | [Tectonic](https://tectonic-typesetting.github.io/) (Rust, MIT) via `cargo-ndk` as an `.so`, JNI bridge Rust ↔ Kotlin |
| PDF rendering | Android `PdfRenderer` (built-in) |
| File access   | Storage Access Framework (SAF), sharing via `FileProvider` |
| AI assistant  | optional, BYOK — Anthropic · OpenAI · Gemini over `HttpURLConnection` (no networking dependency); keys encrypted via Android Keystore |

**ABI targets:** `arm64-v8a` (real devices) + `x86_64` (emulator), each as its own
APK (ABI splits). `armeabi-v7a` (older 32-bit devices) is still open.

## Status

🧪 **Beta** — usable on real devices (Galaxy Tab S8 Ultra, S9, S5e; Android 11 &
16). Roadmap and milestones: see [`PROJECT.md`](./PROJECT.md).

- [x] **M0** — proof of concept (Rust↔Kotlin bridge, first PDF produced locally)
- [x] **M1** — basic editor + compile loop
- [x] **M2** — PDF preview + tablet split view
- [x] **M3** — live/auto-compile & UX
- [x] **Extras** — wizards & templates, share PDF/`.tex`, localized errors, fonts by name
- [x] **MA — AI assistant** — optional BYOK assistant (Anthropic · OpenAI · Gemini), “Explain error”
- [x] **M4** — project management (multi-file, bibliography)
- [x] **ME** — editor comfort (search & replace, go to line, comment) + TeX branding
- [x] **MR** — alpha releases: signed APKs, verified on three devices; English + German UI
- [x] **MB — biber** — `biblatex` with `backend=biber` runs on the device (thesis
      edition, cross-compiled Perl runtime + biber 2.17)
- [x] **MK — Documents from elsewhere** — font substitution, `inputenc`/driver options,
      Latin-1, file name case, EPS placeholders, index, CJK/Chinese; verified against 18
      real documents from CTAN, GitHub and arXiv on three devices
- [x] **M5** — F-Droid release ([f-droid.org](https://f-droid.org/packages/de.bgg_home.texslate/), reproducible build)
- [ ] **M6** — Play Store release (optional)

> The AI assistant is **off by default** and entirely optional. Only if you enable
> it and add your own API key does the app talk to an external service (F-Droid
> anti-feature `NonFreeNetwork`). Without it, TeXslate stays fully offline and
> open-source.

## Editions

TeXslate builds from one codebase into two editions (Gradle product flavors). Fixes
and features live in the shared `main` source set, so both editions have them; the
`thesis` flavor only adds biber.

- **core** — the base app (~48 MB). Bibliographies use `bibtex` (`backend=bibtex`);
  a preflight explains this if a document requests biber. No bundled binaries,
  F-Droid-compatible. Build: `installCoreDebug` / `assembleCoreRelease`.
- **thesis** — core plus a bundled biber runtime (Perl 5.36.3 + XS + biber 2.17,
  cross-compiled for Android, ~14 MB), so `biblatex` with `backend=biber` runs
  on-device. Build: `installThesisDebug` / `assembleThesisRelease`. The runtime
  binaries are provided separately, see
  [`app/src/thesis/README.md`](./app/src/thesis/README.md).

The current edition is available in code as `BuildConfig.HAS_BIBER`.

![TeXslate thesis edition: biblatex with backend=biber compiled on the tablet, showing a sorted numeric bibliography](./docs/screenshots/05-biblatex-biber.png)

_biber on the tablet (thesis edition): the bundled `Bibliography (biber)` template — `biblatex` with `backend=biber`, `\textcite`/`\parencite` and a sorted numeric bibliography, resolved on-device by the cross-compiled biber (Perl + biber 2.17)._

## 🧪 Beta testers wanted!

TeXslate works on the developer's devices — now it needs **yours**. If you write
LaTeX and own an Android tablet or phone, five minutes of your time help a lot:

1. Install the latest APK from the [**Releases**](https://github.com/thobgg/TeXslate/releases) page (see below).
2. Compile any document — the first compile downloads the TeX bundle once (~1–2 min).
3. Tell us how it went: [**tester feedback**](https://github.com/thobgg/TeXslate/issues/new?template=tester_feedback.yml)
   (two minutes, no bug required) or a [**bug report**](https://github.com/thobgg/TeXslate/issues/new?template=bug_report.yml).
   For open questions and ideas there are [**Discussions**](https://github.com/thobgg/TeXslate/discussions).

Especially valuable right now: **non-Samsung devices**, phones (the tab layout is
newer than the tablet split view), Android 8–10, and real-world documents (theses,
Beamer decks, `biblatex` bibliographies). _Feedback auf Deutsch ist genauso
willkommen._

## Install (beta)

- **[F-Droid](https://f-droid.org/packages/de.bgg_home.texslate/)** — the core edition
  (everything except biber), built from source by F-Droid and signed with the same key
  as the releases here, so you can switch between both without reinstalling.

The full edition (with biber) and all builds are on the
[**Releases**](https://github.com/thobgg/TeXslate/releases) page:

- **Tablet/phone:** `…-arm64-v8a.apk` · **emulator:** `…-x86_64.apk`
- **Auto-updates:** add this repo as a source in [Obtainium](https://github.com/ImranR98/Obtainium)
  — the recommended install path during the beta.
- Requirements: **Android 8.0+**, allow “install from unknown sources”.

> The **first compile** downloads the TeX package bundle once over the network
> (~1–2 min); a hint is shown. After that TeXslate works fully offline.

## Native build (Tectonic)

The native library (`rust/` → `libtexslate_native.so`) embeds the Tectonic
compiler. Tectonic needs an Android cross-compiled C stack (ICU, HarfBuzz,
FreeType, graphite2, libpng, fontconfig) — we use **vcpkg** as
`TECTONIC_DEP_BACKEND`.

**One-time setup:**

```bash
# Rust + Android targets + cargo-ndk
rustup target add x86_64-linux-android aarch64-linux-android
cargo install cargo-ndk

# NDK: via Android Studio → SDK Manager → SDK Tools → "NDK (Side by side)"

# Host tools (Debian/Ubuntu)
sudo apt install -y cmake ninja-build pkg-config autoconf automake \
  libtool libtool-bin bison gperf autoconf-archive

# vcpkg + C stack for the desired Android triplet (example: emulator = x64-android)
export VCPKG_ROOT=~/.local/share/texslate/vcpkg
git clone https://github.com/microsoft/vcpkg "$VCPKG_ROOT" && "$VCPKG_ROOT"/bootstrap-vcpkg.sh
ANDROID_NDK_HOME=~/Android/Sdk/ndk/<version> "$VCPKG_ROOT"/vcpkg install --triplet x64-android \
  "harfbuzz[core,freetype,graphite2,icu,png]" freetype graphite2 icu libpng fontconfig
# for real tablets also: --triplet arm64-android
```

**Build:**

```bash
./build-native.sh                    # x86_64 (emulator)
./build-native.sh x86_64 arm64-v8a   # both (arm64 needs the arm64-android stack)
./gradlew :app:assembleDebug         # builds one APK per ABI (ABI splits)
./gradlew :app:installDebug          # installs the variant matching the device
```

The script places `libtexslate_native.so` **and** `libc++_shared.so` in
`app/src/main/jniLibs/<abi>/` (HarfBuzz/ICU are C++ and need the NDK runtime).

**ABI splits** produce separate APKs per architecture (each native Tectonic lib is
~60 MB), e.g. `app-arm64-v8a-debug.apk` (~80 MB, for the tablet) and
`app-x86_64-debug.apk` (for the emulator) under `app/build/outputs/apk/debug/`.

> **Status:** `x86_64` (emulator) and `arm64-v8a` (real devices) are built and
> tested — the arm64 build runs on Galaxy Tab S8 Ultra, S9 (Android 16) and Tab
> S5e (Android 11), including local compile. `armeabi-v7a` (32-bit) is still open.

## License

TeXslate is free software: you can redistribute it and/or modify it under the
terms of the [GNU General Public License](./LICENSE) as published by the Free
Software Foundation, either version 3 of the License, or (at your option) any
later version (`GPL-3.0-or-later`). Compatible with Tectonic (MIT). The source stays free; Play Store distribution remains permitted.

### Third-party / bundled assets

- **Bundled fonts** (`app/src/main/assets/fonts/`): **Latin Modern Roman/Sans/Mono/Math**
  and **TeX Gyre Termes/Pagella/Heros** are shipped so `\setmainfont{…}`,
  `\setsansfont{…}`, `\setmonofont{…}` and `\setmathfont{Latin Modern Math}` resolve them by name. They are licensed
  under the **GUST Font License (LPPL-based)**; the license text is included at
  [`app/src/main/assets/fonts/GUST-FONT-LICENSE.txt`](./app/src/main/assets/fonts/GUST-FONT-LICENSE.txt).
- **DejaVu Sans** (`app/src/main/assets/fonts/DejaVuSans*.ttf`): bundled for its wide
  character coverage (symbols, Greek, Cyrillic) and because it is one of the most
  frequently requested families. Free license (Bitstream Vera / public domain
  additions); the text is included at
  [`app/src/main/assets/fonts/DEJAVU-LICENSE.txt`](./app/src/main/assets/fonts/DEJAVU-LICENSE.txt).
- **biber runtime** (`thesis` edition only, `app/src/thesis/`): a cross-compiled
  Perl 5.36.3 + XS chain (Text::BibTeX/btparse, XML::LibXML/XSLT, …) and **biber
  2.17**. biber and Perl are free software (**Artistic/GPL**); this is why the
  runtime ships only in the GPLv3 `thesis` edition and not in `core`.
- **LaTeX/TeX TextMate grammar** (`app/src/main/assets/textmate/latex/`):
  `LaTeX.tmLanguage.json`, `TeX.tmLanguage.json` and `language-configuration.json`
  come from **[jlelong/vscode-latex-basics](https://github.com/jlelong/vscode-latex-basics)**
  under the **MIT license**. Copyright © jlelong/vscode-latex-basics contributors.
  Full text: [`app/src/main/assets/textmate/latex/LICENSE-vscode-latex-basics.txt`](./app/src/main/assets/textmate/latex/LICENSE-vscode-latex-basics.txt).
  Minimal change (permitted by MIT): in `TeX.tmLanguage.json` the pattern
  `(?<=^\s*)` (variable-length look-behind in the `\if…\fi` rules) was removed
  because the `joni` regex engine used by sora-editor (a Java Oniguruma port) —
  unlike Oniguruma in VS Code — does not support variable-length look-behind and
  would otherwise break the entire syntax highlighting.
- **sora-editor** (editor view) is a dependency (LGPL v2.1), **without modifying
  the library** — LGPL-compliant.
- **Editor color schemes** (`app/src/main/assets/textmate/themes/`): “Quiet Light”
  (light) and “Darcula” (dark) come from the sora-editor sample assets / the
  underlying VS Code themes and are loaded in TextMate JSON format.

