#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Copyright (C) 2026 Thomas Bugge
#
# Baut die native Rust/Tectonic-Bibliothek (libtexslate_native.so) für Android
# und legt sie samt libc++_shared.so unter app/src/main/jniLibs/<abi>/ ab.
#
# Voraussetzungen (einmalig einrichten — siehe README, Abschnitt "Native Build"):
#   - Rust + Android-Targets:  rustup target add x86_64-linux-android aarch64-linux-android
#   - cargo-ndk:               cargo install cargo-ndk
#   - Android NDK (via Android Studio SDK Manager)
#   - vcpkg unter $VCPKG_ROOT (Default: ~/.local/share/texslate/vcpkg, sonst ~/vcpkg),
#     mit dem C-Stack für das jeweilige
#     Android-Triplet gebaut, z.B. für x64-android:
#       vcpkg install --triplet x64-android \
#         "harfbuzz[core,freetype,graphite2,icu,png]" freetype graphite2 icu libpng fontconfig
#   - Host-Tools: cmake ninja pkg-config autoconf automake libtool(-bin) bison gperf autoconf-archive perl
#
# Aufruf:
#   ./build-native.sh                 # Default-ABI: x86_64 (Emulator)
#   ./build-native.sh x86_64 arm64-v8a  # mehrere ABIs (arm64 braucht den arm64-android-vcpkg-Stack!)

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
JNILIBS="$PROJECT_DIR/app/src/main/jniLibs"

# ── ABIs aus Argumenten, sonst Default x86_64 ────────────────────────────────
ABIS=("$@")
[ ${#ABIS[@]} -eq 0 ] && ABIS=("x86_64")

# ── Toolchain-Env ────────────────────────────────────────────────────────────
[ -f "$HOME/.cargo/env" ] && source "$HOME/.cargo/env"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
# NDK-Version aus app/build.gradle.kts lesen statt "die neueste nehmen": sind
# mehrere NDKs installiert, linkt der Rust-Teil sonst gegen ein anderes NDK als
# der Buildserver (Rezept-Feld `ndk:`) — und der Reproducible-Build-Vergleich
# scheitert an einer .so, die sich nur in der Toolchain unterscheidet.
NDK_PINNED="$(sed -n 's/^[[:space:]]*ndkVersion[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' \
              "$PROJECT_DIR/app/build.gradle.kts" | head -1)"
if [ -z "${ANDROID_NDK_HOME:-}" ]; then
  if [ -n "$NDK_PINNED" ] && [ -d "$ANDROID_HOME/ndk/$NDK_PINNED" ]; then
    export ANDROID_NDK_HOME="$ANDROID_HOME/ndk/$NDK_PINNED"
  else
    echo "FEHLER: NDK $NDK_PINNED (aus app/build.gradle.kts) nicht unter $ANDROID_HOME/ndk/" >&2
    echo "        Per SDK-Manager nachinstallieren oder ANDROID_NDK_HOME selbst setzen." >&2
    exit 1
  fi
fi
# Default: XDG-Datenverzeichnis (~/.local/share/texslate/vcpkg). Der alte Ort
# ~/vcpkg wird weiter akzeptiert, damit bestehende Arbeitsplätze nichts merken.
if [ -z "${VCPKG_ROOT:-}" ]; then
  if [ -d "$HOME/.local/share/texslate/vcpkg" ]; then
    VCPKG_ROOT="$HOME/.local/share/texslate/vcpkg"
  else
    VCPKG_ROOT="$HOME/vcpkg"
  fi
fi
export VCPKG_ROOT
# ⚠️ Zieht VCPKG_ROOT um, halten die Build-Skripte von Cargo ihre alten
# -L-Pfade fest (cargo:rustc-link-search im gecachten `output`) und das Linken
# scheitert mit „unable to find library -lbz2" o.ä. Dann einmal:
#   rm -rf rust/target/*/release/build/tectonic_bridge_* rust/target/*/release/build/tectonic_engine_*
export TECTONIC_DEP_BACKEND="vcpkg"

NDK_SYSROOT_LIB="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib"

echo "NDK:        $ANDROID_NDK_HOME"
echo "VCPKG_ROOT: $VCPKG_ROOT"
echo "ABIs:       ${ABIS[*]}"

# ── Engine-Fix (XeTeX print_glyph_name) ──────────────────────────────────────
# tectonic_engine_xetex' print_glyph_name() gibt einen INNEREN Zeiger frei: die
# Druckschleife schiebt `s` weiter (print_char(*s++)), danach freeGlyphName(s).
# glibc (Desktop) toleriert dieses fehlerhafte free(); Androids Scudo-Allocator
# bricht mit SIGABRT ab ("misaligned pointer when deallocating") -> JEDER Compile,
# der \XeTeXglyphname erreicht (u.a. unicode-math), reisst die App mit. Wir patchen
# die vendored Crate-Quelle idempotent vor dem cargo-Build (Fix: ueber eine Kopie
# drucken, den Original-Zeiger freigeben).
# ── Bridge-Fix (doppeltes Schliessen einer Ausgabe) ──────────────────────────
# tectonic_bridge_core::CoreBridgeState::output_close macht
#   let mut oh = self.output_handles[id.idx()].take().unwrap();
# Schliesst die C-Seite dieselbe Ausgabe ZWEIMAL, ist take() None -> unwrap()
# panickt. Der Aufruf kommt aus dem extern "C"-Callback ttbc_output_close, also
# darf der Panic nicht entwinden: Rust bricht sofort ab (panic_cannot_unwind ->
# SIGABRT), die App ist weg und KEIN catch_unwind der Welt faengt das.
# Reproduziert mit dem REVTeX/APS-Beispiel (Physik) samt .eps-Abbildungen:
# dvipdfmx schliesst auf dem Fehlerpfad in pdf_obj_reset_global_state doppelt.
# Wir machen das zweite Schliessen zum No-Op.
patch_bridge_double_close() {
  local f
  f="$(ls -d "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_bridge_core-*/src/lib.rs 2>/dev/null | head -1 || true)"
  if [ -z "$f" ]; then
    echo "  double-close-Fix: Quelle noch nicht im cargo-Cache (kommt beim ersten Build)."
    return 0
  fi
  if grep -q 'double-close fix' "$f"; then
    echo "  double-close-Fix: bereits angewandt."
    return 0
  fi
  # (a) Doppeltes take() abfangen …
  perl -0777 -pi -e 's#let mut oh = self\.output_handles\[id\.idx\(\)\]\.take\(\)\.unwrap\(\);#/* double-close fix */\n        let mut oh = match self.output_handles.get_mut(id.idx()).and_then(|s| s.take()) { Some(h) => h, None => return false };#' "$f"
  # (b) … und die FFI-Grenze selbst absichern: ein Panic, der aus einer
  #     extern "C"-Funktion entkommen will, beendet den Prozess sofort
  #     (panic_cannot_unwind). Egal was drinnen schiefgeht – hier ist Schluss.
  perl -0777 -pi -e 's#\{\n    match handle \{\n        Some\(handle\) => libc::c_int::from\(es\.output_close\(handle\)\),\n        None => 0, // This is/was the behavior of close_file\(\) in C\.\n    \}\n\}#{\n    // double-close fix: no panic may cross this extern "C" boundary\n    std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| match handle {\n        Some(handle) => libc::c_int::from(es.output_close(handle)),\n        None => 0,\n    }))\n    .unwrap_or(1)\n}#' "$f"
  if grep -q 'double-close fix' "$f"; then
    echo "  double-close-Fix: angewandt -> $f"
    rm -rf "$PROJECT_DIR"/rust/target/*/release/build/tectonic_bridge_core-* \
           "$PROJECT_DIR"/rust/target/*/release/deps/*tectonic_bridge_core* 2>/dev/null || true
  else
    echo "  double-close-Fix: Muster nicht gefunden (Crate-Version geaendert?) -> BITTE PRUEFEN"
  fi
}

patch_xetex_print_glyph_name() {
  local f
  f="$(ls -d "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_engine_xetex-*/xetex/xetex-ext.c 2>/dev/null | head -1 || true)"
  if [ -z "$f" ]; then
    echo "  print_glyph_name-Fix: Quelle noch nicht im cargo-Cache (kommt beim ersten Build; einfach erneut aufrufen)."
    return 0
  fi
  if grep -q 'SCUDO print_glyph_name fix' "$f"; then
    echo "  print_glyph_name-Fix: bereits angewandt."
    return 0
  fi
  perl -0777 -pi -e 's#\n([ \t]*)while \(len-- > 0\)\n[ \t]*print_char\(\*s\+\+\);#\n${1}{ /* SCUDO print_glyph_name fix: print via copy, free the original pointer (Android/Scudo aborts on the interior free) */ const char* p = s; while (len-- > 0) print_char(*p++); }#' "$f"
  if grep -q 'SCUDO print_glyph_name fix' "$f"; then
    echo "  print_glyph_name-Fix: angewandt -> $f"
    # cargo erkennt Aenderungen im Registry-Cache NICHT per mtime -> Neubau der
    # Crate erzwingen, damit die gepatchte C-Datei neu kompiliert wird.
    rm -rf "$PROJECT_DIR"/rust/target/*/release/build/tectonic_engine_xetex-* \
           "$PROJECT_DIR"/rust/target/*/release/deps/*tectonic_engine_xetex* 2>/dev/null || true
  else
    echo "  WARN: print_glyph_name-Fix nicht angewandt (Quelltext der Crate abweichend?)."
  fi
}
# ── Bundle-Fix (beschaedigte Dateien im Cache nach Verbindungsabbruch, #20) ───
# tectonic_bundles 0.4.1 laedt jede Bundle-Datei mit bis zu drei Versuchen, leert
# den Puffer zwischen den Versuchen aber nicht: bricht ein Download mittendrin ab
# und gelingt der naechste, landet "halbe Datei + ganze Datei" im Cache – ohne
# Laengenpruefung und fuer immer (der Cache nimmt vorhandene Dateien ungeprueft).
# Danach scheitert jeder Lauf, z.B. mit "Missing number" beim Einlesen von
# UnicodeData.txt oder "Font ... not loadable". Wir
#   (a) leeren den Puffer vor jedem Versuch (wie upstream ab 0.4.2 fuer itar),
#   (b) werten eine falsche Laenge als fehlgeschlagenen Versuch,
#   (c) verwerfen Cache-Dateien, deren Groesse nicht zum Bundle-Index passt, damit
#       bereits beschaedigte Caches sich beim naechsten Lauf selbst reparieren.
patch_bundles_retry_buffer() {
  local d
  d="$(ls -d "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_bundles-*/src 2>/dev/null | head -1 || true)"
  if [ -z "$d" ]; then
    echo "  retry-buffer-Fix: Quelle noch nicht im cargo-Cache."
    return 0
  fi
  if grep -q 'retry-buffer fix' "$d/itar.rs" && grep -q 'cache-length fix' "$d/cache.rs"; then
    echo "  retry-buffer-Fix: bereits angewandt."
    return 0
  fi
  # (a) Puffer vor jedem Versuch leeren – itar (unser Weg) und ttb_net.
  perl -0777 -pi -e 's#(// Get file with retries\n[ \t]*for i in 0\.\.NET_RETRY_ATTEMPTS \{\n)#$1            v.clear(); // retry-buffer fix: drop the partial data of a failed attempt\n#' "$d/itar.rs" "$d/ttb_net.rs"
  # (b) falsche Laenge = fehlgeschlagener Versuch (nur itar kennt die Laenge).
  perl -0777 -pi -e "$(cat <<'PERL'
s#match stream\.read_to_end\(&mut v\) \{\n([ \t]*)Ok\(_\) => \{\}#match stream.read_to_end(&mut v) {\n$1Ok(_) => {\n$1    // retry-buffer fix: a body of the wrong length is a failed attempt\n$1    if v.len() != info.length {\n$1        tt_warning!(status, "incomplete download of \\"{}\\" ({} of {} bytes) ({}/{NET_RETRY_ATTEMPTS})", info.name, v.len(), info.length, i+1);\n$1        thread::sleep(Duration::from_millis(NET_RETRY_SLEEP_MS));\n$1        continue;\n$1    }\n$1}#
PERL
)" "$d/itar.rs"
  # (c) Cache-Dateien gegen die Laenge aus dem Index pruefen.
  perl -0777 -pi -e 's#(    /// Return the name of this file\n    fn name\(&self\) -> &str;\n)#$1\n    /// cache-length fix: exact size of this file in the bundle, if the index knows it.\n    fn expected_len(&self) -> Option<u64> {\n        None\n    }\n#' "$d/lib.rs"
  perl -0777 -pi -e 's#(impl FileInfo for ItarFileInfo \{\n)#$1    // cache-length fix\n    fn expected_len(&self) -> Option<u64> {\n        Some(self.length as u64)\n    }\n#' "$d/itar.rs"
  perl -0777 -pi -e 's#        OpenResult::Ok\(\(target\.exists\(\), info\)\)#        // cache-length fix: a cached file whose size differs from the index is\n        // damaged (interrupted download) -> drop it so that it is fetched again.\n        let mut in_cache = target.exists();\n        if in_cache {\n            if let (Some(want), Ok(meta)) = (info.expected_len(), fs::metadata(&target)) {\n                if meta.len() != want {\n                    let _ = fs::remove_file(&target);\n                    in_cache = false;\n                }\n            }\n        }\n        OpenResult::Ok((in_cache, info))#' "$d/cache.rs"
  echo "  retry-buffer-Fix: angewandt -> $d"
  rm -rf "$PROJECT_DIR"/rust/target/*/release/build/tectonic_bundles-* \
         "$PROJECT_DIR"/rust/target/*/release/deps/*tectonic_bundles* 2>/dev/null || true
}
# ── Bundle-Fix (halb geladenes Bundle-Verzeichnis, #21) ─────────────────────
# tectonic_bundles 0.4.1 laedt bei jedem Lauf zuerst das Verzeichnis (Index) des
# Bundles aus dem Netz, um dessen Pruefsumme zu lesen. Reisst dieser Abruf
# mittendrin ab (gedrosselter oder blockierter Server), bleiben die bis dahin
# gelesenen Zeilen im Speicher stehen und der Index gilt als geladen. Der Cache
# liest seinen vollstaendigen Index dann nicht mehr ein, und Dateien, die laengst
# im Cache liegen, gelten als nicht vorhanden ("File `article.cls' not found").
# Ganz ohne Netz tritt das nicht auf (der Abruf scheitert vor der ersten Zeile).
# Wir uebernehmen den Index erst, wenn er vollstaendig gelesen ist.
patch_bundles_partial_index() {
  local d
  d="$(ls -d "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_bundles-*/src 2>/dev/null | head -1 || true)"
  if [ -z "$d" ]; then
    echo "  partial-index-Fix: Quelle noch nicht im cargo-Cache."
    return 0
  fi
  if grep -q 'partial-index fix' "$d/itar.rs"; then
    echo "  partial-index-Fix: bereits angewandt."
    return 0
  fi
  perl -0777 -pi -e 's#        self\.content\.clear\(\);\n(\n        for line in BufReader::new\(reader\)\.lines\(\) \{.*?\n)                self\.content\.insert\((.*?\n        \}\n)        Ok\(\(\)\)\n#        // partial-index fix: fill a fresh map and take it over only when the\n        // whole index was read; an interrupted download must not leave a\n        // half-filled index behind that counts as initialized.\n        let mut content = HashMap::new();\n$1                content.insert($2        self.content = content; // partial-index fix\n        Ok(())\n#s' "$d/itar.rs"
  echo "  partial-index-Fix: angewandt -> $d"
  rm -rf "$PROJECT_DIR"/rust/target/*/release/build/tectonic_bundles-* \
         "$PROJECT_DIR"/rust/target/*/release/deps/*tectonic_bundles* 2>/dev/null || true
}
# ── Bundle-Fix (Cache zuerst: kein Netzabruf, solange nichts fehlt, #21) ─────
# tectonic_bundles 0.4.1 holt bei JEDEM Lauf die Pruefsumme des Bundles vom
# Server und laedt dafuer das ganze Verzeichnis (Index, 1,3 MB). Bei gutem Netz
# kostet das Zeit und Datenvolumen; bleibt die Verbindung stehen (gedrosselter
# Server), wartet jeder Lauf 30 s, obwohl alle Dateien im Cache liegen. Wir
#   (a) fragen den Server beim Oeffnen nicht mehr, wenn die Pruefsumme des
#       Bundles schon im Cache steht,
#   (b) holen stattdessen erst unmittelbar vor dem ersten Download eines Laufs
#       den aktuellen Index samt Pruefsumme (wie upstream beim Oeffnen). Liefert
#       der Server inzwischen ein anderes Bundle, stellt sich der Cache darauf
#       um (neuer Index, neue Pruefsumme, eigenes Datenverzeichnis). Scheitert
#       der Abgleich, geht es wie upstream mit dem Index aus dem Cache weiter:
#       ueber eine gedrosselte Verbindung kommt eine kleine Datei oft noch durch,
#   (c) brechen nach einem gescheiterten Datei-Download die weiteren Downloads
#       desselben Laufs sofort ab, statt fuer jede Datei erneut auf die
#       Zeitgrenze zu warten,
#   (d) verwerfen einen leeren, unlesbaren oder abgeschnittenen Index im Cache (er wuerde jetzt
#       alle Dateien dauerhaft verstecken) und laden ihn neu; eine unlesbare
#       Pruefsummen-Datei zaehlt als nicht vorhanden,
#   (e) bauen in itar.rs die Verbindung vor dem Bereichsabruf auf; bisher tat das
#       nur der Index-Abruf, der jetzt entfallen kann (sonst unwrap auf None).
# Bekannte Grenze: Ein Bundle-Wechsel auf dem Server faellt erst auf, wenn eine
# Datei fehlt, die der Index im Cache kennt. Eine Datei, die es nur im neuen
# Bundle gibt, wird bis dahin nicht gefunden (upstream merkt es beim Oeffnen).
# Die perl-Zeilen sind mit einem Hilfsskript aus den woertlichen Quelltextstellen
# erzeugt; jede Datei hat ihre eigene Sperre, damit ein abgebrochener Lauf nichts
# doppelt einsetzt.
patch_bundles_cache_first() {
  local d
  d="$(ls -d "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_bundles-*/src 2>/dev/null | head -1 || true)"
  if [ -z "$d" ]; then
    echo "  cache-first-Fix: Quelle noch nicht im cargo-Cache."
    return 0
  fi
  if grep -q 'cache-first fix' "$d/cache.rs" && grep -q 'cache-first fix' "$d/itar.rs"; then
    echo "  cache-first-Fix: bereits angewandt."
    return 0
  fi
  if ! grep -q 'cache-first fix' "$d/cache.rs"; then
    perl -0777 -pi -e "$(cat <<'PERL'
s#                        Some\(\n                            DigestData::from_str\(&digest_text\)\n                                \.with_context\(\|\| format!\("while parsing hash `\{digest_text\}`"\)\)\?,\n                        \)\n#                        // cache-first fix: an unreadable hash file (unclean shutdown,\n                        // full storage) counts as no hash; it is fetched and written again.\n                        DigestData::from_str(&digest_text).ok()\n#;
s#    bundle_hash: DigestData,\n\}\n#    bundle_hash: DigestData,\n\n    /// cache-first fix: where the bundle hash is stored, whether the bundle was\n    /// compared with the server during this run, and whether the network\n    /// already failed during this run.\n    hash_file: PathBuf,\n    digest_checked: bool,\n    net_failed: bool,\n}\n#;
s#        let live_hash = bundle\.get_digest\(\);\n#        // cache-first fix: with a known bundle, do not touch the network here.\n        // The bundle is compared with the server only when a file must be fetched.\n        let digest_checked = saved_hash.is_none();\n        let live_hash = if saved_hash.is_some() {\n            Err(tectonic_errors::anyhow::anyhow!("digest check deferred"))\n        } else {\n            bundle.get_digest()\n        };\n#;
s#            cache_root,\n            bundle_hash,\n        \};\n#            cache_root,\n            bundle_hash,\n            hash_file, // cache-first fix\n            digest_checked,\n            net_failed: false,\n        };\n#;
s#            self\.bundle\n                \.initialize_index\(&mut file\)\n                \.with_context\(\|\| format!\("while inititalizing index using cached \{target:\?\}"\)\)\?;\n        \} else \{\n#            // cache-first fix: an empty or unreadable cached index would hide every\n            // file for good, now that the index is no longer fetched on each run:\n            // drop it and fetch it again.\n            let usable = self.bundle.initialize_index(&mut file).is_ok()\n                && self.bundle.index().is_initialized();\n            if !usable {\n                drop(file);\n                fs::remove_file(&target)\n                    .with_context(|| format!("while removing unusable index {target:?}"))?;\n                return self.ensure_index();\n            }\n        } else {\n            if self.net_failed {\n                bail!("no connection to the TeX bundle server (an earlier download in this run failed)");\n            }\n#;
s#    \/\/\/ Get a FileInfo from a name\.\n#    /// cache-first fix: fetch the current index from the server and compare the\n    /// bundle hash with the one our cache belongs to. If the server now serves\n    /// a different bundle, switch the cache over to it, as upstream does when\n    /// the bundle is opened. Files already read in this run stay as they are.\n    fn check_live_bundle(&mut self) -> Result<()> {\n        let tmp = self.cache_root.join(format!(\n            "data/{}.index-live-pid{}",\n            self.bundle_hash,\n            process::id()\n        ));\n        let res = self.check_live_bundle_inner(&tmp);\n        let _ = fs::remove_file(&tmp);\n        if res.is_err() {\n            // The index in memory may already be the one from the server while\n            // the cache still belongs to the old bundle: go back to the cached one.\n            let cached = self\n                .cache_root\n                .join(format!("data/{}.index", self.bundle_hash));\n            let restored = match File::open(&cached) {\n                Ok(mut f) => self.bundle.initialize_index(&mut f).is_ok(),\n                Err(_) => false,\n            };\n            if !restored {\n                self.net_failed = true;\n            }\n        }\n        res\n    }\n\n    fn check_live_bundle_inner(&mut self, tmp: &Path) -> Result<()> {\n        {\n            let mut reader = self\n                .bundle\n                .get_index_reader()\n                .context("while getting index reader")?;\n            let mut file = File::create(tmp)\n                .with_context(|| format!("while creating index {tmp:?} in cache"))?;\n            io::copy(&mut reader, &mut file)\n                .context("while downloading the bundle index from the server")?;\n        }\n        let mut file =\n            File::open(tmp).with_context(|| format!("while opening index {tmp:?} in cache"))?;\n        self.bundle\n            .initialize_index(&mut file)\n            .context("while reading the index from the server")?;\n        drop(file);\n\n        let live = self.bundle.get_digest()?;\n        if live != self.bundle_hash {\n            ensure_dir!(&self.cache_root.join(format!("data/{live}")));\n            let target = self.cache_root.join(format!("data/{live}.index"));\n            fs::rename(tmp, &target)\n                .with_context(|| format!("while renaming index {tmp:?} to {target:?} in cache"))?;\n            // Write the new hash next to the old one and move it into place, so\n            // that a failed write cannot leave an empty hash file behind.\n            let hash_tmp = self\n                .hash_file\n                .with_extension(format!("tmp-pid{}", process::id()));\n            file_create_write(&hash_tmp, |f| writeln!(f, "{}", &live.to_string()))\n                .with_context(|| format!("while writing bundle hash to {hash_tmp:?}"))?;\n            fs::rename(&hash_tmp, &self.hash_file)\n                .with_context(|| format!("while updating bundle hash in {:?}", self.hash_file))?;\n            self.bundle_hash = live;\n        } else {\n            // Same bundle: keep the index just fetched. This also repairs a\n            // cached index that was cut short by an unclean shutdown.\n            let target = self\n                .cache_root\n                .join(format!("data/{}.index", self.bundle_hash));\n            fs::rename(tmp, &target)\n                .with_context(|| format!("while renaming index {tmp:?} to {target:?} in cache"))?;\n        }\n        Ok(())\n    }\n\n    /// Get a FileInfo from a name.\n#;
s#    fn get_fileinfo\(&mut self, name: &str\) -> OpenResult<\(bool, T::InfoType\)> \{\n        if let Err\(e\) = self\.ensure_index\(\) \{\n            return OpenResult::Err\(e\);\n        \};\n#    fn get_fileinfo(&mut self, name: &str) -> OpenResult<(bool, T::InfoType)> {\n        if let Err(e) = self.ensure_index() {\n            // cache-first fix: without an index nothing can be found in this run;\n            // do not download it again for every further file.\n            self.net_failed = true;\n            return OpenResult::Err(e);\n        };\n#;
s#        \/\/ Get the file\.\n        let mut handle = match self\.bundle\.open_fileinfo\(&info, status\) \{\n            OpenResult::Ok\(c\) => c,\n            OpenResult::Err\(e\) => return OpenResult::Err\(e\),\n#        // cache-first fix: after a network failure, do not wait for the timeout\n        // again for every further file of this run.\n        if self.net_failed {\n            return OpenResult::Err(tectonic_errors::anyhow::anyhow!(\n                "no connection to the TeX bundle server (an earlier download in this run failed)"\n            ));\n        }\n        // Before the first download of a run, make sure the server still serves\n        // the bundle our cache belongs to (one attempt per run).\n        let (info, target) = if self.digest_checked {\n            (info, target)\n        } else {\n            self.digest_checked = true;\n            match self.check_live_bundle() {\n                Ok(()) => {\n                    // The index in memory is now the one from the server: look\n                    // the file up again and work out where it belongs.\n                    let name = info.name().to_owned();\n                    let info = match self.bundle.search(&name) {\n                        Some(i) => i,\n                        None => return OpenResult::NotAvailable,\n                    };\n                    let target = self.get_file_path(&info);\n                    if let Err(e) = fs::create_dir_all(target.parent().unwrap()) {\n                        return OpenResult::Err(e.into());\n                    }\n                    if target.exists() {\n                        return OpenResult::Ok(target);\n                    }\n                    (info, target)\n                }\n                Err(e) => {\n                    // Carry on with the cached index, as upstream does when the\n                    // bundle cannot be reached at open: over a throttled\n                    // connection a small file may still get through, and the\n                    // download below has its own retries.\n                    tectonic_status_base::tt_warning!(status, "could not compare the TeX bundle with the server"; e);\n                    if self.net_failed {\n                        return OpenResult::Err(anyhow!("no connection to the TeX bundle server (the bundle index could not be restored)"));\n                    }\n                    (info, target)\n                }\n            }\n        };\n\n        // Get the file.\n        let mut handle = match self.bundle.open_fileinfo(&info, status) {\n            OpenResult::Ok(c) => c,\n            OpenResult::Err(e) => {\n                self.net_failed = true;\n                return OpenResult::Err(e);\n            }\n#;
PERL
)" "$d/cache.rs"
  fi
  if ! grep -q 'cache-first fix' "$d/itar.rs"; then
    perl -0777 -pi -e "$(cat <<'PERL'
s#    fn initialize_index\(&mut self, source: &mut dyn Read\) -> Result<\(\)> \{\n        self\.index\.initialize\(source\)\?;\n        Ok\(\(\)\)\n#    fn initialize_index(&mut self, source: &mut dyn Read) -> Result<()> {\n        self.index.initialize(source)?;\n        // cache-first fix: a complete index always lists the digest file (it is\n        // the last entry). Without it the index was cut short, e.g. by an\n        // unclean shutdown, and would hide every file behind the cut.\n        if !self.index.content.contains_key(digest::DIGEST_NAME) {\n            self.index.content.clear();\n            bail!("incomplete bundle index");\n        }\n        Ok(())\n#;
s#    \) -> OpenResult<InputHandle> \{\n        match self\.ensure_index\(\) \{\n            Ok\(_\) => \{\}\n            Err\(e\) => return OpenResult::Err\(e\),\n        \};\n\n        let mut v = Vec::with_capacity\(info\.length\);#    ) -> OpenResult<InputHandle> {\n        match self.ensure_index() {\n            Ok(_) => {}\n            Err(e) => return OpenResult::Err(e),\n        };\n        // cache-first fix: the index may come from the cache, then nobody has\n        // connected the reader yet.\n        self.connect_reader();\n\n        let mut v = Vec::with_capacity(info.length);#;
PERL
)" "$d/itar.rs"
  fi
  echo "  cache-first-Fix: angewandt -> $d"
}
# Crate-Quellen zuerst holen: auf einer frischen Maschine (F-Droid-Buildserver)
# ist die Registry leer, und die Patches unten liefen frueher stumm ins Leere
# ("kommt beim ersten Build") -> .so ohne die Android-Crash-Fixes. Deshalb
# vor dem Patchen ein cargo fetch fuer alle angeforderten ABIs.
echo "── cargo fetch (Crate-Quellen fuer die Patches) ─────────────────────────"
for ABI in "${ABIS[@]}"; do
  case "$ABI" in
    x86_64)      T=x86_64-linux-android ;;
    arm64-v8a)   T=aarch64-linux-android ;;
    armeabi-v7a) T=armv7-linux-androideabi ;;
    x86)         T=i686-linux-android ;;
    *) echo "FEHLER: unbekanntes ABI $ABI" >&2; exit 1 ;;
  esac
  ( cd "$PROJECT_DIR/rust" && cargo fetch --target "$T" )
done

patch_xetex_print_glyph_name
patch_bridge_double_close
patch_bundles_retry_buffer
patch_bundles_partial_index
patch_bundles_cache_first
# Beide Fixes sind Pflicht — ein Build ohne sie stuerzt auf Android bei
# unicode-math bzw. beim doppelten Schliessen einer Ausgabe ab.
for f in "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_engine_xetex-*/xetex/xetex-ext.c; do
  [ -f "$f" ] && grep -q 'SCUDO print_glyph_name fix' "$f" || { echo "FEHLER: print_glyph_name-Fix fehlt in $f" >&2; exit 1; }
done
for f in "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_bridge_core-*/src/lib.rs; do
  [ -f "$f" ] && grep -q 'double-close fix' "$f" || { echo "FEHLER: double-close-Fix fehlt in $f" >&2; exit 1; }
done

# Der Bundle-Fix besteht aus fuenf Eingriffen – jeder einzelne muss sitzen.
for d in "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_bundles-*/src; do
  [ "$(grep -c 'retry-buffer fix' "$d/itar.rs")" = "2" ] \
    && [ "$(grep -c 'retry-buffer fix' "$d/ttb_net.rs")" = "1" ] \
    && [ "$(grep -c 'cache-length fix' "$d/itar.rs")" = "1" ] \
    && [ "$(grep -c 'cache-length fix' "$d/lib.rs")" = "1" ] \
    && [ "$(grep -c 'cache-length fix' "$d/cache.rs")" = "1" ] \
    || { echo "FEHLER: retry-buffer-/cache-length-Fix unvollstaendig in $d" >&2; exit 1; }
  [ "$(grep -c 'partial-index fix' "$d/itar.rs")" = "2" ] \
    || { echo "FEHLER: partial-index-Fix fehlt in $d" >&2; exit 1; }
  [ "$(grep -c 'cache-first fix' "$d/cache.rs")" = "8" ] \
    && [ "$(grep -c 'cache-first fix' "$d/itar.rs")" = "2" ] \
    || { echo "FEHLER: cache-first-Fix unvollstaendig in $d" >&2; exit 1; }
done

# cargo bemerkt Aenderungen an Registry-Quellen nicht. Liegt ein uebersetztes
# tectonic_bundles vor, das aelter ist als die (gepatchten) Quellen – etwa weil
# ein frueherer Lauf zwischen Patchen und Aufraeumen abbrach oder die Quellen
# von Hand gepatcht wurden –, wuerde es stillschweigend ohne die Fixes gelinkt.
for d in "${CARGO_HOME:-$HOME/.cargo}"/registry/src/*/tectonic_bundles-*/src; do
  for r in "$PROJECT_DIR"/rust/target/*/release/deps/libtectonic_bundles-*.rlib; do
    [ -f "$r" ] || continue
    for q in cache.rs itar.rs lib.rs ttb_net.rs; do
      if [ "$d/$q" -nt "$r" ]; then
        echo "  veraltetes tectonic_bundles-Objekt entfernt: ${r#"$PROJECT_DIR"/}"
        t="$(dirname "$(dirname "$r")")"
        rm -rf "$t"/build/tectonic_bundles-* "$t"/deps/*tectonic_bundles*
        break
      fi
    done
  done
done

# ── ABI → vcpkg-Triplet + NDK-Lib-Verzeichnis (für libc++_shared.so) ─────────
abi_to_triplet() { case "$1" in
  x86_64)     echo "x64-android" ;;
  arm64-v8a)  echo "arm64-android" ;;
  armeabi-v7a) echo "arm-android" ;;
  x86)        echo "x86-android" ;;
  *) echo "UNBEKANNT"; return 1 ;;
esac }
abi_to_ndklib() { case "$1" in
  x86_64)     echo "x86_64-linux-android" ;;
  arm64-v8a)  echo "aarch64-linux-android" ;;
  armeabi-v7a) echo "arm-linux-androideabi" ;;
  x86)        echo "i686-linux-android" ;;
esac }

for ABI in "${ABIS[@]}"; do
  TRIPLET="$(abi_to_triplet "$ABI")"
  echo "── Baue $ABI (vcpkg-Triplet: $TRIPLET) ─────────────────────────────"
  export VCPKGRS_TRIPLET="$TRIPLET"
  ( cd "$PROJECT_DIR/rust" && cargo ndk -t "$ABI" -o "$JNILIBS" build --release )

  # cargo-ndk kopiert alle .so aus dem Build-Graph nach jniLibs (z.B. ein
  # verwaistes libslug-*.so aus den deps/) — ins APK gehört aber nur unsere
  # eigene Lib. Alle Fremd-.so entfernen, bevor libc++_shared.so ergänzt wird.
  find "$JNILIBS/$ABI" -maxdepth 1 -name '*.so' ! -name 'libtexslate_native.so' -delete

  # libc++_shared.so mitliefern (HarfBuzz/ICU sind C++, brauchen sie zur Laufzeit)
  cp "$NDK_SYSROOT_LIB/$(abi_to_ndklib "$ABI")/libc++_shared.so" "$JNILIBS/$ABI/"
  echo "   ✓ libtexslate_native.so + libc++_shared.so in jniLibs/$ABI/"
done

echo "Fertig. Danach: ./gradlew :app:installDebug"
