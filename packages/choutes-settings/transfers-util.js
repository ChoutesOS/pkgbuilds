.pragma library

// Sizes the way Windows shows them: 1 KB = 1024 bytes, one decimal from MB up.
function bytes(n) {
    n = Number(n) || 0
    const units = ["bytes", "KB", "MB", "GB", "TB"]
    let i = 0
    while (n >= 1024 && i < units.length - 1) {
        n /= 1024
        ++i
    }
    if (i === 0)
        return Math.round(n) + " " + units[0]
    return (n >= 100 || i === 1 ? Math.round(n) : n.toFixed(1)) + " " + units[i]
}

function speed(n) {
    return bytes(n) + "/s"
}

// "About 2 minutes", "About 40 seconds", "A few seconds", "" when unknown.
function remaining(seconds) {
    if (!isFinite(seconds) || seconds <= 0)
        return ""
    if (seconds < 10)
        return qsTr("A few seconds")
    if (seconds < 60)
        return qsTr("About %1 seconds").arg(Math.ceil(seconds / 5) * 5)
    const minutes = Math.round(seconds / 60)
    if (minutes < 60)
        return minutes === 1 ? qsTr("About 1 minute") : qsTr("About %1 minutes").arg(minutes)
    const hours = Math.floor(minutes / 60)
    const rest = minutes % 60
    const h = hours === 1 ? qsTr("1 hour") : qsTr("%1 hours").arg(hours)
    return rest === 0 ? qsTr("About %1").arg(h) : qsTr("About %1 %2 minutes").arg(h).arg(rest)
}

// The last part of a path or URL, readable: "file:///run/media/me/USB%20Drive/" gives "USB Drive".
function lastPart(s) {
    s = String(s || "")
    if (s.length === 0)
        return ""
    s = s.replace(/[?#].*$/, "").replace(/\/+$/, "")
    try {
        s = decodeURIComponent(s)
    } catch (e) {
    }
    const parts = s.split("/")
    const last = parts[parts.length - 1]
    if (last.length === 0 || /^[a-z]+:$/.test(last))
        return s.length > 0 ? s : "/"
    return last
}

// The folder that holds a path or URL: its last part once the file name is taken off.
function parentPart(s) {
    s = String(s || "").replace(/[?#].*$/, "").replace(/\/+$/, "")
    const cut = s.lastIndexOf("/")
    if (cut <= 0)
        return ""
    const parent = s.substring(0, cut)
    if (/^[a-z]+:\/?$/.test(parent))
        return ""
    return lastPart(parent.length > 0 ? parent : "/")
}
