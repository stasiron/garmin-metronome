import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Silnik metronomu.
//
// Precyzja: każde uderzenie ma czas docelowy liczony absolutnie
//   target(n) = anchor + n * interval   (interval w Double, ms)
// a timer jest jednorazowy i za każdym razem uzbrajany na (target - teraz).
// Dzięki temu opóźnienia timera i rysowania NIE kumulują się (brak dryfu),
// a błąd pojedynczego uderzenia ogranicza się do jittera systemu.
// Sygnały (dźwięk/wibracja) są wysyłane jako pierwsze, rysowanie dopiero potem.
class Engine {
    hidden var _prefs;
    hidden var _timer;
    hidden var _running = false;

    hidden var _anchor = 0l;        // Long, ms
    hidden var _n = 0;              // numer uderzenia od kotwicy
    hidden var _interval = 500.0d;  // Double, ms
    hidden var _pending = 0l;       // czas docelowy najbliższego uderzenia
    hidden var _played = 0l;        // czas docelowy ostatnio zagranego uderzenia
    hidden var _comp = 0.0;         // adaptacyjna kompensacja stałego opóźnienia timera (ms)
    hidden var _phase = 0;          // 0 = czekam na uderzenie, 1 = czekam na zgaszenie błysku

    hidden var _beat = -1;          // indeks uderzenia w takcie
    hidden var _flash = false;
    hidden var _flashLevel = LVL_NORMAL;
    hidden var _flashMs = 100;

    // Gotowe profile (tworzone raz, żeby nie alokować pamięci w trakcie grania)
    hidden var _vibeN = null;
    hidden var _vibeA = null;
    hidden var _toneN = null;
    hidden var _toneA = null;

    function initialize(prefs) {
        _prefs = prefs;
        _timer = new Timer.Timer();
        refresh();
    }

    function isRunning() { return _running; }
    function isFlashing() { return _flash; }
    function flashLevel() { return _flashLevel; }
    function currentBeat() { return _running ? _beat : -1; }

    // Przelicza profile sygnałów po zmianie ustawień lub tempa
    function refresh() {
        _interval = 60000.0d / _prefs.bpm;
        var iv = _interval.toNumber();

        _flashMs = iv - 90;
        if (_flashMs > 100) { _flashMs = 100; }
        if (_flashMs < 50) { _flashMs = 50; }

        if (canVibrate()) {
            var duties = [35, 65, 100];
            var lens = [40, 50, 60];
            var duty = duties[_prefs.vibeStrength];
            var len = lens[_prefs.vibeStrength];
            var accLen = len * 2;
            var cap = (iv * 0.6).toNumber();
            if (accLen > cap) { accLen = cap; }
            if (len > cap) { len = cap; }
            _vibeN = [new Attention.VibeProfile(duty, len)];
            _vibeA = [new Attention.VibeProfile(100, accLen)];
        }

        if (canPlayTone()) {
            if (Attention has :ToneProfile) {
                _toneN = {:toneProfile => [new Attention.ToneProfile(2000, 30)]};
                _toneA = {:toneProfile => [new Attention.ToneProfile(3000, 45)]};
            } else {
                _toneN = Attention.TONE_KEY;
                _toneA = Attention.TONE_LOUD_BEEP;
            }
        }
    }

    // Podgląd siły wibracji (po zmianie w menu)
    function previewVibe() {
        if (_vibeN != null) { Attention.vibrate(_vibeN); }
    }

    function toggle() {
        if (_running) { stop(); } else { start(); }
    }

    function start() {
        refresh();
        _running = true;
        _anchor = nowMs();
        _pending = _anchor;
        _played = _anchor;
        _n = 0;
        _beat = -1;
        onBeatDue();
    }

    // Start zsynchronizowany z wybijanym tempem: ostatnie stuknięcie = uderzenie nr tapIndex
    function startAligned(anchor, tapIndex) {
        _timer.stop();
        refresh();
        _running = true;
        _anchor = anchor;
        _played = anchor;
        _n = 0;
        _beat = tapIndex % _prefs.beats;
        _flash = false;
        scheduleNext();
    }

    function stop() {
        _timer.stop();
        _running = false;
        _flash = false;
        _beat = -1;
        WatchUi.requestUpdate();
    }

    // Zmiana tempa w trakcie grania: następne uderzenie = ostatnie + nowy interwał
    function setBpm(bpm) {
        _prefs.bpm = clampBpm(bpm);
        refresh();
        if (_running) {
            _anchor = _played;
            _n = 0;
            if (_phase == 0) {
                _timer.stop();
                scheduleNext();
            }
        }
        WatchUi.requestUpdate();
    }

    function onTimer() as Void {
        if (!_running) { return; }
        if (_phase == 1) {
            _flash = false;
            WatchUi.requestUpdate();
            scheduleNext();
        } else {
            // Pomiar spóźnienia timera i korekta na kolejne uderzenia (regulator całkujący)
            var late = (nowMs() - _pending).toNumber();
            if (late > -40 && late < 60) {
                _comp += late * 0.25;
                if (_comp < 0.0) { _comp = 0.0; }
                if (_comp > 30.0) { _comp = 30.0; }
            }
            onBeatDue();
        }
    }

    hidden function onBeatDue() {
        _beat = (_beat + 1) % _prefs.beats;
        var p = _prefs.pattern;
        var level = (_beat < p.size()) ? p[_beat] : LVL_NORMAL;
        var acc = (level == LVL_ACCENT);
        _played = _pending;

        // 1) sygnały fizyczne – natychmiast
        if (level != LVL_MUTE) {
            if ((_prefs.sound || (acc && _prefs.accSound)) && _toneN != null) {
                Attention.playTone(acc ? _toneA : _toneN);
            }
            if ((_prefs.vibe || (acc && _prefs.accVibe)) && _vibeN != null) {
                Attention.vibrate(acc ? _vibeA : _vibeN);
            }
        }

        // 2) obraz
        _flash = (level != LVL_MUTE) && (_prefs.visual || (acc && _prefs.accVisual));
        _flashLevel = level;
        WatchUi.requestUpdate();

        // 3) planowanie
        if (_flash) {
            _phase = 1;
            _timer.start(method(:onTimer), _flashMs, false);
        } else {
            scheduleNext();
        }
    }

    hidden function scheduleNext() {
        var now = nowMs();
        _n += 1;
        var target = targetFor(_n);
        var delay = (target - now).toNumber();

        // Zabezpieczenie (np. przepełnienie licznika systemowego): przekotwicz
        if (delay > _interval * 3 + 1000 || delay < -60000) {
            _anchor = now;
            _n = 1;
            target = targetFor(1);
            delay = (target - now).toNumber();
        }

        // Spóźnienie większe niż 1/4 uderzenia: pomiń zaległe uderzenia,
        // zamiast grać je seriami (zachowując pozycję w takcie)
        var lateLimit = -(_interval * 0.25);
        while (delay < lateLimit) {
            _beat = (_beat + 1) % _prefs.beats;
            _n += 1;
            target = targetFor(_n);
            delay = (target - now).toNumber();
        }

        _pending = target;
        _phase = 0;

        if (delay <= 15) {
            // Już czas (lub prawie) – graj od razu
            onBeatDue();
            return;
        }
        delay -= _comp.toNumber();
        if (delay < 50) { delay = 50; } // minimum timera Connect IQ
        _timer.start(method(:onTimer), delay, false);
    }

    hidden function targetFor(n) {
        return _anchor + (n * _interval + 0.5d).toLong();
    }
}

function nowMs() {
    return System.getTimer().toLong();
}
