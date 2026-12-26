
// ChoutesOS: the weather widget as Settings set it, now: on the desktop of the main screen with
// the place and unit of Settings, or taken off every desktop.
choutesUnlock();
var choutesWeatherDesktops = desktops();
for (var wd = 0; wd < choutesWeatherDesktops.length; wd++) {
    var choutesWeatherFound = choutesWeatherDesktops[wd].widgets("org.choutes.weather");
    for (var wf = 0; wf < choutesWeatherFound.length; wf++) {
        if (choutesWeatherOn())
            choutesWeatherSettings(choutesWeatherFound[wf]);
        else
            choutesWeatherFound[wf].remove();
    }
    if (choutesWeatherOn() && choutesWeatherDesktops[wd].screen === 0)
        choutesWeather(choutesWeatherDesktops[wd]);
}
choutesLock();
