// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.19.6. Every desktop gets the clock and weather widget, and the
// ChoutesOS taskbar gets the search bar with the apps in the middle (both above). The other
// widgets stay as they are.

var all = desktops();
for (var d = 0; d < all.length; d++)
    choutesWeather(all[d]);

var bars = panels();
for (var p = 0; p < bars.length; p++)
    choutesTaskbar(bars[p]);
