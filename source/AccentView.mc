import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Edytor wzoru akcentów: GÓRA/DÓŁ wybór uderzenia, START zmienia poziom
// (Akcent -> Zwykłe -> Cisza). Na ekranie dotykowym: stuknij kropkę.
class AccentView extends WatchUi.View {
    var sel = 0;
    hidden var _names;
    hidden var _title;

    function initialize() {
        View.initialize();
    }

    function onLayout(dc) {
        _names = [
            WatchUi.loadResource(Rez.Strings.LevelMute),
            WatchUi.loadResource(Rez.Strings.LevelNormal),
            WatchUi.loadResource(Rez.Strings.LevelAccent)
        ];
        _title = WatchUi.loadResource(Rez.Strings.Accents);
    }

    function layout(w, h) {
        return beatDotLayout(gPrefs.beats, w / 2, h * 0.5, w * 0.72, w * 0.11);
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;
        var p = gPrefs;
        if (sel >= p.beats) { sel = 0; }
        prepDc(dc);

        dc.setColor(subColor(), Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.2, Graphics.FONT_XTINY, _title + "  ·  " + p.meterLabel(),
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var pts = layout(w, h);
        // Numery uderzeń nad kropkami (tylko przy jednym rzędzie)
        if (p.beats <= 6) {
            for (var i = 0; i < p.beats; i++) {
                dc.setColor(i == sel ? C_FG : dimColor(), Graphics.COLOR_TRANSPARENT);
                dc.drawText(pts[i][0], pts[i][1] - pts[p.beats] * 3.4, Graphics.FONT_XTINY,
                    (i + 1).toString(), Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            }
        }
        drawBeatDots(dc, p.pattern, p.beats, pts, sel, sel, null);

        var lvl = p.pattern[sel];
        dc.setColor(lvl == LVL_ACCENT ? C_ACCENT : C_FG, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.74, Graphics.FONT_SMALL,
            (sel + 1).toString() + ": " + _names[lvl],
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Indeks kropki najbliższej punktowi (lub -1)
    function hit(x, y) {
        var ds = System.getDeviceSettings();
        var pts = layout(ds.screenWidth, ds.screenHeight);
        var n = gPrefs.beats;
        var best = -1;
        var bestD = (pts[n] * 4) * (pts[n] * 4);
        for (var i = 0; i < n; i++) {
            var dx = pts[i][0] - x;
            var dy = pts[i][1] - y;
            var d = dx * dx + dy * dy;
            if (d < bestD) { bestD = d; best = i; }
        }
        return best;
    }
}

class AccentDelegate extends WatchUi.BehaviorDelegate {
    hidden var _view;
    hidden var _item;

    function initialize(view, item) {
        BehaviorDelegate.initialize();
        _view = view;
        _item = item;
    }

    function onPreviousPage() {
        var n = gPrefs.beats;
        _view.sel = (_view.sel + n - 1) % n;
        WatchUi.requestUpdate();
        return true;
    }

    function onNextPage() {
        _view.sel = (_view.sel + 1) % gPrefs.beats;
        WatchUi.requestUpdate();
        return true;
    }

    function onSelect() {
        gPrefs.cycleLevel(_view.sel);
        WatchUi.requestUpdate();
        return true;
    }

    function onTap(evt) {
        var c = evt.getCoordinates();
        var i = _view.hit(c[0], c[1]);
        if (i < 0) { return true; }
        if (i == _view.sel) {
            gPrefs.cycleLevel(i);
        } else {
            _view.sel = i;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() {
        gPrefs.save();
        if (_item != null) { _item.setSubLabel(gPrefs.accentLabel()); }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }
}
