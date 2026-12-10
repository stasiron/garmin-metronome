import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Wybijanie tempa: każde stuknięcie w ekran lub naciśnięcie START/GÓRA/DÓŁ to jedno uderzenie.
// Liczony jest moment NACIŚNIĘCIA (onKeyPressed), nie puszczenia przycisku.
// WSTECZ zatwierdza. Jeśli metronom grał, wznawia się w fazie z wybitymi uderzeniami.
const TAP_RESET_MS = 2500;
const TAP_KEEP = 8;

class TapView extends WatchUi.View {
    var taps = [];
    var bpm = null;
    var pulse = false;
    hidden var _hint;
    hidden var _bpmLabel;

    function initialize() {
        View.initialize();
    }

    function onLayout(dc) {
        _hint = WatchUi.loadResource(Rez.Strings.TapHint);
        _bpmLabel = WatchUi.loadResource(Rez.Strings.Bpm);
    }

    function registerTap() {
        var now = System.getTimer();
        if (taps.size() > 0 && (now - taps[taps.size() - 1]) > TAP_RESET_MS) {
            taps = [];
        }
        taps.add(now);
        if (taps.size() > TAP_KEEP) {
            taps = taps.slice(1, null);
        }
        var n = taps.size();
        if (n >= 2) {
            var avg = (taps[n - 1] - taps[0]).toFloat() / (n - 1);
            if (avg > 0) {
                bpm = clampBpm(Math.round(60000.0 / avg).toNumber());
            }
        }
        pulse = !pulse;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        prepDc(dc);

        // Delikatny pierścień potwierdzający każde stuknięcie
        if (taps.size() > 0) {
            var pen = (w * 0.02).toNumber();
            if (pen < 3) { pen = 3; }
            dc.setPenWidth(pen);
            dc.setColor(pulse ? C_FG : subColor(), Graphics.COLOR_TRANSPARENT);
            if (isRoundScreen()) {
                dc.drawCircle(cx, h / 2, w / 2 - pen / 2);
            } else {
                dc.drawRectangle(pen / 2, pen / 2, w - pen, h - pen);
            }
            dc.setPenWidth(1);
        }

        dc.setColor(subColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.25, Graphics.FONT_XTINY, _hint,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(C_FG, Graphics.COLOR_TRANSPARENT);
        if (bpm != null) {
            dc.drawText(cx, h * 0.47, Graphics.FONT_NUMBER_THAI_HOT, bpm.toString(),
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        } else {
            dc.setColor(dimColor(), Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h * 0.47, Graphics.FONT_NUMBER_THAI_HOT, "--",
                Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        dc.setColor(subColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.64, Graphics.FONT_XTINY, _bpmLabel,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // Kropki: ile stuknięć w bieżącej serii
        var n = taps.size();
        var pts = beatDotLayout(TAP_KEEP, cx, h * 0.76, w * 0.5, w * 0.06);
        var r = pts[TAP_KEEP];
        for (var i = 0; i < TAP_KEEP; i++) {
            dc.setColor(i < n ? C_FG : dimColor(), Graphics.COLOR_TRANSPARENT);
            if (i >= n && isLowColor()) {
                dc.drawCircle(pts[i][0], pts[i][1], r * 0.8);
            } else {
                dc.fillCircle(pts[i][0], pts[i][1], r * 0.8);
            }
        }
    }
}

class TapDelegate extends WatchUi.InputDelegate {
    hidden var _view;
    hidden var _item;
    hidden var _wasRunning;

    function initialize(view, item) {
        InputDelegate.initialize();
        _view = view;
        _item = item;
        _wasRunning = gEngine.isRunning();
        if (_wasRunning) { gEngine.stop(); }
    }

    function onKeyPressed(evt) {
        var k = evt.getKey();
        if (k == WatchUi.KEY_ENTER || k == WatchUi.KEY_UP || k == WatchUi.KEY_DOWN) {
            _view.registerTap();
            return true;
        }
        return false;
    }

    function onKey(evt) {
        var k = evt.getKey();
        if (k == WatchUi.KEY_ESC) {
            finish();
            return true;
        }
        // pozostałe przyciski obsługuje onKeyPressed
        return (k == WatchUi.KEY_ENTER || k == WatchUi.KEY_UP || k == WatchUi.KEY_DOWN);
    }

    function onTap(evt) {
        _view.registerTap();
        return true;
    }

    function onSwipe(evt) {
        if (evt.getDirection() == WatchUi.SWIPE_RIGHT) {
            finish();
            return true;
        }
        return false;
    }

    hidden function finish() {
        var bpm = _view.bpm;
        if (bpm != null) {
            gPrefs.bpm = bpm;
            gPrefs.save();
            var taps = _view.taps;
            if (_wasRunning && taps.size() >= 2) {
                // Kontynuuj w rytmie wybitych uderzeń
                var last = taps[taps.size() - 1].toLong();
                gEngine.startAligned(last, taps.size() - 1);
            } else {
                gEngine.setBpm(bpm);
                if (_wasRunning) { gEngine.start(); }
            }
            if (_item != null) {
                _item.setSubLabel(bpm.toString() + " " + WatchUi.loadResource(Rez.Strings.Bpm));
            }
        } else if (_wasRunning) {
            gEngine.start();
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}
