// SPDX-License-Identifier: GPL-3.0-or-later
#include "desktopwidgets.h"

#include <KConfigGroup>
#include <KSharedConfig>
#include <QFileInfo>
#include <QProcess>

namespace {
const QString weatherHelper = QStringLiteral("/usr/lib/choutes/weather-settings");
const QString musicHelper = QStringLiteral("/usr/lib/choutes/music-widgets");

bool flag(const char *key)
{
    KSharedConfig::Ptr globals = KSharedConfig::openConfig(QStringLiteral("kdeglobals"));
    globals->reparseConfiguration();
    return globals->group(QStringLiteral("ChoutesOS")).readEntry(key, true);
}
} // namespace

DesktopWidgets::DesktopWidgets(QObject *parent)
    : QObject(parent)
{
}

bool DesktopWidgets::weatherAvailable() const
{
    return QFileInfo(weatherHelper).isExecutable();
}

bool DesktopWidgets::weather() const
{
    return weatherAvailable() && flag("WeatherWidget");
}

void DesktopWidgets::setWeather(bool on)
{
    if (weatherAvailable() && on != weather())
        run(weatherHelper, on);
}

bool DesktopWidgets::musicAvailable() const
{
    return QFileInfo(musicHelper).isExecutable();
}

bool DesktopWidgets::music() const
{
    return musicAvailable() && flag("MusicWidgets");
}

void DesktopWidgets::setMusic(bool on)
{
    if (musicAvailable() && on != music())
        run(musicHelper, on);
}

void DesktopWidgets::run(const QString &helper, bool on)
{
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p] {
        p->deleteLater();
        Q_EMIT changed();
    });
    p->start(helper, {on ? QStringLiteral("on") : QStringLiteral("off")});
}
