// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.21.1. The menu of the taskbar becomes the ChoutesOS menu, without a
// search field of its own: the search is the search bar next to it. Favourites, their order,
// the menu button and its shortcut stay.

var bars = panels();
for (var p = 0; p < bars.length; p++)
    choutesMenu(bars[p]);
