import Toybox.Application;
import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;

// Poziomy uderzenia we wzorze taktu
const LVL_MUTE = 0;
const LVL_NORMAL = 1;
const LVL_ACCENT = 2;

const BPM_MIN = 20;
const BPM_MAX = 300;

// Dostępne metra: [licznik, mianownik]
const METERS = [[1, 4], [2, 4], [3, 4], [4, 4], [5, 4], [6, 4], [7, 4],
                [3, 8], [5, 8], [6, 8], [7, 8], [9, 8], [12, 8]];

// Sprawdzenie możliwości sprzętowych zegarka
function canVibrate() {
    return (Attention has :vibrate);
}

function canPlayTone() {
    return (Attention has :playTone);
}

function isRoundScreen() {
    return System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
}

// Ustawienia aplikacji, zapisywane w Application.Storage
class Prefs {
    var bpm = 120;
    var beats = 4;
    var denom = 4;
    var pattern = [LVL_ACCENT, LVL_NORMAL, LVL_NORMAL, LVL_NORMAL];

    // Sygnał dla każdego uderzenia
    var visual = true;
    var vibe = true;
    var sound = false;

    // Co akcent dodaje ponad zwykłe uderzenie
    var accVisual = true;
    var accVibe = true;
    var accSound = false;

    var vibeStrength = 1;   // 0 słaba, 1 średnia, 2 mocna
    var flashStyle = 0;     // 0 pierścień, 1 cały ekran

    function initialize() {
        if (!canVibrate()) { vibe = false; accVibe = false; }
        if (!canPlayTone()) { sound = false; accSound = false; }
    }

    // Każda wartość z pamięci jest sprawdzana (typ i zakres); błędna = domyślna.
    // Dzięki temu uszkodzony zapis lub zmiana formatu w nowej wersji nie zawiesi aplikacji.
    function load() {
        bpm = readInt("bpm", bpm, BPM_MIN, BPM_MAX);
        beats = readInt("beats", beats, 1, 12);
        denom = readInt("denom", denom, 1, 16);
        if (denom != 4 && denom != 8) { denom = 4; }
        var p = Application.Storage.getValue("pattern");
        pattern = isValidPattern(p, beats) ? p : defaultPattern(beats);
        visual = readBool("visual", visual);
        vibe = readBool("vibe", vibe) && canVibrate();
        sound = readBool("sound", sound) && canPlayTone();
        accVisual = readBool("accVisual", accVisual);
        accVibe = readBool("accVibe", accVibe) && canVibrate();
        accSound = readBool("accSound", accSound) && canPlayTone();
        vibeStrength = readInt("vibeStrength", vibeStrength, 0, 2);
        flashStyle = readInt("flashStyle", flashStyle, 0, 1);
    }

    hidden function isValidPattern(p, n) {
        if (!(p instanceof Array) || p.size() != n) { return false; }
        for (var i = 0; i < n; i++) {
            var v = p[i];
            if (!(v instanceof Number) || v < LVL_MUTE || v > LVL_ACCENT) { return false; }
        }
        return true;
    }

    hidden function readInt(key, def, lo, hi) {
        var v = Application.Storage.getValue(key);
        if (!(v instanceof Number) || v < lo || v > hi) { return def; }
        return v;
    }

    hidden function readBool(key, def) {
        var v = Application.Storage.getValue(key);
        return (v instanceof Boolean) ? v : def;
    }

    function save() {
        Application.Storage.setValue("bpm", bpm);
        Application.Storage.setValue("beats", beats);
        Application.Storage.setValue("denom", denom);
        Application.Storage.setValue("pattern", pattern);
        Application.Storage.setValue("visual", visual);
        Application.Storage.setValue("vibe", vibe);
        Application.Storage.setValue("sound", sound);
        Application.Storage.setValue("accVisual", accVisual);
        Application.Storage.setValue("accVibe", accVibe);
        Application.Storage.setValue("accSound", accSound);
        Application.Storage.setValue("vibeStrength", vibeStrength);
        Application.Storage.setValue("flashStyle", flashStyle);
    }

    function setMeter(num, den) {
        beats = num;
        denom = den;
        pattern = defaultPattern(num);
    }

    function defaultPattern(n) {
        var p = new [n];
        for (var i = 0; i < n; i++) {
            p[i] = (i == 0) ? LVL_ACCENT : LVL_NORMAL;
        }
        return p;
    }

    // Presety akcentów: 0 = na 1, 1 = na 1 i 3 (co drugie), 2 = wszystkie, 3 = brak
    function applyPreset(preset) {
        for (var i = 0; i < beats; i++) {
            var acc = false;
            if (preset == 0) { acc = (i == 0); }
            else if (preset == 1) { acc = (i % 2 == 0); }
            else if (preset == 2) { acc = true; }
            pattern[i] = acc ? LVL_ACCENT : LVL_NORMAL;
        }
    }

    function cycleLevel(i) {
        // Akcent -> Zwykłe -> Cisza -> Akcent
        var l = pattern[i];
        pattern[i] = (l == LVL_ACCENT) ? LVL_NORMAL : ((l == LVL_NORMAL) ? LVL_MUTE : LVL_ACCENT);
    }

    function meterLabel() {
        return beats.toString() + "/" + denom.toString();
    }

    function accentLabel() {
        var s = "";
        for (var i = 0; i < beats; i++) {
            if (pattern[i] == LVL_ACCENT) {
                s += (s.length() > 0 ? ", " : "") + (i + 1).toString();
            }
        }
        return (s.length() > 0) ? s : "-";
    }
}

function clampBpm(v) {
    if (v < BPM_MIN) { return BPM_MIN; }
    if (v > BPM_MAX) { return BPM_MAX; }
    return v;
}

// Włoskie oznaczenie tempa
function tempoName(bpm) {
    if (bpm < 45) { return "Grave"; }
    if (bpm < 60) { return "Largo"; }
    if (bpm < 66) { return "Larghetto"; }
    if (bpm < 76) { return "Adagio"; }
    if (bpm < 108) { return "Andante"; }
    if (bpm < 120) { return "Moderato"; }
    if (bpm < 156) { return "Allegro"; }
    if (bpm < 176) { return "Vivace"; }
    if (bpm < 200) { return "Presto"; }
    return "Prestissimo";
}
