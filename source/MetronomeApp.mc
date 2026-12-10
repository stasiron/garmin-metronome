import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

var gPrefs = null;
var gEngine = null;

class MetronomeApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state) {
        gPrefs = new Prefs();
        gPrefs.load();
        gEngine = new Engine(gPrefs);
    }

    function onStop(state) {
        if (gEngine != null) { gEngine.stop(); }
        if (gPrefs != null) { gPrefs.save(); }
    }

    function getInitialView() {
        return [new MainView(), new MainDelegate()];
    }
}
