// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Thomas Bugge

package de.bgg_home.texslate.editor

import android.view.KeyCharacterMap
import android.view.KeyEvent

/**
 * Tote Tasten auf Hardware-Tastaturen (Issue #19): ^ ´ ` auf dem deutschen Layout.
 * Der Editor (sora 0.23) markiert bei einer toten Taste nur das Zeichen links vom
 * Cursor und schreibt nichts; das nächste Zeichen überschreibt dann die Markierung.
 * Aus x, ^, 2 wurde so „2" statt „x^2".
 *
 * Hier gilt das vom Desktop gewohnte Verhalten: Die tote Taste wird gemerkt und mit
 * dem nächsten Zeichen verbunden (^ + a → â). Gibt es keine Verbindung, erscheinen
 * Akzent und Zeichen nacheinander (^ + 2 → ^2, ^ + { → ^{). Leertaste oder dieselbe
 * tote Taste noch einmal ergibt den Akzent allein.
 *
 * [combine] ist [KeyCharacterMap.getDeadChar]; für Tests austauschbar.
 */
class DeadKeyInput(
    private val combine: (accent: Int, c: Int) -> Int = KeyCharacterMap::getDeadChar,
) {
    /** [text] ist einzufügen (oder null); [consumed] heißt: Taste nicht weiterreichen. */
    data class Result(val text: String?, val consumed: Boolean)

    private var pending = 0

    /** Gemerkten Akzent verwerfen, z. B. wenn der Editor den Fokus verliert. */
    fun reset() {
        pending = 0
    }

    fun onKey(event: KeyEvent): Result {
        if (event.action != KeyEvent.ACTION_DOWN) return PASS
        // Strg/Meta sind Kürzel; der gemerkte Akzent bleibt dabei stehen.
        if (event.isCtrlPressed || event.isMetaPressed) return PASS
        return onKeyDown(
            code = event.getUnicodeChar(event.metaState),
            repeatCount = event.repeatCount,
            isModifier = KeyEvent.isModifierKey(event.keyCode),
            isBackspace = event.keyCode == KeyEvent.KEYCODE_DEL,
        )
    }

    /** [code] wie von [KeyEvent.getUnicodeChar]: 0 = kein Zeichen, tote Tasten mit Akzent-Bit. */
    fun onKeyDown(code: Int, repeatCount: Int, isModifier: Boolean, isBackspace: Boolean): Result {
        val accent = pending
        if (code and KeyCharacterMap.COMBINING_ACCENT != 0) {
            // Gehaltene tote Taste nicht wiederholen
            if (repeatCount > 0) return SWALLOW
            val dead = code and KeyCharacterMap.COMBINING_ACCENT_MASK
            return when (accent) {
                0 -> { pending = dead; SWALLOW }
                dead -> { pending = 0; Result(spacing(accent), consumed = true) }
                else -> { pending = dead; Result(spacing(accent), consumed = true) }
            }
        }
        if (accent == 0) return PASS
        // Umschalt, AltGr usw. gehören noch zur nächsten Taste
        if (isModifier) return PASS
        pending = 0
        if (isBackspace) return SWALLOW
        if (code == ' '.code) return Result(spacing(accent), consumed = true)
        if (code >= 0x20) {
            val combined = combine(accent, code)
            if (combined != 0) return Result(String(Character.toChars(combined)), consumed = true)
        }
        // Keine Verbindung (Ziffer, Klammer, Enter, Pfeiltaste …): Akzent schreiben,
        // die Taste selbst geht den normalen Weg, samt AltGr und automatischen Klammern.
        return Result(spacing(accent), consumed = false)
    }

    private companion object {
        val PASS = Result(null, consumed = false)
        val SWALLOW = Result(null, consumed = true)

        /**
         * Android meldet tote Tasten als Modifier-Buchstaben (ˆ U+02C6, ˋ U+02CB, ˜ U+02DC).
         * LaTeX braucht die ASCII-Zeichen.
         */
        fun spacing(accent: Int): String = when (accent) {
            0x02C6 -> "^"
            0x02CB -> "`"
            0x02DC -> "~"
            else -> String(Character.toChars(accent))
        }
    }
}
