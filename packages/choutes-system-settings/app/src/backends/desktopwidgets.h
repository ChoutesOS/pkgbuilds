// SPDX-License-Identifier: GPL-3.0-or-later
// The ChoutesOS desktop widgets that can be turned off: the weather and the
// music widgets (visualizer, lyrics, music card). Each has its own helper,
// which writes kdeglobals [ChoutesOS] and applies it at once:
//   /usr/lib/choutes/weather-settings on|off   (WeatherWidget)
//   /usr/lib/choutes/music-widgets on|off      (MusicWidgets)
// Without the helper the switch is shown off and disabled.
#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

class DesktopWidgets : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool weatherAvailable READ weatherAvailable CONSTANT)
    Q_PROPERTY(bool weather READ weather WRITE setWeather NOTIFY changed)
    Q_PROPERTY(bool musicAvailable READ musicAvailable CONSTANT)
    Q_PROPERTY(bool music READ music WRITE setMusic NOTIFY changed)

public:
    explicit DesktopWidgets(QObject *parent = nullptr);

    bool weatherAvailable() const;
    bool weather() const;
    void setWeather(bool on);
    bool musicAvailable() const;
    bool music() const;
    void setMusic(bool on);

Q_SIGNALS:
    void changed();

private:
    void run(const QString &helper, bool on);
};
