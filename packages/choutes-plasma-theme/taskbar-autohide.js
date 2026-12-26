
// ChoutesOS: the taskbar hides or stays (choutesHiding) and is glass or solid (choutesOpacity), as
// Settings set them, on every bar now.
var choutesAutoBars = panels();
for (var a = 0; a < choutesAutoBars.length; a++) {
    choutesAutoBars[a].hiding = choutesHiding();
    choutesAutoBars[a].opacity = choutesOpacity();
}
print("ChoutesOS: auto-hide " + choutesHiding() + ", glass " + choutesOpacity());
