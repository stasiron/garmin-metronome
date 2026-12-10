import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Suwak tempa: łuk 270° wokół tarczy (lub pasek na ekranach prostokątnych).
// GÓRA/DÓŁ = ± krok, START = zmiana kroku 1 <-> 10, przeciąganie palcem = ustawienie wprost.
const ARC_START = 225;
const ARC_SWEEP = 270;

class TempoView extends WatchUi.View {
    var step = 1;
    hidden var _stepLabel;
    hidden var _bpmLabel;

    function initialize() {
        View.initialize();
    }

    function onLayout(dc) {
        _stepLabel = WatchUi.loadResource(Rez.Strings.Step);
        _bpmLabel = WatchUi.loadResource(Rez.Strings.Bpm);
    }

    function sliderRadius(w) {
        return w / 2 - w * 0.09;
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var cy = h / 2;
        var bpm = gPrefs.bpm;
        var frac = (bpm - BPM_MIN).toFloat() / (BPM_MAX - BPM_MIN);

        prepDc(dc);

        if (isRoundScreen()) {
            var r = sliderRadius(w);
            var av = ARC_START - frac * ARC_SWEEP;
            var pen = (w * 0.025).toNumber();
            if (pen < 3) { pen = 3; }
            dc.setPenWidth(isLowColor() ? 1 : pen);
            dc.setColor(dimColor(), Graphics.COLOR_TRANSPARENT);
            dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, ARC_START, ARC_START - ARC_SWEEP + 360);
            dc.setPenWidth(pen);
            if (frac > 0.002) {
                dc.setColor(C_FG, Graphics.COLOR_TRANSPARENT);
                dc.drawArc(cx, cy, r, Graphics.ARC_CLOCKWISE, ARC_START, (av < 0) ? av + 360 : av);
            }
            dc.setPenWidth(1);
            var pt = arcPoint(cx, cy, r, av);
            dc.setColor(C_FG, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(pt[0], pt[1], pen * 1.6);
            dc.setColor(C_BG, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(pt[0], pt[1], pen * 0.7);
        } else {
            var x0 = w * 0.12;
            var x1 = w * 0.88;
            var y = h * 0.82;
            dc.setColor(dimColor(), Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x0, y - 3, x1 - x0, 6, 3);
            dc.setColor(C_FG, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(x0, y - 3, (x1 - x0) * frac, 6, 3);
            dc.fillCircle(x0 + (x1 - x0) * frac, y, 9);
        }

        dc.setColor(subColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.27, Graphics.FONT_XTINY, tempoName(bpm),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(C_FG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.47, Graphics.FONT_NUMBER_THAI_HOT, bpm.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(subColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.64, Graphics.FONT_XTINY, _bpmLabel,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(step == 1 ? dimColor() : C_ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.74, Graphics.FONT_XTINY, _stepLabel + " ±" + step.toString(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Zamiana punktu dotyku na BPM (null gdy poza suwakiem)
    function bpmFromPoint(x, y) {
        var ds = System.getDeviceSettings();
        var w = ds.screenWidth;
        var h = ds.screenHeight;
        var frac;
        if (isRoundScreen()) {
            var dx = x - w / 2.0;
            var dy = h / 2.0 - y;
            var dist = Math.sqrt(dx * dx + dy * dy);
            if (dist < w * 0.22) { return null; } // środek ekranu ignorujemy
            var ang = Math.atan2(dy, dx) * 180.0 / Math.PI;
            var d = ARC_START - ang;
            while (d < 0) { d += 360; }
            while (d >= 360) { d -= 360; }
            if (d > ARC_SWEEP) {
                // dolna przerwa: przyciągnij do bliższego końca
                frac = (d > ARC_SWEEP + (360 - ARC_SWEEP) / 2) ? 0.0 : 1.0;
            } else {
                frac = d / ARC_SWEEP;
            }
        } else {
            frac = (x - w * 0.12) / (w * 0.76);
            if (frac < 0) { frac = 0.0; }
            if (frac > 1) { frac = 1.0; }
        }
        return Math.round(BPM_MIN + frac * (BPM_MAX - BPM_MIN)).toNumber();
    }
}

class TempoDelegate extends WatchUi.BehaviorDelegate {
    hidden var _view;
    hidden var _item;
    hidden var _lastDrag = 0;

    function initialize(view, item) {
        BehaviorDelegate.initialize();
        _view = view;
        _item = item;
    }

    hidden function change(delta) {
        gEngine.setBpm(gPrefs.bpm + delta);
    }

    hidden function dragRecent() {
        return (System.getTimer() - _lastDrag) < 600;
    }

    function onPreviousPage() {
        if (dragRecent()) { return true; }
        change(_view.step);
        return true;
    }

    function onNextPage() {
        if (dragRecent()) { return true; }
        change(-_view.step);
        return true;
    }

    // START – przełącza krok 1 / 10
    function onSelect() {
        if (dragRecent()) { return true; }
        _view.step = (_view.step == 1) ? 10 : 1;
        WatchUi.requestUpdate();
        return true;
    }

    function onTap(evt) {
        var c = evt.getCoordinates();
        var v = _view.bpmFromPoint(c[0], c[1]);
        if (v == null) { return false; } // tap w środku -> onSelect (zmiana kroku)
        _lastDrag = System.getTimer();
        gEngine.setBpm(v);
        return true;
    }

    function onDrag(evt) {
        var c = evt.getCoordinates();
        var v = _view.bpmFromPoint(c[0], c[1]);
        _lastDrag = System.getTimer();
        if (v != null && v != gPrefs.bpm) {
            gEngine.setBpm(v);
        }
        return true;
    }

    function onBack() {
        gPrefs.save();
        if (_item != null) {
            _item.setSubLabel(gPrefs.bpm.toString() + " " + WatchUi.loadResource(Rez.Strings.Bpm));
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
