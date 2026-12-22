// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.19.6. Every desktop gets the clock and weather widget (above); the
// taskbar and the other widgets stay as they are.

var all = desktops();
for (var d = 0; d < all.length; d++)
    choutesWeather(all[d]);
