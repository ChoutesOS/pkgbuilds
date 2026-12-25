// SPDX-License-Identifier: GPL-3.0-or-later
#include "weathersettings.h"

#include <QJsonDocument>
#include <QProcess>

namespace {
const QString extras = QStringLiteral(CHOUTES_LIBEXECDIR "/extras");
const QString rootHelper = QStringLiteral(CHOUTES_LIBEXECDIR "/settings-helper");

// runs PROGRAM ARGS and gives its exit code and output to DONE
template<typename Done>
QProcess *runAsync(QObject *owner, const QString &program, const QStringList &args, Done done)
{
    auto *p = new QProcess(owner);
    QObject::connect(p, &QProcess::finished, owner, [p, done](int code, QProcess::ExitStatus status) {
        p->deleteLater();
        done(status == QProcess::NormalExit ? code : -1, p->readAllStandardOutput());
    });
    p->start(program, args);
    return p;
}
} // namespace

WeatherSettings::WeatherSettings(QObject *parent)
    : QObject(parent)
{
    refresh();
}

void WeatherSettings::refresh()
{
    runAsync(this, extras, {QStringLiteral("weather")}, [this](int, const QByteArray &out) {
        m_weather = QJsonDocument::fromJson(out).toVariant().toMap();
        Q_EMIT changed();
    });
}

void WeatherSettings::search(const QString &text)
{
    const QString name = text.trimmed();
    if (name.size() < 2) {
        m_places.clear();
        m_searchState.clear();
        Q_EMIT placesChanged();
        return;
    }
    if (m_search)
        m_search->kill();
    m_searchState = QStringLiteral("searching");
    Q_EMIT placesChanged();
    m_search = runAsync(this, extras, {QStringLiteral("places"), name}, [this](int code, const QByteArray &out) {
        m_places = code == 0 ? QJsonDocument::fromJson(out).toVariant().toList() : QVariantList();
        m_searchState = code != 0 ? QStringLiteral("offline") : m_places.isEmpty() ? QStringLiteral("none") : QString();
        Q_EMIT placesChanged();
    });
}

void WeatherSettings::save(bool on, const QString &unit, const QString &latitude, const QString &longitude, const QString &name)
{
    static const QStringList units{QStringLiteral("auto"), QStringLiteral("celsius"), QStringLiteral("fahrenheit")};
    if (m_saving || !units.contains(unit))
        return;
    const QStringList place = latitude.isEmpty() || longitude.isEmpty() ? QStringList() : QStringList{latitude, longitude, name};
    // the widgets need no password
    QProcess::startDetached(extras, QStringList{QStringLiteral("widgets"), unit} + place);
    m_saving = true;
    m_error.clear();
    Q_EMIT changed();
    runAsync(this, QStringLiteral("pkexec"),
             QStringList{rootHelper, QStringLiteral("weather"), on ? QStringLiteral("yes") : QStringLiteral("no"), unit} + place,
             [this](int code, const QByteArray &) {
                 m_saving = false;
                 m_error = code == 0 ? QString() : code == 126 || code == 127 ? QStringLiteral("cancelled") : QStringLiteral("failed");
                 Q_EMIT changed();
                 refresh();
             });
}

BatteryCare::BatteryCare(QObject *parent)
    : QObject(parent)
{
    refresh();
}

void BatteryCare::refresh()
{
    runAsync(this, extras, {QStringLiteral("battery")}, [this](int, const QByteArray &out) {
        const QVariantMap map = QJsonDocument::fromJson(out).toVariant().toMap();
        m_mode = map.value(QStringLiteral("mode")).toString();
        m_on = map.value(QStringLiteral("on")).toBool();
        m_level = map.value(QStringLiteral("level"), 20).toInt();
        m_loaded = true;
        Q_EMIT changed();
    });
}

void BatteryCare::set(bool on, int level)
{
    if (m_saving || level < 5 || level > 95)
        return;
    m_saving = true;
    m_failed = false;
    Q_EMIT changed();
    const QStringList args = on ? QStringList{rootHelper, QStringLiteral("battery"), QStringLiteral("on"), QString::number(level)}
                                : QStringList{rootHelper, QStringLiteral("battery"), QStringLiteral("off")};
    runAsync(this, QStringLiteral("pkexec"), args, [this](int code, const QByteArray &) {
        m_saving = false;
        m_failed = code != 0;
        Q_EMIT changed();
        refresh();
    });
}
