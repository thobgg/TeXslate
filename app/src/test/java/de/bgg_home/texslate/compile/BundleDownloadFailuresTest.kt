// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Thomas Bugge

package de.bgg_home.texslate.compile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Issue #21: gescheiterte Downloads nicht als „Datei fehlt im Projekt" melden. */
class BundleDownloadFailuresTest {

    private val log = """
        ! LaTeX Error: File `article.cls' not found.
        l.2 \begin
                  {document}

        --- Tectonic ---
        error: halted on potentially-recoverable error as specified
        warning: could not compare the TeX bundle with the server
          caused by: while writing index "/data/x.index-live-pid1" in cache
          caused by: operation timed out
        note: downloading article.cls
        warning: open of input article.cls failed
          caused by: failed to download "article.cls"; please check your network connection.
        warning: open of input size10.clo failed
          caused by: no connection to the TeX bundle server (an earlier download in this run failed)
        warning: open of input article.cls failed
          caused by: no connection to the TeX bundle server (an earlier download in this run failed)
    """.trimIndent()

    @Test
    fun download_fehler_werden_gefunden_ohne_dubletten() {
        assertEquals(listOf("article.cls", "size10.clo"), BundleDownloadFailures.inLog(log))
    }

    @Test
    fun verzeichnis_abruf_gescheitert() {
        val l = "warning: open of input book.cls failed\n" +
            "  caused by: while writing index \"/data/y.index-tmp-pid7\" in cache\n" +
            "  caused by: error decoding response body\n"
        assertEquals(listOf("book.cls"), BundleDownloadFailures.inLog(l))
    }

    @Test
    fun andere_ursache_ist_kein_netzproblem() {
        val l = "warning: open of input teil.tex failed\n" +
            "  caused by: Permission denied (os error 13)\n"
        assertTrue(BundleDownloadFailures.inLog(l).isEmpty())
    }

    @Test
    fun voller_speicher_ist_kein_netzproblem() {
        val l = "warning: open of input book.cls failed\n" +
            "  caused by: while writing index \"/data/y.index-tmp-pid7\" in cache\n" +
            "  caused by: No space left on device (os error 28)\n"
        assertTrue(BundleDownloadFailures.inLog(l).isEmpty())
    }

    @Test
    fun ohne_ursache_kein_netzproblem() {
        assertTrue(BundleDownloadFailures.inLog("warning: open of input latex.ltx failed").isEmpty())
    }

    @Test
    fun ursache_gehoert_nur_zur_eigenen_warnung() {
        val l = "warning: open of input a.sty failed\n" +
            "  caused by: Permission denied (os error 13)\n" +
            "warning: open of input b.sty failed\n" +
            "  caused by: failed to download \"b.sty\"; please check your network connection.\n"
        assertEquals(listOf("b.sty"), BundleDownloadFailures.inLog(l))
    }

    @Test
    fun sauberes_log_nichts() {
        assertTrue(BundleDownloadFailures.inLog("Output written on document.xdv (1 page).").isEmpty())
    }

    @Test
    fun covers_mit_und_ohne_endung() {
        val failed = listOf("article.cls", "teil.tex")
        assertTrue(BundleDownloadFailures.covers(failed, "article.cls"))
        assertTrue(BundleDownloadFailures.covers(failed, "teil"))
        assertFalse(BundleDownloadFailures.covers(failed, "bild.png"))
        assertFalse(BundleDownloadFailures.covers(failed, "art"))
        // \input{foo}: Engine fragt nach "foo", LaTeX meldet "foo.tex".
        assertTrue(BundleDownloadFailures.covers(listOf("foo"), "foo.tex"))
        // fontspec nennt die Schrift ohne Endung.
        assertTrue(BundleDownloadFailures.covers(listOf("texgyrepagella-math.otf"), "texgyrepagella-math"))
        assertFalse(BundleDownloadFailures.covers(failed, ""))
    }

    @Test
    fun kurze_liste() {
        assertEquals("a, b", BundleDownloadFailures.shortList(listOf("a", "b")))
        assertEquals("a, b, …", BundleDownloadFailures.shortList(listOf("a", "b", "c"), max = 2))
    }

    /** Zusammenspiel mit dem Projektordner-Hinweis: nur das echte Geschwister bleibt. */
    @Test
    fun geschwister_hinweis_nur_fuer_dateien_die_nicht_am_netz_scheiterten() {
        val l = log + "\n! Unable to load picture or PDF file 'bild.png'.\n"
        val failed = BundleDownloadFailures.inLog(l)
        val siblings = MissingSiblingFiles.inLog(l).filterNot { BundleDownloadFailures.covers(failed, it) }
        assertEquals(listOf("bild.png"), siblings)
    }
}
