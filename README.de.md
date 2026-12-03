<p align="center">
  <img src="./docs/wordmark.png" alt="TeXslate" width="440">
</p>

<p align="center"><strong>Nativer LaTeX/XeTeX-Editor für Android — Tablet-first.</strong></p>

<p align="center">🇬🇧 <a href="./README.md">English</a> · 🇩🇪 <strong>Deutsch</strong> · 🇨🇳 <a href="./README.zh-CN.md">简体中文</a></p>

<p align="center"><a href="https://f-droid.org/packages/de.bgg_home.texslate/"><img src="https://fdroid.gitlab.io/artwork/badge/get-it-on-de.png" alt="Jetzt bei F-Droid" height="80"></a></p>

Schreibe LaTeX direkt auf dem Tablet und sieh das PDF live daneben entstehen —
ohne Terminal, ohne Cloud, ohne Begleit-PC. TeXslate vereint Editor, einen
**Compiler auf dem Gerät** und eine PDF-Vorschau in einer nativen Android-
Oberfläche, mit eingedeutschten Fehlermeldungen und einem **optionalen**
KI-Assistenten (eigener API-Schlüssel, standardmäßig aus).

Die App gibt es auf **Englisch (Standard), Deutsch und vereinfachtem Chinesisch**;
sie folgt automatisch deiner Gerätesprache.

![TeXslate: LaTeX-Editor mit Syntax-Hervorhebung links, Live-PDF-Vorschau rechts, Auto-Compile](./docs/screenshots-de/01-editor-vorschau.png)

_Split-View auf dem Tablet: links der LaTeX-Editor, rechts das live gerenderte PDF — ein echtes Mehrdatei-Projekt (`\input`), das den allgemeinen binomischen Lehrsatz per Induktion beweist, lokal über Tectonic kompiliert._

![TeXslate: \setmainfont löst gebündelte und System-Schriften über den Namen auf](./docs/screenshots-de/04-fonts-setmainfont.png)

_Schriften über den Namen: `\setmainfont{TeX Gyre Termes}` & Co. funktionieren einfach — gebündelte Latin Modern & TeX Gyre plus deine Android-Systemschriften, alle über den Namen auflösbar._

![TeXslate: LaTeX-Bausteine-Palette als Bottom-Sheet mit Kategorien Struktur, Umgebungen, Mathe](./docs/screenshots-de/palette.png)

_Touch-Palette: gängige Bausteine mit einem Tipp einfügen (Umgebungen, Mathe-Symbole, Struktur) — der Cursor landet automatisch an der richtigen Stelle._

![TeXslate: Projektbaum-Sidebar für Mehrdatei-Projekte](./docs/screenshots-de/02-datei-sidebar.png)

_Mehrdatei-Projekte: der Projektordner als Sidebar (Dateibaum), Dateiwechsel per Tipp — `\input` aus Unterordnern und `.bib` inklusive._

![TeXslate: optionaler KI-Assistent mit Vorschau-Bestätigung](./docs/screenshots-de/03-ki-assistent.png)

_Optionaler KI-Assistent (BYOK): markiere ein Stück LaTeX, das du nicht verstehst, und lass es dir Zeile für Zeile erklären (hier das Gauß-Integral). Er erklärt Quellcode — er ist kein allgemeiner Chatbot. Nichts wird gesendet, bevor du es im Vorschau-Dialog bestätigst._

## Funktionen

- **Editor** mit LaTeX-Syntax-Hervorhebung (TextMate-Grammatik) und einer Touch-
  Palette für gängige Bausteine, Umgebungen und Mathe-Symbole; der Cursor landet
  automatisch an der richtigen Stelle.
- **Compiler auf dem Gerät** (Tectonic/XeTeX) — kein Terminal, keine Cloud.
  Optionales **Auto-Compile** beim Tippen. Hilfsdateien bleiben zwischen den Läufen
  erhalten (spart bei Inhaltsverzeichnis und Querverweisen einen kompletten
  Durchlauf), Projektdateien werden nur kopiert, wenn sie sich geändert haben.
- **PDF-Vorschau** daneben (Tablet-Split-View mit verschiebbarem Trenner) oder als
  Tab auf schmalen Displays.
- **Tipp ins PDF, Cursor im Quelltext** (SyncTeX): Auf eine Stelle in der Vorschau
  tippen, und der Cursor springt in die Zeile, aus der sie gesetzt wurde — auch
  innerhalb eines umbrochenen Absatzes, wo die linke und die rechte Hälfte
  derselben gesetzten Zeile aus verschiedenen Quellzeilen stammen.
- **Schriften über den Namen**: `\setmainfont{…}` funktioniert offline — ein
  kuratierter Satz (Latin Modern Roman, TeX Gyre Termes/Pagella/Heros, **DejaVu
  Sans**) ist gebündelt und über den Namen auflösbar, ebenso deine
  Android-Systemschriften und jede `.otf`/`.ttf`, die du in den Schriften-Ordner der
  App legst. Fehlt eine Schrift, wird sie ersetzt statt den Compile abzubrechen —
  siehe [Dokumente vom PC](#dokumente-vom-pc).
- **Eingedeutschte Fehler**: die häufigsten TeX-Meldungen werden als kurze,
  verständliche Sätze in der UI-Sprache umformuliert; ein Tipp springt zur
  Fehlerzeile, und der Kasten lässt sich wegklicken, wenn man ihn gelesen hat.
- **Chinesisch und andere CJK-Sprachen**: `ctex` und `xeCJK` funktionieren. Vorlagen,
  die Windows-Schriften fest verdrahten (`SimSun`, `黑体`, `KaiTi`, `Microsoft YaHei`),
  werden mit den freien **Fandol**-Schriften aus dem TeX-Bundle gesetzt — es muss also
  keine CJK-Systemschrift auf dem Gerät liegen. Geprüft mit
  [CUMCMThesis](https://github.com/latexstudio/CUMCMThesis), der Vorlage des nationalen
  chinesischen Mathematik-Modellierungswettbewerbs.
- **Stichwortverzeichnis**: `\printindex` funktioniert — TeXslate erzeugt das
  Verzeichnis selbst (Unterpunkte, Sortierschlüssel, Seitenbereiche), weil die Engine
  kein `makeindex` mitbringt.
- **Mehrdatei-Projekte**: Projektordner-Sidebar (Dateibaum), Dateiwechsel per Tipp,
  `\input`/`\include` und Bibliografie (`bibtex`; `biblatex` mit `backend=bibtex`,
  oder `backend=biber` in der thesis-Edition — siehe [Editionen](#editionen)).
- **Editor-Komfort**: Suchen & Ersetzen (inkl. Regex), Gehe zu Zeile,
  **Dokument-Gliederung** (zu Abschnitten springen wie in Kile), Kommentar ein/aus
  für eine Zeile oder Auswahl, ein greifbarer Scroll-Griff.
- **Assistenten & Vorlagen**: Dokument- und Tabellen-Assistent, kuratierte Vorlagen
  (Beamer, Abschlussarbeit, Brief, Klausur) plus **eigene Vorlagen** — das aktuelle
  Dokument als benannte Vorlage speichern (offline, interner Speicher) und jederzeit
  laden oder löschen.
- **Teilen & Speichern**: das PDF und/oder den `.tex`-Quelltext teilen, das PDF
  exportieren, Dateien über das Storage Access Framework öffnen und speichern.
- **KI-Assistent (optional, Opt-in)**: eigener API-Schlüssel (**BYOK**) für
  Anthropic, OpenAI oder Google Gemini; Kontext ist eine Auswahl oder das ganze
  Dokument; **Rückfragen im Gespräch** (die letzten Runden werden mitgeschickt,
  damit das Modell den Zusammenhang behält); **„Fehler erklären"** direkt an jedem
  Compile-Fehler; Ergebnis einfügen/ersetzen oder kopieren. Vor jedem Aufruf ein
  verpflichtender Vorschau-Dialog. Schlüssel bleiben **lokal verschlüsselt**
  (Android Keystore). Die Kern-App funktioniert **vollständig offline**, und der
  Assistent antwortet in der UI-Sprache.
- **Über-Bildschirm** (Überlauf-Menü): Version, Entwickler, Lizenz und die
  gebündelten Open-Source-Komponenten.

## Dokumente vom PC

Die meisten `.tex`-Dateien sind für **pdfLaTeX auf einem Rechner** geschrieben,
TeXslate rechnet mit XeTeX. Die App gleicht diese Unterschiede selbst aus. Sie
ändert dabei **nie deine Datei**, sondern arbeitet auf einer Kopie für den einen
Compile-Lauf; jeder Eingriff wird gemeldet, und die Zeilennummern im Fehlerpanel
bleiben gültig.

| Was am PC anders ist | Was TeXslate tut |
|---|---|
| `Arial`, `Times New Roman`, `Calibri`, `Consolas` … sind nicht da | setzt eine passende mitgelieferte Familie ein (~60 Namen zugeordnet, unbekannte über eine Heuristik) |
| `\usepackage[latin1]{inputenc}` | blendet es aus — XeTeX liest ohnehin UTF-8 |
| Datei ist Latin-1-kodiert | wird richtig gelesen (vorher gingen Umlaute beim Speichern verloren) |
| `\usepackage[pdftex]{hyperref}` | stellt die Treiberoption auf `xetex` um |
| `Bild.PDF` im Dokument, `bild.pdf` auf der Platte | gleicht die Schreibweise an (Windows/macOS sind da unempfindlich, Android nicht) |
| `SimSun`, `黑体`, `KaiTi` … in einer chinesischen Vorlage | setzt mit den freien Fandol-Schriften aus dem TeX-Bundle — ohne CJK-Systemschrift |
| Schrift steckt in der **Dokumentklasse** statt im Text | wird dort ebenfalls ersetzt (viele Universitäts- und Journal-Klassen verdrahten Times New Roman fest) |
| `.eps`-Abbildungen | setzt einen beschrifteten Platzhalter — das Dokument kompiliert, nur die Bildstelle bleibt leer (EPS bräuchte Ghostscript). Liegt eine `.pdf` daneben, wird die genommen |

Geprüft an **18 echten Dokumenten** von CTAN, GitHub und arXiv — Artikel, Paper mit
Nebendateien, Beamer-Vortrag, Buch, Lebenslauf, Brief, Diagramme, die Journal-Klassen
von IEEE, Elsevier und der American Physical Society (REVTeX), AMS-Mathematik,
`biblatex` mit biber und Editionsphilologie (reledmac). Alle 18 kompilieren, keine
Abstürze. Die Sammlung läuft als Regressionstest mit, siehe
[`docs/CORPUS.md`](./docs/CORPUS.md).

## Warum

Es gibt keine Open-Source-Android-App, die Editor, PDF-Vorschau und einen
**XeTeX-fähigen Compiler auf dem Gerät, offline** in einer Oberfläche vereint.
LaTeX-Editoren für Android gibt es durchaus; was fehlt, ist die Kombination aus
*Open Source + kompiliert wirklich auf dem Gerät, ohne Cloud oder PC*:

- **Termux + TeX Live / Tectonic**: voll funktionsfähig, aber reine
  Terminal-Nutzung mit entsprechender Einstiegshürde.
- **VerbTeX** (der bekannteste direkte Vergleich): proprietär, und der Compile
  läuft immer woanders. Die kostenlose Version schickt dein Projekt in die
  Verbosus-**Cloud** (Konto + Internet nötig), und „VerbTeX Local" braucht einen
  Server, den du auf einem **PC im selben Netz** betreibst. Genau hier setzt
  TeXslate an.
- Reine Formel-Renderer (z. B. jlatexmath): keine vollständige Engine.

## Technik

| Komponente     | Technologie |
|----------------|-------------|
| UI             | Jetpack Compose (Kotlin), adaptive Layouts über `WindowSizeClass` |
| Editor         | [`sora-editor`](https://github.com/Rosemoe/sora-editor) — Syntax-Hervorhebung |
| Compiler       | [Tectonic](https://tectonic-typesetting.github.io/) (Rust, MIT) via `cargo-ndk` als `.so`, JNI-Brücke Rust ↔ Kotlin |
| PDF-Rendering  | Android `PdfRenderer` (eingebaut) |
| Dateizugriff   | Storage Access Framework (SAF), Teilen über `FileProvider` |
| KI-Assistent   | optional, BYOK — Anthropic · OpenAI · Gemini über `HttpURLConnection` (keine Netzwerk-Abhängigkeit); Schlüssel verschlüsselt via Android Keystore |

**ABI-Ziele:** `arm64-v8a` (echte Geräte) + `x86_64` (Emulator), jeweils als eigene
APK (ABI-Splits). `armeabi-v7a` (ältere 32-bit-Geräte) ist noch offen.

## Status

🧪 **Beta** — nutzbar auf echten Geräten (Galaxy Tab S8 Ultra, S9, S5e; Android 11
& 16). Roadmap und Meilensteine: siehe [`PROJECT.md`](./PROJECT.md).

- [x] **M0** — Machbarkeitsnachweis (Rust↔Kotlin-Brücke, erstes PDF lokal erzeugt)
- [x] **M1** — Basis-Editor + Compile-Schleife
- [x] **M2** — PDF-Vorschau + Tablet-Split-View
- [x] **M3** — Live-/Auto-Compile & UX
- [x] **Extras** — Assistenten & Vorlagen, PDF/`.tex` teilen, eingedeutschte Fehler, Schriften über den Namen
- [x] **MA — KI-Assistent** — optionaler BYOK-Assistent (Anthropic · OpenAI · Gemini), „Fehler erklären"
- [x] **M4** — Projektverwaltung (Mehrdatei, Bibliografie)
- [x] **ME** — Editor-Komfort (Suchen & Ersetzen, Gehe zu Zeile, Kommentar) + TeX-Branding
- [x] **MR** — Alpha-Releases: signierte APKs, auf drei Geräten geprüft; englische + deutsche UI
- [x] **MB — biber** — `biblatex` mit `backend=biber` läuft auf dem Gerät (thesis-Edition,
      cross-kompilierte Perl-Runtime + biber 2.17)
- [x] **MK — Fremde Dokumente** — Ersatzschriften, `inputenc`/Treiberoptionen, Latin-1,
      Dateinamen-Schreibweise, EPS-Platzhalter, Stichwortverzeichnis, CJK/Chinesisch;
      geprüft an 18 echten Dokumenten von CTAN, GitHub und arXiv auf drei Geräten
- [x] **M5** — F-Droid-Release ([f-droid.org](https://f-droid.org/packages/de.bgg_home.texslate/), Reproducible Build)
- [ ] **M6** — Play-Store-Release (optional)

> Der KI-Assistent ist **standardmäßig aus** und völlig optional. Nur wenn du ihn
> aktivierst und deinen eigenen API-Schlüssel hinterlegst, spricht die App mit einem
> externen Dienst (F-Droid-Anti-Feature `NonFreeNetwork`). Ohne ihn bleibt TeXslate
> vollständig offline und Open Source.

## Editionen

TeXslate baut aus einer Codebasis zwei Editionen (Gradle-Product-Flavors). Fixes
und Features liegen im gemeinsamen `main`-Sourceset, beide Editionen haben sie also;
der `thesis`-Flavor ergänzt nur biber.

- **core** — die Basis-App (~48 MB). Literaturverzeichnisse laufen über `bibtex`
  (`backend=bibtex`); ein Preflight erklärt das, falls ein Dokument biber verlangt.
  Keine gebündelten Binaries, F-Droid-kompatibel.
  Bauen: `installCoreDebug` / `assembleCoreRelease`.
- **thesis** — core plus gebündelte biber-Runtime (Perl 5.36.3 + XS + biber 2.17,
  cross-kompiliert für Android, ~14 MB), sodass `biblatex` mit `backend=biber` auf
  dem Gerät läuft. Bauen: `installThesisDebug` / `assembleThesisRelease`. Die
  Runtime-Binaries werden separat bereitgestellt, siehe
  [`app/src/thesis/README.md`](./app/src/thesis/README.md).

Die aktive Edition ist im Code als `BuildConfig.HAS_BIBER` verfügbar.

![TeXslate thesis-Edition: biblatex mit backend=biber auf dem Tablet kompiliert, mit sortiertem nummeriertem Literaturverzeichnis](./docs/screenshots-de/05-biblatex-biber.png)

_biber auf dem Tablet (thesis-Edition): die mitgelieferte Vorlage `Bibliografie (biber)` — `biblatex` mit `backend=biber`, `\textcite`/`\parencite` und ein sortiertes, nummeriertes Literaturverzeichnis, auf dem Gerät aufgelöst vom cross-kompilierten biber (Perl + biber 2.17)._

## 🧪 Beta-Tester:innen gesucht!

TeXslate läuft auf den Geräten des Entwicklers — jetzt braucht es **deine**. Wenn du
LaTeX schreibst und ein Android-Tablet oder -Phone hast, helfen fünf Minuten deiner
Zeit sehr:

1. Neueste APK von der [**Releases**](https://github.com/thobgg/TeXslate/releases)-Seite installieren (siehe unten).
2. Irgendein Dokument kompilieren — der erste Compile lädt einmalig das TeX-Bundle (~1–2 Min).
3. Sag uns, wie es lief: [**Tester-Feedback**](https://github.com/thobgg/TeXslate/issues/new?template=tester_feedback.yml)
   (zwei Minuten, kein Bug nötig) oder ein [**Bug-Report**](https://github.com/thobgg/TeXslate/issues/new?template=bug_report.yml).
   Für offene Fragen und Ideen gibt es [**Discussions**](https://github.com/thobgg/TeXslate/discussions).

Besonders wertvoll gerade: **Nicht-Samsung-Geräte**, Phones (das Tab-Layout ist
neuer als der Tablet-Split-View), Android 8–10 und echte Dokumente (Abschluss-
arbeiten, Beamer-Folien, `biblatex`-Literatur). Feedback auf Deutsch ist genauso
willkommen wie auf Englisch.

## Installation (Beta)

- **[F-Droid](https://f-droid.org/packages/de.bgg_home.texslate/)** — die core-Edition
  (alles außer biber), von F-Droid aus dem Quellcode gebaut und mit demselben Schlüssel
  signiert wie die Releases hier; ein Wechsel zwischen beiden geht ohne Neuinstallation.

Die Vollversion (mit biber) und alle Builds liegen auf der
[**Releases**](https://github.com/thobgg/TeXslate/releases)-Seite:

- **Tablet/Phone:** `…-arm64-v8a.apk` · **Emulator:** `…-x86_64.apk`
- **Auto-Updates:** dieses Repo als Quelle in [Obtainium](https://github.com/ImranR98/Obtainium)
  eintragen — der empfohlene Weg während der Beta.
- Voraussetzungen: **Android 8.0+**, „Installation aus unbekannten Quellen" erlauben.

> Der **erste Compile** lädt das TeX-Paket-Bundle einmalig übers Netz (~1–2 Min);
> ein Hinweis wird angezeigt. Danach arbeitet TeXslate vollständig offline.

## Nativer Build (Tectonic)

Die native Bibliothek (`rust/` → `libtexslate_native.so`) bettet den Tectonic-
Compiler ein. Tectonic braucht einen für Android cross-kompilierten C-Stack (ICU,
HarfBuzz, FreeType, graphite2, libpng, fontconfig) — wir nutzen **vcpkg** als
`TECTONIC_DEP_BACKEND`.

**Einmalige Einrichtung:**

```bash
# Rust + Android-Targets + cargo-ndk
rustup target add x86_64-linux-android aarch64-linux-android
cargo install cargo-ndk

# NDK: über Android Studio → SDK Manager → SDK Tools → „NDK (Side by side)"

# Host-Tools (Debian/Ubuntu)
sudo apt install -y cmake ninja-build pkg-config autoconf automake \
  libtool libtool-bin bison gperf autoconf-archive

# vcpkg + C-Stack für das gewünschte Android-Triplet (Beispiel: Emulator = x64-android)
export VCPKG_ROOT=~/.local/share/texslate/vcpkg
git clone https://github.com/microsoft/vcpkg "$VCPKG_ROOT" && "$VCPKG_ROOT"/bootstrap-vcpkg.sh
ANDROID_NDK_HOME=~/Android/Sdk/ndk/<version> "$VCPKG_ROOT"/vcpkg install --triplet x64-android \
  "harfbuzz[core,freetype,graphite2,icu,png]" freetype graphite2 icu libpng fontconfig
# für echte Tablets zusätzlich: --triplet arm64-android
```

**Build:**

```bash
./build-native.sh                    # x86_64 (Emulator)
./build-native.sh x86_64 arm64-v8a   # beide (arm64 braucht den arm64-android-Stack)
./gradlew :app:assembleDebug         # baut je eine APK pro ABI (ABI-Splits)
./gradlew :app:installDebug          # installiert die zum Gerät passende Variante
```

Das Skript legt `libtexslate_native.so` **und** `libc++_shared.so` in
`app/src/main/jniLibs/<abi>/` ab (HarfBuzz/ICU sind C++ und brauchen die NDK-
Laufzeit).

**ABI-Splits** erzeugen getrennte APKs pro Architektur (jede native Tectonic-Lib ist
~60 MB), z. B. `app-arm64-v8a-debug.apk` (~80 MB, fürs Tablet) und
`app-x86_64-debug.apk` (für den Emulator) unter `app/build/outputs/apk/debug/`.

> **Status:** `x86_64` (Emulator) und `arm64-v8a` (echte Geräte) sind gebaut und
> getestet — der arm64-Build läuft auf Galaxy Tab S8 Ultra, S9 (Android 16) und Tab
> S5e (Android 11), inklusive lokalem Compile. `armeabi-v7a` (32-bit) ist noch offen.

## Lizenz

TeXslate ist freie Software: Du kannst sie unter den Bedingungen der
[GNU General Public License](./LICENSE), wie von der Free Software Foundation
veröffentlicht, weitergeben und/oder verändern, entweder gemäß Version 3 der
Lizenz oder (nach deiner Wahl) jeder späteren Version (`GPL-3.0-or-later`).
Kompatibel mit Tectonic (MIT).
Der Quellcode bleibt frei; eine Play-Store-Verteilung bleibt erlaubt.

### Fremd-/gebündelte Bestandteile

- **biber-Runtime** (nur `thesis`-Edition, `app/src/thesis/`): eine cross-kompilierte
  Perl-5.36.3-+-XS-Kette (Text::BibTeX/btparse, XML::LibXML/XSLT, …) und **biber
  2.17**. biber und Perl sind freie Software (**Artistic/GPL**); deshalb wird die
  Runtime nur in der GPLv3-`thesis`-Edition mitgeliefert, nicht in `core`.
- **Gebündelte Schriften** (`app/src/main/assets/fonts/`): **Latin Modern Roman/Sans/Mono/Math**
  und **TeX Gyre Termes/Pagella/Heros** werden mitgeliefert, damit `\setmainfont{…}`,
  `\setsansfont{…}`, `\setmonofont{…}` und `\setmathfont{Latin Modern Math}` sie über den Namen auflösen. Sie stehen unter
  der **GUST Font License (LPPL-basiert)**; der Lizenztext liegt bei unter
  [`app/src/main/assets/fonts/GUST-FONT-LICENSE.txt`](./app/src/main/assets/fonts/GUST-FONT-LICENSE.txt).
- **DejaVu Sans** (`app/src/main/assets/fonts/DejaVuSans*.ttf`): mitgeliefert wegen
  der großen Zeichenabdeckung (Symbole, Griechisch, Kyrillisch) und weil es zu den
  am häufigsten verlangten Familien gehört. Freie Lizenz (Bitstream Vera /
  gemeinfreie Ergänzungen); der Text liegt bei unter
  [`app/src/main/assets/fonts/DEJAVU-LICENSE.txt`](./app/src/main/assets/fonts/DEJAVU-LICENSE.txt).
- **LaTeX/TeX-TextMate-Grammatik** (`app/src/main/assets/textmate/latex/`):
  `LaTeX.tmLanguage.json`, `TeX.tmLanguage.json` und `language-configuration.json`
  stammen von **[jlelong/vscode-latex-basics](https://github.com/jlelong/vscode-latex-basics)**
  unter der **MIT-Lizenz**. Copyright © jlelong/vscode-latex-basics-Beitragende.
  Volltext: [`app/src/main/assets/textmate/latex/LICENSE-vscode-latex-basics.txt`](./app/src/main/assets/textmate/latex/LICENSE-vscode-latex-basics.txt).
  Minimale Änderung (von MIT erlaubt): in `TeX.tmLanguage.json` wurde das Muster
  `(?<=^\s*)` (Look-behind variabler Länge in den `\if…\fi`-Regeln) entfernt, weil
  die von sora-editor genutzte `joni`-Regex-Engine (ein Java-Oniguruma-Port) — anders
  als Oniguruma in VS Code — Look-behind variabler Länge nicht unterstützt und sonst
  die gesamte Syntax-Hervorhebung bräche.
- **sora-editor** (Editor-View) ist eine Abhängigkeit (LGPL v2.1), **ohne die
  Bibliothek zu verändern** — LGPL-konform.
- **Editor-Farbschemata** (`app/src/main/assets/textmate/themes/`): „Quiet Light"
  (hell) und „Darcula" (dunkel) stammen aus den sora-editor-Beispiel-Assets / den
  zugrunde liegenden VS-Code-Themes und werden im TextMate-JSON-Format geladen.
