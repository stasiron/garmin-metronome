import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Ekran główny: duże BPM, metrum, kropki taktu, ikony trybów, błysk na uderzenie
class MainView extends WatchUi.View {
    hidden var _bpmLabel;

    function initialize() {
        View.initialize();
    }

    function onLayout(dc) {
        _bpmLabel = WatchUi.loadResource(Rez.Strings.Bpm);
    }

    function onShow() {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        var p = gPrefs;
        var e = gEngine;
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;
        var round = isRoundScreen();

        prepDc(dc);

        var flashing = e.isFlashing();
        var accentFlash = flashing && e.flashLevel() == LVL_ACCENT;
        var flashColor = accentFlash ? C_ACCENT : C_FG;
        var full = flashing && p.flashStyle == 1;

        // Błysk całego ekranu
        if (full) {
            dc.setColor(flashColor, flashColor);
            dc.clear();
        }
        var fg = full ? C_BG : C_FG;
        var sub = full ? C_BG : subColor();
        var subscreen = (WatchUi has :getSubscreen) ? WatchUi.getSubscreen() : null;

        // Łuk tempa u góry (podgląd "suwaka")
        if (round && !full) {
            drawTempoArc(dc, cx, cy, w / 2 - w * 0.075, p.bpm);
        }

        // Błysk – pierścień przy krawędzi
        if (flashing && !full) {
            var pen = (w * 0.04).toNumber();
            if (pen < 4) { pen = 4; }
            dc.setColor(flashColor, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(pen);
            if (round) {
                dc.drawCircle(cx, cy, w / 2 - pen / 2);
            } else {
                dc.drawRectangle(pen / 2, pen / 2, w - pen, h - pen);
            }
            dc.setPenWidth(1);
        }

        // Metrum i nazwa tempa
        dc.setColor(sub, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.24, Graphics.FONT_XTINY,
            (subscreen != null) ? p.meterLabel() : (p.meterLabel() + "  ·  " + tempoName(p.bpm)),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // BPM
        dc.setColor(fg, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.45, Graphics.FONT_NUMBER_THAI_HOT, p.bpm.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(sub, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.615, Graphics.FONT_XTINY, _bpmLabel,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Kropki taktu
        var pts = beatDotLayout(p.beats, cx, h * 0.725, w * 0.55, w * 0.075);
        drawBeatDots(dc, p.pattern, p.beats, pts, e.currentBeat(), -1, full ? C_BG : null);

        // Ikony trybów
        drawModes(dc, cx, h * 0.855, w * 0.075, full);

        // Podpowiedź przy przycisku START
        drawStartHint(dc, w, h, round, e.isRunning(), full, subscreen);

        // Ikona menu przy przycisku GÓRA (przytrzymanie = menu)
        drawMenuHint(dc, w, h, full);
    }

    // Trzy kreski przy lewej krawędzi (FR965: przycisk GÓRA)
    hidden function drawMenuHint(dc, w, h, full) {
        var x = w * 0.075;
        var y = h * 0.5;
        var s = w * 0.03;
        if (s < 4) { s = 4; }
        dc.setColor(full ? C_BG : subColor(), Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(2);
        for (var i = -1; i <= 1; i++) {
            dc.drawLine(x - s * 0.5, y + i * s * 0.6, x + s, y + i * s * 0.6);
        }
        dc.setPenWidth(1);
    }

    hidden function drawTempoArc(dc, cx, cy, r, bpm) {
        var a0 = 140;
        var a1 = 40;
        var frac = (bpm - BPM_MIN).toFloat() / (BPM_MAX - BPM_MIN);
        var av = a0 - frac * (a0 - a1);
        var low = isLowColor();
        dc.setPenWidth(low ? 1 : 3);
        dc.setColor(low ? C_FG : C_DIM, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, a0, a1);
        dc.setPenWidth(3);
        dc.setColor(low ? C_FG : C_MID, Graphics.COLOR_TRANSPARENT);
        if (av < a0 - 0.5) {
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, a0, av);
        }
        var pt = arcPoint(cx, cy, r, av);
        dc.setColor(C_FG, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(pt[0], pt[1], 5);
        dc.setPenWidth(1);
    }

    hidden function drawModes(dc, cx, y, s, full) {
        var p = gPrefs;
        var kinds = [];
        var colors = [];
        kinds.add(0);
        colors.add(modeColor(p.visual, p.accVisual));
        if (canVibrate()) {
            kinds.add(1);
            colors.add(modeColor(p.vibe, p.accVibe));
        }
        if (canPlayTone()) {
            kinds.add(2);
            colors.add(modeColor(p.sound, p.accSound));
        }
        if (isLowColor()) {
            // bez szarości pokazujemy tylko aktywne tryby
            var k2 = [];
            var c2 = [];
            for (var j = 0; j < kinds.size(); j++) {
                if (colors[j] != C_DIM) { k2.add(kinds[j]); c2.add(colors[j]); }
            }
            kinds = k2;
            colors = c2;
        }
        var gap = s * 1.5;
        var x0 = cx - (kinds.size() - 1) * gap / 2;
        for (var i = 0; i < kinds.size(); i++) {
            var c = colors[i];
            if (isLowColor() && c == C_DIM) { continue; } // wyłączony tryb: brak ikony
            if (full) { c = (c == C_DIM) ? C_MID : C_BG; }
            drawModeIcon(dc, kinds[i], x0 + i * gap, y, s, c);
        }
    }

    // Trójkąt (stop) lub pauza (gra) przy przycisku START (prawy górny róg)
    hidden function drawStartHint(dc, w, h, round, running, full, subscreen) {
        var x;
        var y;
        var s = w * 0.028;
        if (subscreen != null) {
            // Instinct: ikona start/pauza w okienku subscreen
            x = subscreen.x + subscreen.width / 2;
            y = subscreen.y + subscreen.height / 2;
            s = subscreen.width * 0.16;
        } else if (round) {
            var pt = arcPoint(w / 2, h / 2, w / 2 - w * 0.07, 30);
            x = pt[0];
            y = pt[1];
        } else {
            x = w - w * 0.08;
            y = h * 0.2;
        }
        dc.setColor(full ? C_BG : (running ? subColor() : C_FG), Graphics.COLOR_TRANSPARENT);
        if (running) {
            dc.fillRectangle(x - s * 0.8, y - s, s * 0.55, s * 2);
            dc.fillRectangle(x + s * 0.25, y - s, s * 0.55, s * 2);
        } else {
            dc.fillPolygon([[x - s * 0.7, y - s], [x + s, y], [x - s * 0.7, y + s]]);
        }
    }
}

class MainDelegate extends WatchUi.BehaviorDelegate {

    function initialize() {
        BehaviorDelegate.initialize();
    }

    // START / dotknięcie ekranu: start-stop
    function onSelect() {
        gEngine.toggle();
        return true;
    }

    // GÓRA / przesunięcie w dół: +1 BPM
    function onPreviousPage() {
        gEngine.setBpm(gPrefs.bpm + 1);
        return true;
    }

    // DÓŁ / przesunięcie w górę: -1 BPM
    function onNextPage() {
        gEngine.setBpm(gPrefs.bpm - 1);
        return true;
    }

    function onMenu() {
        openMainMenu();
        return true;
    }

    // Ekran dotykowy: stuknięcie w BPM = suwak tempa, w lewą krawędź = menu,
    // w napis metrum/tempa = wybijanie tempa, gdzie indziej = start/stop
    function onTap(evt) {
        var xy = evt.getCoordinates();
        var ds = System.getDeviceSettings();
        var w = ds.screenWidth;
        var h = ds.screenHeight;
        var x = xy[0];
        var y = xy[1];
        if (x < w * 0.18 && y > h * 0.3 && y < h * 0.7) {
            openMainMenu();
        } else if (y > h * 0.17 && y < h * 0.31) {
            var tv = new TapView();
            WatchUi.pushView(tv, new TapDelegate(tv, null), WatchUi.SLIDE_LEFT);
        } else if (y >= h * 0.31 && y < h * 0.66 && (x - w / 2).abs() < w * 0.32) {
            var v = new TempoView();
            WatchUi.pushView(v, new TempoDelegate(v, null), WatchUi.SLIDE_LEFT);
        } else {
            gEngine.toggle();
        }
        return true;
    }

    // WSTECZ: najpierw zatrzymuje, dopiero potem wychodzi
    function onBack() {
        if (gEngine.isRunning()) {
            gEngine.stop();
            return true;
        }
        gPrefs.save();
        return false;
    }
}
