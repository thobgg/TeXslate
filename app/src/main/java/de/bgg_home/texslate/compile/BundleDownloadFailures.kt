// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Thomas Bugge

package de.bgg_home.texslate.compile

/**
 * Findet im Protokoll Dateien, die die Engine vom TeX-Paketserver holen wollte,
 * aber nicht bekam.
 *
 * Warum: Tectonic meldet einen gescheiterten Download nur als Statuszeile
 * („open of input X failed") und tut danach so, als gäbe es die Datei nicht.
 * LaTeX schreibt dann „File `X' not found", und die App empfahl daraufhin, den
 * Ordner als Projekt zu öffnen – was bei einem Netzproblem in die Irre führt
 * (Issue #21: Server im Land des Melders nur über VPN erreichbar).
 *
 * Die Statuszeilen stehen im Abschnitt „--- Tectonic ---", den die native Seite
 * ans Protokoll hängt (siehe `failure_log` in `rust/src/lib.rs`):
 * ```
 * warning: open of input article.cls failed
 *   caused by: failed to download "article.cls"; please check your network connection.
 * ```
 * Bewusst ohne Regex: Androids ICU-Engine verhält sich anders als die der
 * Desktop-JVM, auf der die Unit-Tests laufen.
 */
object BundleDownloadFailures {

    private const val OPEN_PREFIX = "warning: open of input "
    private const val OPEN_SUFFIX = " failed"
    private const val CAUSE_PREFIX = "  caused by: "

    /**
     * Wortlaute, an denen ein Netzproblem zu erkennen ist. Sie stammen aus
     * `tectonic_bundles` (Datei-Download, Abruf des Verzeichnisses) und aus den
     * Ergänzungen in `build-native.sh`. Andere Ursachen (etwa eine unlesbare
     * Datei im Projekt) sollen NICHT als Netzproblem gemeldet werden.
     */
    private val NETWORK_CAUSES = listOf(
        "failed to download",
        "TeX bundle server",
        "while getting index reader",
        "while writing index",
    )

    /**
     * Ursachen auf dem Gerät. Der Abruf des Verzeichnisses meldet Lese- (Netz) und
     * Schreibfehler (Speicher voll) unter demselben Wortlaut; steht eine dieser
     * Ursachen in derselben Kette, ist es kein Netzproblem.
     */
    private val LOCAL_CAUSES = listOf(
        "No space left on device",
        "Permission denied",
        "Read-only file system",
    )

    /** Namen der nicht geladenen Dateien in Protokoll-Reihenfolge, ohne Dubletten. */
    fun inLog(log: String): List<String> {
        if (!log.contains(OPEN_PREFIX)) return emptyList()
        val found = LinkedHashSet<String>()
        val lines = log.lines()
        var i = 0
        while (i < lines.size) {
            val line = lines[i]
            i++
            if (!line.startsWith(OPEN_PREFIX) || !line.endsWith(OPEN_SUFFIX)) continue
            val name = line.substring(OPEN_PREFIX.length, line.length - OPEN_SUFFIX.length).trim()
            var network = false
            var local = false
            while (i < lines.size && lines[i].startsWith(CAUSE_PREFIX)) {
                if (NETWORK_CAUSES.any { lines[i].contains(it) }) network = true
                if (LOCAL_CAUSES.any { lines[i].contains(it) }) local = true
                i++
            }
            if (network && !local && name.isNotEmpty()) found += name
        }
        return found.toList()
    }

    /**
     * Ob die von LaTeX als fehlend gemeldete Datei [missing] zu den nicht
     * geladenen [failed] gehört. Die Endung kann auf jeder der beiden Seiten
     * fehlen: fontspec nennt die Schrift ohne `.otf`, und bei `\input{teil}`
     * fragt die Engine nach `teil`, während LaTeX `teil.tex` als fehlend meldet.
     */
    fun covers(failed: List<String>, missing: String): Boolean =
        missing.isNotEmpty() &&
            failed.any { it == missing || it.startsWith("$missing.") || missing.startsWith("$it.") }

    /** Kurze Aufzählung für die Meldung: höchstens [max] Namen, der Rest als „…". */
    fun shortList(failed: List<String>, max: Int = 5): String =
        if (failed.size <= max) failed.joinToString(", ")
        else failed.take(max).joinToString(", ") + ", …"
}
