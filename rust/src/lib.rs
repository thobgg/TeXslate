// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Thomas Bugge

// TeXslate – native Rust-Seite der JNI-Brücke.
//
// Für QW 0.2 nur ein Minimalbeweis: add(a, b) in Rust, aufgerufen aus Kotlin.
// Später hängt an genau diesem Mechanismus der Tectonic-Compiler.

use jni::objects::{JClass, JString};
use jni::sys::{jboolean, jint, jlong, jstring};
use jni::JNIEnv;
use std::path::Path;
use std::time::{Duration, SystemTime};

fn jstr<'a>(env: &mut JNIEnv<'a>, s: &str) -> jstring {
    env.new_string(s)
        .map(|o| o.into_raw())
        .unwrap_or(std::ptr::null_mut())
}

/// Minimaler JSON-String-Escaper (kein serde nötig für die eine Struktur, die wir
/// zurückgeben). Behandelt die von JSON verlangten Fälle: Backslash, Quote,
/// Steuerzeichen und die üblichen Whitespace-Escapes.
fn json_escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len() + 16);
    for c in s.chars() {
        match c {
            '"' => out.push_str("\\\""),
            '\\' => out.push_str("\\\\"),
            '\n' => out.push_str("\\n"),
            '\r' => out.push_str("\\r"),
            '\t' => out.push_str("\\t"),
            c if (c as u32) < 0x20 => out.push_str(&format!("\\u{:04x}", c as u32)),
            c => out.push(c),
        }
    }
    out
}

// ─────────────────────────────────────────────────────────────
// Der Funktionsname ist NICHT frei wählbar – JNI verlangt ein festes Schema:
//
//     Java_<paket_mit_unterstrichen>_<Klasse>_<Methode>
//
// Kotlin-Seite:  Paket  de.bgg_home.texslate   Klasse  RustBridge   Methode  add
//
// ⚠️ Stolperfalle: Ein echter Unterstrich im Paketnamen (bgg_home) wird in
//    JNI-Symbolen zu "_1" maskiert. Aus  bgg_home  wird also  bgg_1home.
//    Deshalb heißt die Funktion exakt:
//        Java_de_bgg_1home_texslate_RustBridge_add
//    Stimmt das nicht 1:1, findet Kotlin die Funktion zur Laufzeit nicht
//    (UnsatisfiedLinkError).
// ─────────────────────────────────────────────────────────────
#[no_mangle]
pub extern "system" fn Java_de_bgg_1home_texslate_RustBridge_add(
    _env: JNIEnv,   // JNI-Umgebung (hier ungenutzt, aber Pflicht-Parameter)
    _class: JClass, // die aufrufende Kotlin-Klasse (ebenfalls Pflicht)
    a: jint,        // jint == Kotlin Int (32-bit)
    b: jint,
) -> jint {
    a + b
}

// QW 0.3: beweist, dass die native Tectonic/XeTeX-Engine wirklich eingebettet
// ist. FORMAT_SERIAL ist eine Konstante direkt aus der XeTeX-Engine — sie hier
// auf dem Gerät auszulesen ist der Nachweis, dass Tectonic für Android gebaut
// und gelinkt wurde. Rückgabe: ein Java-String (jstring).
#[no_mangle]
pub extern "system" fn Java_de_bgg_1home_texslate_RustBridge_tectonicVersion<'a>(
    mut env: JNIEnv<'a>,
    _class: JClass<'a>,
) -> jstring {
    let msg = format!(
        "Tectonic-Engine eingebettet ✓\nXeTeX format serial: {}",
        tectonic::FORMAT_SERIAL
    );
    match env.new_string(msg) {
        Ok(s) => s.into_raw(),
        Err(_) => std::ptr::null_mut(),
    }
}

// QW 0.4-Kern: echter Compile-Test. Kompiliert ein fest eingebautes Mini-.tex
// wirklich zu PDF und gibt die Byte-Größe zurück (oder die Fehlermeldung).
// cacheDir = beschreibbares App-Cache-Verzeichnis (von Kotlin übergeben) — dort
// legt Tectonic sein heruntergeladenes Paket-Bundle ab.
//
// ⚠️ Muss von einem Hintergrund-Thread aufgerufen werden: blockiert mehrere
//    Sekunden und lädt beim ersten Mal übers Netz.
#[no_mangle]
pub extern "system" fn Java_de_bgg_1home_texslate_RustBridge_tectonicCompile<'a>(
    mut env: JNIEnv<'a>,
    _class: JClass<'a>,
    cache_dir: JString<'a>,
) -> jstring {
    let dir: String = match env.get_string(&cache_dir) {
        Ok(s) => s.into(),
        Err(_) => return jstr(&mut env, "FEHLER: cache_dir ungültig"),
    };

    // Tectonic nutzt app_dirs2 (XDG) für seinen Cache — auf das beschreibbare
    // App-Verzeichnis umbiegen, sonst schlägt das Anlegen des Bundle-Caches fehl.
    std::env::set_var("XDG_CACHE_HOME", &dir);
    std::env::set_var("HOME", &dir);

    let tex = r#"\documentclass{article}
\begin{document}
Hallo aus TeXslate! Native XeTeX-Engine auf Android. Formel: $E = mc^2$.
\end{document}
"#;

    let msg = match tectonic::latex_to_pdf(tex) {
        Ok(pdf) => format!("PDF erzeugt ✓  {} Bytes", pdf.len()),
        Err(e) => format!("Compile-Fehler:\n{}", e),
    };
    jstr(&mut env, &msg)
}

// ─────────────────────────────────────────────────────────────
// M1/M2-Kern: kompiliert BELIEBIGEN Editor-Inhalt (nicht mehr fest eingebaut)
// und schreibt das Ergebnis als echte Datei in [job_dir] — nötig, damit die
// Kotlin-Seite das PDF mit Androids PdfRenderer öffnen kann.
//
// Anders als die Convenience-Funktion `latex_to_pdf` (die nur Bytes liefert und
// KEIN SyncTeX kann) nutzen wir hier den Low-Level-Treiber
// `ProcessingSessionBuilder`. Der erlaubt:
//   • .output_dir(...)        → PDF/Log/SyncTeX als Dateien ablegen
//   • .synctex(true)          → SyncTeX-Ausgabe aktivieren (M3-Vorbereitung)
//   • .keep_logs(true)        → document.log für die Fehler-Extraktion behalten
//
// Rückgabe: ein JSON-String, den Kotlin (CompileResult) parst:
//   {"ok":bool,"pdfPath":"…","synctexPath":"…","log":"…","error":"…"}
// Die eigentliche Fehler-/Zeilennummer-Extraktion passiert bewusst in Kotlin
// (LatexLog.parse) — dort testbar, ohne die .so neu zu bauen.
//
// ⚠️ Wie tectonicCompile: blockiert + lädt beim ersten Mal das Bundle → nur vom
//    Hintergrund-Thread aufrufen.
// ─────────────────────────────────────────────────────────────
#[no_mangle]
pub extern "system" fn Java_de_bgg_1home_texslate_RustBridge_tectonicCompileToFile<'a>(
    mut env: JNIEnv<'a>,
    _class: JClass<'a>,
    tex_source: JString<'a>,
    job_dir: JString<'a>,
    // Compile-Datum als Unix-Epoch-Sekunden. Kotlin reicht die LOKALE Wanduhr-
    // zeit (currentTimeMillis + TZ-Offset) durch; wir zwingen die Engine unten
    // per TZ=UTC dazu, genau diese Komponenten für \today/\time zu verwenden.
    // <= 0 (unbekannt) → Fallback auf die System-Uhr des Geräts.
    build_epoch: jlong,
    // Absoluter Pfad einer fonts.conf (siehe FontStore). Wird via FONTCONFIG_FILE
    // an fontconfig durchgereicht, damit \setmainfont{<Name>} auflöst. Leer → aus.
    fontconfig_file: JString<'a>,
    // Overleaf-artiges „Trotz Fehlern kompilieren": Engine hält bei TeX-Fehlern
    // nicht an (halt_on_error aus). Da Tectonic ohnehin mehrere Läufe bis zur
    // Stabilität macht, funktionieren damit auch .aux-Zweipass-Tricks in einem
    // einzigen Aufruf.
    continue_on_errors: jboolean,
) -> jstring {
    let source: String = match env.get_string(&tex_source) {
        Ok(s) => s.into(),
        Err(_) => return jstr(&mut env, r#"{"ok":false,"error":"tex_source ungültig"}"#),
    };
    let dir: String = match env.get_string(&job_dir) {
        Ok(s) => s.into(),
        Err(_) => return jstr(&mut env, r#"{"ok":false,"error":"job_dir ungültig"}"#),
    };
    // Font-Config-Pfad ist optional: ein Lesefehler darf den Compile nicht kippen.
    let font_config: String = env
        .get_string(&fontconfig_file)
        .map(|s| s.into())
        .unwrap_or_default();

    // Panics abfangen, statt den App-Prozess zu verlieren: Tectonic `unwrap()`t an
    // einigen Stellen selbst — z.B. in `PersistentConfig::default_bundle`, wenn das
    // TeX-Bundle beim ersten Compile nicht geladen werden kann (kein Netz). Ein
    // Panic, der aus dieser `extern`-Funktion entweichen will, lässt Rust
    // abbrechen (SIGABRT) — die App war weg, ohne Meldung. Auf dem Gerät
    // reproduziert (30.07.2026). Mit catch_unwind wird daraus ein normaler Fehler.
    let result = match std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| {
        compile_to_dir(&source, &dir, build_epoch, &font_config, continue_on_errors != 0)
    })) {
        Ok(r) => r,
        Err(payload) => Err(err_no_log(panic_message(payload))),
    };
    let json = match result {
        Ok(out) => format!(
            r#"{{"ok":true,"pdfPath":"{}","synctexPath":"{}","log":"{}","error":""}}"#,
            json_escape(&out.pdf_path),
            json_escape(&out.synctex_path),
            json_escape(&out.log),
        ),
        Err(err) => format!(
            r#"{{"ok":false,"pdfPath":"","synctexPath":"","log":"{}","error":"{}"}}"#,
            json_escape(&err.log),
            json_escape(&err.message),
        ),
    };
    jstr(&mut env, &json)
}

struct CompileOk {
    pdf_path: String,
    synctex_path: String,
    log: String,
}

struct CompileErr {
    message: String,
    log: String,
}

/// Sammelt, was Tectonic neben dem TeX-Log meldet („downloading …", „open of
/// input … failed", Warnungen des Bundle-Abrufs). Mit dem früheren
/// `NoopStatusBackend` ging das alles verloren – und damit bei Fehlern VOR dem
/// eigentlichen TeX-Lauf jede Spur der Ursache (Issue #20).
#[derive(Default)]
struct CollectingStatus {
    lines: Vec<String>,
}

impl tectonic::status::StatusBackend for CollectingStatus {
    fn report(
        &mut self,
        kind: tectonic::status::MessageKind,
        args: std::fmt::Arguments,
        err: Option<&tectonic_errors::Error>,
    ) {
        use tectonic::status::MessageKind;
        let prefix = match kind {
            MessageKind::Note => "note",
            MessageKind::Warning => "warning",
            MessageKind::Error => "error",
        };
        self.lines.push(format!("{}: {}", prefix, args));
        if let Some(e) = err {
            // Die ganze Ursachenkette, nicht nur die oberste Meldung.
            for cause in e.chain() {
                self.lines.push(format!("  caused by: {}", cause));
            }
        }
    }

    fn dump_error_logs(&mut self, output: &[u8]) {
        self.lines.push(String::from_utf8_lossy(output).into_owned());
    }
}

/// Baut das Protokoll für einen FEHLGESCHLAGENEN Lauf zusammen.
///
/// `document.log` gibt es nur, wenn der eigentliche TeX-Lauf erreicht wurde.
/// Scheitert schon die Format-Erzeugung beim ersten Kompilieren, kehrt Tectonic
/// vorher zurück und schreibt nichts auf die Platte – die TeX-Ausgabe steht dann
/// nur im Speicher (`stdout`). Die nehmen wir in diesem Fall als Protokoll, so
/// wie es Tectonics eigenes Kommandozeilenprogramm tut. Darunter folgen die
/// Fehlerkette der Engine (`chain`: oberste Meldung zuerst, dann ihre Ursachen)
/// und die gesammelten Statusmeldungen.
fn failure_log(document_log: &str, stdout: &[u8], chain: &[String], status: &[String]) -> String {
    let mut out = String::new();
    if !document_log.trim().is_empty() {
        out.push_str(document_log);
    } else if !stdout.is_empty() {
        out.push_str(&String::from_utf8_lossy(stdout));
    }
    if !chain.is_empty() || !status.is_empty() {
        if !out.is_empty() && !out.ends_with('\n') {
            out.push('\n');
        }
        out.push_str("\n--- Tectonic ---\n");
        for (i, c) in chain.iter().enumerate() {
            out.push_str(if i == 0 { "error: " } else { "  caused by: " });
            out.push_str(c);
            out.push('\n');
        }
        for s in status {
            out.push_str(s);
            out.push('\n');
        }
    }
    out
}

/// Die Statuszeilen über nicht geöffnete Eingabedateien samt ihrer Ursachen
/// („warning: open of input X failed" und die „caused by"-Zeilen darunter).
fn failed_opens(status: &[String]) -> Vec<String> {
    let mut out = Vec::new();
    let mut inside = false;
    for line in status {
        if line.starts_with("warning: open of input ") {
            inside = true;
        } else if !(inside && line.starts_with("  caused by: ")) {
            inside = false;
        }
        if inside {
            out.push(line.clone());
        }
    }
    out
}

/// Der eigentliche Compile über den Tectonic-Treiber. Getrennt von der
/// JNI-Funktion, damit die JNI-Schicht dünn bleibt.
fn compile_to_dir(
    source: &str,
    dir: &str,
    build_epoch: jlong,
    font_config: &str,
    continue_on_errors: bool,
) -> Result<CompileOk, CompileErr> {
    use tectonic::config::PersistentConfig;
    use tectonic::driver::{OutputFormat, ProcessingSessionBuilder};
    use tectonic::unstable_opts::UnstableOptions;

    // Wie in tectonicCompile: Tectonics Cache (app_dirs2/XDG) aufs beschreibbare
    // App-Verzeichnis biegen, sonst schlägt der Bundle-Cache fehl.
    std::env::set_var("XDG_CACHE_HOME", dir);
    std::env::set_var("HOME", dir);

    // XeTeX berechnet \today/\time via localtime(build_date). Kotlin liefert die
    // lokale Wanduhrzeit bereits als „UTC-kodierte" Epoch — mit TZ=UTC gibt
    // localtime exakt diese Komponenten zurück, unabhängig von der (im
    // Sandbox-Prozess oft fehlenden) Geräte-Zeitzone.
    std::env::set_var("TZ", "UTC0");

    // fontconfig auf unsere fonts.conf zeigen (mitgelieferte + eigene Fonts +
    // /system/fonts, beschreibbarer Cache), damit XeTeX \setmainfont{<Name>} per
    // Name auflöst. Ohne Pfad bleibt der (auf Android magere) fontconfig-Default.
    if !font_config.is_empty() {
        std::env::set_var("FONTCONFIG_FILE", font_config);
    }

    let out_dir = Path::new(dir);

    let mut status = CollectingStatus::default();

    // Ein Log aus einem früheren Lauf darf nicht als Ergebnis DIESES Laufs
    // durchgehen: bricht Tectonic vor dem TeX-Lauf ab, schreibt es kein neues.
    let log_path = out_dir.join("document.log");
    let _ = std::fs::remove_file(&log_path);

    let config = PersistentConfig::open(false)
        .map_err(|e| err_no_log(format!("Konfiguration öffnen fehlgeschlagen: {}", e)))?;
    let bundle = config
        .default_bundle(false)
        .map_err(|e| err_no_log(format!("Paket-Bundle laden fehlgeschlagen: {}", e)))?;
    let format_cache = config
        .format_cache_path()
        .map_err(|e| err_no_log(format!("Format-Cache-Pfad fehlgeschlagen: {}", e)))?;

    let mut builder = ProcessingSessionBuilder::default();
    builder
        .bundle(bundle)
        .primary_input_buffer(source.as_bytes())
        .tex_input_name("document.tex")
        // Dateisystem-Wurzel = Arbeitsverzeichnis, damit \input{...}/\include{...}
        // auf die (von Kotlin dorthin kopierten) Projektdateien auflösen. Ohne dies
        // sucht Tectonic bei Buffer-Eingabe im Prozess-CWD ("/") und findet nichts.
        .filesystem_root(out_dir)
        .format_name("latex")
        .format_cache_path(format_cache)
        .output_format(OutputFormat::Pdf)
        .output_dir(out_dir)
        .keep_logs(true)
        .keep_intermediates(true) // nötig, damit die .synctex.gz erhalten bleibt
        .synctex(true); // ← SyncTeX-Ausgabe aktivieren (M3-Vorbereitung)

    // „Trotz Fehlern kompilieren" (Issue #2): halt_on_error abschalten, damit der
    // erste Lauf trotz Fehlern durchläuft und .aux schreibt — der automatische
    // Folgelauf löst dann z.B. selbstdefinierte \@savedenv-Referenzen auf.
    if continue_on_errors {
        builder.unstables(UnstableOptions {
            continue_on_errors: true,
            ..Default::default()
        });
    }

    // Compile-Datum: ohne dies fällt Tectonic auf UNIX_EPOCH zurück → \today
    // ergäbe „1. Januar 1970". Positive Epoch aus Kotlin verwenden; sonst
    // (unbekannt/ungültig) die echte System-Uhr des Geräts.
    let build_date = if build_epoch > 0 {
        SystemTime::UNIX_EPOCH + Duration::from_secs(build_epoch as u64)
    } else {
        SystemTime::now()
    };
    builder.build_date(build_date);

    let mut session = builder
        .create(&mut status)
        .map_err(|e| err_no_log(format!("Session anlegen fehlgeschlagen: {}", e)))?;

    let run_result = session.run(&mut status);

    // Das TeX-Log liegt jetzt (dank keep_logs) als document.log im out_dir.
    // Verlusttolerant lesen: ein einzelnes ungültiges UTF-8-Byte (TeX schreibt
    // Bytes, keine Zeichen) darf nicht das ganze Protokoll leeren.
    let log = std::fs::read(&log_path)
        .map(|b| String::from_utf8_lossy(&b).into_owned())
        .unwrap_or_default();

    match run_result {
        Ok(()) => {
            let pdf = out_dir.join("document.pdf");
            if !pdf.exists() {
                return Err(CompileErr {
                    message: "Compiler meldete Erfolg, aber es wurde kein PDF geschrieben."
                        .to_string(),
                    log,
                });
            }
            // SyncTeX schreibt Tectonic gzip-komprimiert als document.synctex.gz.
            let synctex = out_dir.join("document.synctex.gz");
            let synctex_path = if synctex.exists() {
                synctex.to_string_lossy().into_owned()
            } else {
                String::new()
            };
            // Auch ein „erfolgreicher" Lauf (Trotz-Fehlern-Modus, optionale Dateien)
            // kann Dateien nicht bekommen haben. Diese Statuszeilen gehören dann
            // ins Protokoll, sonst sieht die App nur LaTeX' „File not found".
            let failed = failed_opens(&status.lines);
            let log = if failed.is_empty() {
                log
            } else {
                failure_log(&log, &[], &[], &failed)
            };
            Ok(CompileOk {
                pdf_path: pdf.to_string_lossy().into_owned(),
                synctex_path,
                log,
            })
        }
        Err(e) => {
            // `{}` zeigt nur die oberste Meldung; die ganze Kette gehört ins Protokoll.
            let chain: Vec<String> = e.iter().map(|c| c.to_string()).collect();
            let stdout = session.get_stdout_content();
            Err(CompileErr {
                message: format!("{}", e),
                log: failure_log(&log, &stdout, &chain, &status.lines),
            })
        }
    }
}

/// Panic-Nutzlast in eine lesbare Meldung übersetzen. Der häufigste Fall ist ein
/// fehlgeschlagener Bundle-Download beim ersten Compile; das erkennt die
/// Kotlin-Seite am Präfix und erklärt es dem Nutzer (siehe LatexCompiler).
fn panic_message(payload: Box<dyn std::any::Any + Send>) -> String {
    let detail = if let Some(s) = payload.downcast_ref::<&str>() {
        (*s).to_string()
    } else if let Some(s) = payload.downcast_ref::<String>() {
        s.clone()
    } else {
        "unbekannter Fehler".to_string()
    };
    format!("PANIC: {}", detail)
}

fn err_no_log(message: String) -> CompileErr {
    CompileErr {
        message,
        log: String::new(),
    }
}

#[cfg(test)]
mod tests {
    use super::{failed_opens, failure_log};

    #[test]
    fn failed_opens_nimmt_nur_die_warnung_und_ihre_ursachen() {
        let status: Vec<String> = [
            "note: downloading article.cls",
            "warning: could not compare the TeX bundle with the server",
            "  caused by: operation timed out",
            "warning: open of input article.cls failed",
            "  caused by: failed to download \"article.cls\"; please check your network connection.",
            "note: something else",
            "  caused by: not ours",
            "warning: open of input size10.clo failed",
        ]
        .iter()
        .map(|s| s.to_string())
        .collect();
        assert_eq!(
            failed_opens(&status),
            vec![
                "warning: open of input article.cls failed".to_string(),
                "  caused by: failed to download \"article.cls\"; please check your network connection."
                    .to_string(),
                "warning: open of input size10.clo failed".to_string(),
            ]
        );
        assert!(failed_opens(&["note: downloading x".to_string()]).is_empty());
    }

    #[test]
    fn nimmt_die_tex_ausgabe_wenn_kein_log_geschrieben_wurde() {
        let out = failure_log(
            "",
            b"! I can't find file `latex.ltx'.\nl.1 \\input latex.ltx\n",
            &[],
            &["warning: open of input latex.ltx failed".to_string()],
        );
        assert!(out.starts_with("! I can't find file `latex.ltx'."));
        assert!(out.contains("--- Tectonic ---"));
        assert!(out.contains("warning: open of input latex.ltx failed"));
    }

    #[test]
    fn verdoppelt_das_log_nicht_wenn_document_log_da_ist() {
        let out = failure_log("! Undefined control sequence.\n", b"! Undefined control sequence.\n", &[], &[]);
        assert_eq!(out, "! Undefined control sequence.\n");
    }

    #[test]
    fn haengt_die_fehlerkette_an() {
        let chain = ["halted".to_string(), "connection reset".to_string()];
        let out = failure_log("", b"", &chain, &[]);
        assert_eq!(out, "\n--- Tectonic ---\nerror: halted\n  caused by: connection reset\n");
    }

    #[test]
    fn kaputtes_utf8_leert_das_protokoll_nicht() {
        let out = failure_log("", b"! Fehler \xff hier\n", &[], &[]);
        assert!(out.contains("! Fehler"));
        assert!(out.contains("hier"));
    }
}
