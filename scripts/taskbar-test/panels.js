var b = panels();
for (var p = 0; p < b.length; p++) {
  var w = b[p].widgets();
  var t = [];
  for (var i = 0; i < w.length; i++) {
    t.push(w[i].type + "#" + w[i].id + (w[i].globalShortcut ? "(" + w[i].globalShortcut + ")" : ""));
  }
  print(b[p].location + " " + b[p].alignment + " " + b[p].lengthMode + " " + b[p].hiding + " " +
        b[p].height + " floating=" + b[p].floating + ": " + t.join(", ") + "\n");
}
