import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// Wspólne kolory i elementy rysowania
const C_BG = Graphics.COLOR_BLACK;
const C_FG = Graphics.COLOR_WHITE;
const C_DIM = Graphics.COLOR_DK_GRAY;
const C_MID = Graphics.COLOR_LT_GRAY;

// Ekrany bez odcieni szarości (np. Instinct, FR55): elementy "przygaszone"
// rysujemy konturem w bieli zamiast ciemnoszarym wypełnieniem.
(:hicolor)
function isLowColor() { return false; }
(:lowcolor)
function isLowColor() { return true; }

// Kolor drugoplanowy (napisy pomocnicze)
function subColor() {
    return isLowColor() ? C_FG : C_MID;
}
const C_ACCENT = Graphics.COLOR_ORANGE;

function prepDc(dc) {
    if (dc has :setAntiAlias) { dc.setAntiAlias(true); }
    dc.setColor(C_BG, C_BG);
    dc.clear();
}

// Pozycje kropek taktu: zwraca [[x, y], ...] oraz promień bazowy jako ostatni element
function beatDotLayout(n, cx, y, maxWidth, maxSpacing) {
    var rows = (n > 6) ? 2 : 1;
    var perRow = (rows == 2) ? ((n + 1) / 2) : n;
    var spacing = maxWidth / perRow;
    if (spacing > maxSpacing) { spacing = maxSpacing; }
    var r = spacing * 0.28;
    var pts = new [n + 1];
    for (var i = 0; i < n; i++) {
        var row = (rows == 2 && i >= perRow) ? 1 : 0;
        var idx = (row == 1) ? (i - perRow) : i;
        var cnt = (row == 1) ? (n - perRow) : perRow;
        var x = cx + (idx - (cnt - 1) / 2.0) * spacing;
        var yy = y + (rows == 2 ? (row == 0 ? -spacing * 0.5 : spacing * 0.5) : 0);
        pts[i] = [x, yy];
    }
    pts[n] = r;
    return pts;
}

// Rysuje kropki taktu. current = indeks bieżącego uderzenia (-1 brak), selected = zaznaczenie w edytorze
function drawBeatDots(dc, pattern, n, pts, current, selected, fgOverride) {
    var r = pts[n];
    for (var i = 0; i < n; i++) {
        var x = pts[i][0];
        var y = pts[i][1];
        var lvl = (i < pattern.size()) ? pattern[i] : LVL_NORMAL;
        var isCur = (i == current);
        var color;
        if (fgOverride != null) {
            color = fgOverride;
        } else if (isCur) {
            color = (lvl == LVL_ACCENT) ? C_ACCENT : C_FG;
        } else {
            color = (lvl == LVL_ACCENT) ? C_MID : C_DIM;
        }
        if (isLowColor() && fgOverride == null && !isCur) {
            // brak szarości: nieaktywne uderzenia jako kontury
            dc.setColor(C_FG, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(1);
            dc.drawCircle(x, y, (lvl == LVL_ACCENT) ? r * 1.35 : (lvl == LVL_NORMAL ? r : r * 0.45));
            if (i == selected) { dc.drawCircle(x, y, r * 2.0); }
            continue;
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (lvl == LVL_ACCENT) {
            dc.fillCircle(x, y, r * 1.35);
        } else if (lvl == LVL_NORMAL) {
            dc.fillCircle(x, y, r);
        } else {
            dc.setPenWidth(2);
            dc.drawCircle(x, y, r);
        }
        if (i == selected) {
            dc.setColor(C_FG, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawCircle(x, y, r * 2.0);
        }
    }
    dc.setPenWidth(1);
}

// Ikony trybów. kind: 0 wizualny, 1 wibracje, 2 dźwięk. s = rozmiar
function drawModeIcon(dc, kind, x, y, s, color) {
    dc.setColor(color, Graphics.COLOR_TRANSPARENT);
    if (kind == 0) {
        dc.setPenWidth(2);
        dc.drawCircle(x, y, s * 0.42);
        dc.fillCircle(x, y, s * 0.18);
    } else if (kind == 1) {
        var bw = s * 0.36;
        var bh = s * 0.7;
        dc.setPenWidth(2);
        dc.drawRoundedRectangle(x - bw / 2, y - bh / 2, bw, bh, s * 0.08);
        var lx = s * 0.36;
        var lh = s * 0.22;
        dc.drawLine(x - lx, y - lh, x - lx, y + lh);
        dc.drawLine(x + lx, y - lh, x + lx, y + lh);
    } else {
        var k = s;
        dc.fillPolygon([
            [x - 0.42 * k, y - 0.14 * k], [x - 0.18 * k, y - 0.14 * k], [x + 0.06 * k, y - 0.38 * k],
            [x + 0.06 * k, y + 0.38 * k], [x - 0.18 * k, y + 0.14 * k], [x - 0.42 * k, y + 0.14 * k]
        ]);
        dc.setPenWidth(2);
        dc.drawArc(x + 0.06 * k, y, 0.3 * k, Graphics.ARC_COUNTER_CLOCKWISE, -45, 45);
    }
    dc.setPenWidth(1);
}

// Kolor ikony trybu: biały = każde uderzenie, pomarańczowy = tylko akcent, ciemny = wyłączony
function modeColor(all, accentOnly) {
    if (all) { return C_FG; }
    if (accentOnly) { return C_ACCENT; }
    return C_DIM;
}

function degToRad(d) {
    return d * Math.PI / 180.0;
}

// Punkt na okręgu w układzie Garmina (0° = godz. 3, rośnie przeciwnie do wskazówek)
function arcPoint(cx, cy, r, deg) {
    var a = degToRad(deg);
    return [cx + r * Math.cos(a), cy - r * Math.sin(a)];
}

// Kolor elementów przygaszonych (na ekranach bez szarości – biały)
function dimColor() {
    return isLowColor() ? C_FG : C_DIM;
}
