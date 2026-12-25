// SPDX-License-Identifier: GPL-3.0-or-later
// Personalization > Weather: the place and unit of the weather on the
// sign-in and lock screens (/etc/choutes/weather.conf, with the password)
// and of every ChoutesOS weather widget on the desktop.
#pragma once

#include <QObject>
#include <QPointer>
#include <QVariantList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

class QProcess;

class WeatherSettings : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantMap weather READ weather NOTIFY changed)
    Q_PROPERTY(QVariantList places READ places NOTIFY placesChanged)
    // "", "searching", "none" (nothing found), "offline"
    Q_PROPERTY(QString searchState READ searchState NOTIFY placesChanged)
    Q_PROPERTY(bool saving READ saving NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)

public:
    explicit WeatherSettings(QObject *parent = nullptr);

    QVariantMap weather() const { return m_weather; }
    QVariantList places() const { return m_places; }
    QString searchState() const { return m_searchState; }
    bool saving() const { return m_saving; }
    QString error() const { return m_error; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void search(const QString &text);
    // latitude, longitude and name empty: the city of the time zone
    Q_INVOKABLE void save(bool on, const QString &unit, const QString &latitude, const QString &longitude, const QString &name);

Q_SIGNALS:
    void changed();
    void placesChanged();

private:
    QVariantMap m_weather;
    QVariantList m_places;
    QString m_searchState;
    bool m_saving = false;
    QString m_error;
    QPointer<QProcess> m_search;
};

// System > Power > Battery care: stop at 100% on the charger and charge
// again at a level, off unless turned on (battery-care, every minute).
class BatteryCare : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    // "force-discharge", "inhibit-charge", "threshold" or "" (not supported here)
    Q_PROPERTY(QString mode READ mode NOTIFY changed)
    Q_PROPERTY(bool on READ on NOTIFY changed)
    Q_PROPERTY(int level READ level NOTIFY changed)
    Q_PROPERTY(bool loaded READ loaded NOTIFY changed)
    Q_PROPERTY(bool saving READ saving NOTIFY changed)
    Q_PROPERTY(bool failed READ failed NOTIFY changed)

public:
    explicit BatteryCare(QObject *parent = nullptr);

    QString mode() const { return m_mode; }
    bool on() const { return m_on; }
    int level() const { return m_level; }
    bool loaded() const { return m_loaded; }
    bool saving() const { return m_saving; }
    bool failed() const { return m_failed; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void set(bool on, int level);

Q_SIGNALS:
    void changed();

private:
    QString m_mode;
    bool m_on = false;
    int m_level = 20;
    bool m_loaded = false;
    bool m_saving = false;
    bool m_failed = false;
};
