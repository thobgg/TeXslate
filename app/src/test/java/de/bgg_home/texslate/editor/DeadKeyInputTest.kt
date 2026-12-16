// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Thomas Bugge

package de.bgg_home.texslate.editor

import android.view.KeyCharacterMap
import org.junit.Assert.assertEquals
import org.junit.Test

/** Issue #19: tote Tasten (^ ´ `) einer Hardware-Tastatur im Editor. */
class DeadKeyInputTest {

    private val circumflex = 0x02C6 or KeyCharacterMap.COMBINING_ACCENT
    private val grave = 0x02CB or KeyCharacterMap.COMBINING_ACCENT
    private val acute = 0x00B4 or KeyCharacterMap.COMBINING_ACCENT

    /** Ersatz für KeyCharacterMap.getDeadChar: kennt nur â und é. */
    private val keys = DeadKeyInput { accent, c ->
        when {
            accent == 0x02C6 && c == 'a'.code -> 'â'.code
            accent == 0x00B4 && c == 'e'.code -> 'é'.code
            else -> 0
        }
    }

    private fun down(code: Int, repeat: Int = 0, modifier: Boolean = false, backspace: Boolean = false) =
        keys.onKeyDown(code, repeat, modifier, backspace)

    private val swallow = DeadKeyInput.Result(null, consumed = true)
    private val pass = DeadKeyInput.Result(null, consumed = false)

    @Test
    fun ohneToteTasteBleibtAllesBeimEditor() {
        assertEquals(pass, down('x'.code))
        assertEquals(pass, down(0, backspace = true))
    }

    @Test
    fun toteTasteSchreibtZunaechstNichts() {
        assertEquals(swallow, down(circumflex))
    }

    @Test
    fun zirkumflexDannZifferErgibtBeides() {
        down(circumflex)
        // Akzent einfügen, die Ziffer geht den normalen Weg
        assertEquals(DeadKeyInput.Result("^", consumed = false), down('2'.code))
        assertEquals(pass, down('3'.code))
    }

    @Test
    fun zirkumflexDannKlammerUeberAltGr() {
        down(circumflex)
        // AltGr selbst ist noch kein Zeichen, der Akzent bleibt gemerkt
        assertEquals(pass, down(0, modifier = true))
        assertEquals(DeadKeyInput.Result("^", consumed = false), down('{'.code))
    }

    @Test
    fun zirkumflexDannBuchstabeVerbindet() {
        down(circumflex)
        assertEquals(DeadKeyInput.Result("â", consumed = true), down('a'.code))
        assertEquals(pass, down('a'.code))
    }

    @Test
    fun leertasteErgibtAkzentAllein() {
        down(circumflex)
        assertEquals(DeadKeyInput.Result("^", consumed = true), down(' '.code))
        down(grave)
        assertEquals(DeadKeyInput.Result("`", consumed = true), down(' '.code))
        down(acute)
        assertEquals(DeadKeyInput.Result("´", consumed = true), down(' '.code))
    }

    @Test
    fun zweimalDieselbeToteTasteErgibtAkzentEinmal() {
        down(circumflex)
        assertEquals(DeadKeyInput.Result("^", consumed = true), down(circumflex))
        assertEquals(pass, down('a'.code))
    }

    @Test
    fun andereToteTasteSchreibtDenErstenAkzent() {
        down(circumflex)
        assertEquals(DeadKeyInput.Result("^", consumed = true), down(acute))
        assertEquals(DeadKeyInput.Result("é", consumed = true), down('e'.code))
    }

    @Test
    fun rueckschrittVerwirftDenAkzent() {
        down(circumflex)
        assertEquals(swallow, down(0, backspace = true))
        assertEquals(pass, down('a'.code))
    }

    @Test
    fun enterSchreibtAkzentUndLaeuftWeiter() {
        down(circumflex)
        assertEquals(DeadKeyInput.Result("^", consumed = false), down('\n'.code))
    }

    @Test
    fun gehalteneToteTasteWiederholtNicht() {
        down(circumflex)
        assertEquals(swallow, down(circumflex, repeat = 1))
        assertEquals(DeadKeyInput.Result("â", consumed = true), down('a'.code))
    }

    @Test
    fun resetVerwirftDenAkzent() {
        down(circumflex)
        keys.reset()
        assertEquals(pass, down('a'.code))
    }
}
