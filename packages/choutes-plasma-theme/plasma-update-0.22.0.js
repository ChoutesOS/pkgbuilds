// ChoutesOS: runs once for every user, when Plasma starts after the update to
// choutes-plasma-theme 0.22.0. The desktop and the taskbar have no Edit Mode: panels and widgets
// are locked and the right-click menus lose their Edit Mode, widget and panel entries
// (choutesLock in choutes-taskbar.js). Customising stays in ChoutesOS Settings. The three islands
// of the taskbar take the new heights (choutesBarHeight), which go with their pill-shaped ends.

choutesShell();
var choutesOldHeights = [40, 42, 44, 48];
var choutesBars = panels();
for (var b = 0; b < choutesBars.length; b++) {
    var choutesIsland = choutesBars[b];
    // Only the round floating islands at their old heights; any other bar stays as it is.
    if (choutesIsland.lengthMode === "fit" && choutesIsland.floating
            && choutesOldHeights.indexOf(choutesIsland.height) >= 0)
        choutesIsland.height = choutesBarHeight(choutesIsland);
}
choutesLock();
