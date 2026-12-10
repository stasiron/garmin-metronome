import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

function str(id) {
    return WatchUi.loadResource(id);
}

function bpmSub() {
    return gPrefs.bpm.toString() + " " + str(Rez.Strings.Bpm);
}

function vibeStrengthLabel(v) {
    var ids = [Rez.Strings.Weak, Rez.Strings.Medium, Rez.Strings.Strong];
    return str(ids[v]);
}

function flashStyleLabel(v) {
    return str(v == 0 ? Rez.Strings.Ring : Rez.Strings.FullScreen);
}

// Podpis pod przełącznikiem: ostrzeżenie, gdy dźwięki/wibracje są wyłączone w ustawieniach zegarka
function systemWarning(kind) {
    var ds = System.getDeviceSettings();
    if (kind == :vibe && (ds has :vibrateOn) && !ds.vibrateOn) {
        return str(Rez.Strings.DisabledInSettings);
    }
    if (kind == :sound && (ds has :tonesOn) && !ds.tonesOn) {
        return str(Rez.Strings.DisabledInSettings);
    }
    return null;
}

function openMainMenu() {
    var p = gPrefs;
    var m = new WatchUi.Menu2({:title => str(Rez.Strings.AppName)});
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.Tempo), bpmSub(), :tempo, null));
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.TapTempo), null, :tap, null));
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.Meter), p.meterLabel(), :meter, null));
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.Accents), p.accentLabel(), :accents, null));
    m.addItem(new WatchUi.ToggleMenuItem(str(Rez.Strings.Visual), null, :visual, p.visual, null));
    if (canVibrate()) {
        m.addItem(new WatchUi.ToggleMenuItem(str(Rez.Strings.Vibration), systemWarning(:vibe), :vibe, p.vibe, null));
    }
    if (canPlayTone()) {
        m.addItem(new WatchUi.ToggleMenuItem(str(Rez.Strings.Sound), systemWarning(:sound), :sound, p.sound, null));
    }
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.AccentExtra), str(Rez.Strings.AccentExtraSub), :accExtra, null));
    if (canVibrate()) {
        m.addItem(new WatchUi.MenuItem(str(Rez.Strings.VibeStrength), vibeStrengthLabel(p.vibeStrength), :vibeStrength, null));
    }
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.FlashStyle), flashStyleLabel(p.flashStyle), :flashStyle, null));
    WatchUi.pushView(m, new MainMenuDelegate(), WatchUi.SLIDE_LEFT);
}

class MainMenuDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
        var id = item.getId();
        var p = gPrefs;
        if (id == :tempo) {
            var v = new TempoView();
            WatchUi.pushView(v, new TempoDelegate(v, item), WatchUi.SLIDE_LEFT);
        } else if (id == :tap) {
            var tv = new TapView();
            WatchUi.pushView(tv, new TapDelegate(tv, null), WatchUi.SLIDE_LEFT);
        } else if (id == :meter) {
            openMeterMenu(item);
        } else if (id == :accents) {
            openAccentMenu(item);
        } else if (id == :visual) {
            p.visual = isOn(item);
            changed();
        } else if (id == :vibe) {
            p.vibe = isOn(item);
            changed();
        } else if (id == :sound) {
            p.sound = isOn(item);
            changed();
        } else if (id == :accExtra) {
            openAccentExtraMenu();
        } else if (id == :vibeStrength) {
            openChoiceMenu(str(Rez.Strings.VibeStrength),
                [vibeStrengthLabel(0), vibeStrengthLabel(1), vibeStrengthLabel(2)],
                p.vibeStrength, :vibeStrength, item);
        } else if (id == :flashStyle) {
            openChoiceMenu(str(Rez.Strings.FlashStyle),
                [flashStyleLabel(0), flashStyleLabel(1)], p.flashStyle, :flashStyle, item);
        }
    }

    function onBack() {
        gPrefs.save();
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

function changed() {
    gEngine.refresh();
    gPrefs.save();
    WatchUi.requestUpdate();
}

// ---- Metrum ----
function openMeterMenu(parentItem) {
    var m = new WatchUi.Menu2({:title => str(Rez.Strings.Meter)});
    var cur = 0;
    for (var i = 0; i < METERS.size(); i++) {
        var mt = METERS[i];
        m.addItem(new WatchUi.MenuItem(mt[0].toString() + "/" + mt[1].toString(), null, i, null));
        if (mt[0] == gPrefs.beats && mt[1] == gPrefs.denom) { cur = i; }
    }
    m.setFocus(cur);
    WatchUi.pushView(m, new MeterMenuDelegate(parentItem), WatchUi.SLIDE_LEFT);
}

class MeterMenuDelegate extends WatchUi.Menu2InputDelegate {
    hidden var _parent;

    function initialize(parent) {
        Menu2InputDelegate.initialize();
        _parent = parent;
    }

    function onSelect(item) {
        var mt = METERS[item.getId() as Number];
        gPrefs.setMeter(mt[0], mt[1]);
        changed();
        _parent.setSubLabel(gPrefs.meterLabel());
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

// ---- Akcenty: edytor + presety ----
function openAccentMenu(parentItem) {
    var m = new WatchUi.Menu2({:title => str(Rez.Strings.Accents)});
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.EditAccents), null, :edit, null));
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.PresetOne), null, 0, null));
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.PresetOneThree), null, 1, null));
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.PresetAll), null, 2, null));
    m.addItem(new WatchUi.MenuItem(str(Rez.Strings.PresetNone), null, 3, null));
    WatchUi.pushView(m, new AccentMenuDelegate(parentItem), WatchUi.SLIDE_LEFT);
}

class AccentMenuDelegate extends WatchUi.Menu2InputDelegate {
    hidden var _parent;

    function initialize(parent) {
        Menu2InputDelegate.initialize();
        _parent = parent;
    }

    function onSelect(item) {
        var id = item.getId();
        if (id == :edit) {
            var v = new AccentView();
            WatchUi.pushView(v, new AccentDelegate(v, _parent), WatchUi.SLIDE_LEFT);
            return;
        }
        gPrefs.applyPreset(id);
        changed();
        _parent.setSubLabel(gPrefs.accentLabel());
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

// ---- Co dodaje akcent ----
function openAccentExtraMenu() {
    var p = gPrefs;
    var m = new WatchUi.Menu2({:title => str(Rez.Strings.AccentExtra)});
    m.addItem(new WatchUi.ToggleMenuItem(str(Rez.Strings.Visual), null, :accVisual, p.accVisual, null));
    if (canVibrate()) {
        m.addItem(new WatchUi.ToggleMenuItem(str(Rez.Strings.Vibration), str(Rez.Strings.VibeAccentSub), :accVibe, p.accVibe, null));
    }
    if (canPlayTone()) {
        m.addItem(new WatchUi.ToggleMenuItem(str(Rez.Strings.Sound), str(Rez.Strings.SoundAccentSub), :accSound, p.accSound, null));
    }
    WatchUi.pushView(m, new AccentExtraDelegate(), WatchUi.SLIDE_LEFT);
}

class AccentExtraDelegate extends WatchUi.Menu2InputDelegate {

    function initialize() {
        Menu2InputDelegate.initialize();
    }

    function onSelect(item) {
        var id = item.getId();
        var p = gPrefs;
        if (id == :accVisual) { p.accVisual = isOn(item); }
        else if (id == :accVibe) { p.accVibe = isOn(item); }
        else if (id == :accSound) { p.accSound = isOn(item); }
        changed();
    }
}

// ---- Uniwersalne menu wyboru ----
function openChoiceMenu(title, labels, current, key, parentItem) {
    var m = new WatchUi.Menu2({:title => title});
    for (var i = 0; i < labels.size(); i++) {
        m.addItem(new WatchUi.MenuItem(labels[i], null, i, null));
    }
    m.setFocus(current);
    WatchUi.pushView(m, new ChoiceDelegate(key, parentItem), WatchUi.SLIDE_LEFT);
}

class ChoiceDelegate extends WatchUi.Menu2InputDelegate {
    hidden var _key;
    hidden var _parent;

    function initialize(key, parent) {
        Menu2InputDelegate.initialize();
        _key = key;
        _parent = parent;
    }

    function onSelect(item) {
        var v = item.getId();
        if (_key == :vibeStrength) {
            gPrefs.vibeStrength = v;
            _parent.setSubLabel(vibeStrengthLabel(v));
        } else if (_key == :flashStyle) {
            gPrefs.flashStyle = v;
            _parent.setSubLabel(flashStyleLabel(v));
        }
        changed();
        if (_key == :vibeStrength) { gEngine.previewVibe(); }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }
}

function isOn(item as WatchUi.MenuItem) as Boolean {
    return (item as WatchUi.ToggleMenuItem).isEnabled();
}
