// The weather widget is set in Settings, not on the widget (kdeglobals [ChoutesOS]: WeatherWidget
// on or off, on when not set; WeatherCity, WeatherLatitude, WeatherLongitude and WeatherUnit, the
// place and the unit; /usr/lib/choutes/weather-settings).
function choutesWeatherConfig() {
    try {
        return ConfigFile("kdeglobals", "ChoutesOS");
    } catch (error) {
        print("ChoutesOS: " + error);
        return null;
    }
}

function choutesWeatherOn() {
    var settings = choutesWeatherConfig();
    return !settings || String(settings.readEntry("WeatherWidget", "true")).toLowerCase() !== "false";
}

// The place and the unit of Settings on a weather widget; nothing changes where Settings has none.
function choutesWeatherSettings(applet) {
    var settings = choutesWeatherConfig();
    if (!settings)
        return;
    var keys = { city: "WeatherCity", latitude: "WeatherLatitude", longitude: "WeatherLongitude", unit: "WeatherUnit" };
    applet.currentConfigGroup = ["General"];
    var changed = false;
    for (var key in keys) {
        var value = settings.readEntry(keys[key], "\u0001");
        if (value === undefined || value === null || String(value) === "\u0001")
            continue;   // not set in Settings
        value = String(value);
        applet.writeConfig(key, key === "unit" ? (value === "c" ? 1 : value === "f" ? 2 : 0) : value);
        changed = true;
    }
    if (changed)
        applet.reloadConfig();
}

// The weather widget at the top right of a desktop, unless it is there already or Settings has it off.
function choutesWeather(desktop) {
    if (!choutesWeatherOn())
        return;
    var widgets = desktop.widgets();
    for (var w = 0; w < widgets.length; w++) {
        if (widgets[w].type === "org.choutes.weather")
            return;
    }
    var width = 340, height = 190, x = 1920 - width - 40;
    try {
        x = screenGeometry(desktop.screen).width - width - 40;
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    var applet = desktop.addWidget("org.choutes.weather", Math.max(40, x), 40, width, height);
    if (applet && typeof applet.id === "number")
        choutesWeatherSettings(applet);
}
