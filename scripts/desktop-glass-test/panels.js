var bars = panels();
for (var p = 0; p < bars.length; p++) {
    var ws = bars[p].widgets(), names = [];
    for (var w = 0; w < ws.length; w++) names.push(ws[w].type);
    print("panel " + p + ": " + bars[p].location + " " + bars[p].alignment + " " + bars[p].lengthMode
          + " height " + bars[p].height + " floating " + bars[p].floating + " : " + names.join(", "));
}
var ds = desktops();
for (var d = 0; d < ds.length; d++) {
    var ws2 = ds[d].widgets(), names2 = [];
    for (var w2 = 0; w2 < ws2.length; w2++) names2.push(ws2[w2].type + " " + JSON.stringify(ws2[w2].geometry));
    print("desktop " + d + ": " + names2.join(", "));
}
