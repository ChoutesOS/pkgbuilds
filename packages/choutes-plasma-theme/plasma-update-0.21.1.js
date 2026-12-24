// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.21.1. The left bar of the taskbar is made again (the menu and the search
// bar did not show on some screen sizes), and the menu becomes the ChoutesOS menu, without a
// search field of its own: the search is the search bar next to it. Favourites, their order,
// the menu button and its shortcut stay. The right bar gets the power button at its end.

var bars = panels();
for (var p = 0; p < bars.length; p++) {
    if (!choutesLeftBar(bars[p]))
        choutesMenu(bars[p]);
    choutesPowerButton(bars[p]);
}
