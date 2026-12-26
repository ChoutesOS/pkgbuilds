
// ChoutesOS: the taskbar hides or stays, as Settings set it (choutesHiding), on every bar now.
var choutesAutoBars = panels();
for (var a = 0; a < choutesAutoBars.length; a++)
    choutesAutoBars[a].hiding = choutesHiding();
print("ChoutesOS: auto-hide " + choutesHiding());
