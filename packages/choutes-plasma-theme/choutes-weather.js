// The clock and weather widget at the top right of a desktop, unless it is there already.
function choutesWeather(desktop) {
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
    desktop.addWidget("org.choutes.weather", Math.max(40, x), 40, width, height);
}
