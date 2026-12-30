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
