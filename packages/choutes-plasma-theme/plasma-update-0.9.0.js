// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.9.0.
// The bottom panel of ChoutesOS follows the size of the screen: panels that still have the
// height of the earlier ChoutesOS layout (46) get 40 up to 800 pixels of screen height, 42 up
// to 1080, 44 up to 1440, and 48 above. Panels with another height (set by the user) are not
// changed.

var bars = panels();
for (var p = 0; p < bars.length; p++) {
    var bar = bars[p];
    if (bar.location !== "bottom" || bar.height !== 46)
        continue;
    var screenHeight = 1080;
    try {
        screenHeight = screenGeometry(bar.screen).height;
    } catch (error) {
        print("ChoutesOS: " + error);
    }
    bar.height = screenHeight <= 800 ? 40 : screenHeight <= 1080 ? 42 : screenHeight <= 1440 ? 44 : 48;
}
