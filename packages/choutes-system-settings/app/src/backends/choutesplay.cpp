// SPDX-License-Identifier: GPL-3.0-or-later
#include "choutesplay.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QProcess>
#include <QStandardPaths>

namespace {
QString program()
{
    return QStandardPaths::findExecutable(QStringLiteral("choutes-play"));
}
} // namespace

ChoutesPlaySettings::ChoutesPlaySettings(QObject *parent)
    : QObject(parent)
{
    refresh();
}

bool ChoutesPlaySettings::installed() const
{
    return !program().isEmpty();
}

QString ChoutesPlaySettings::argument(const QString &key, const QVariant &value)
{
    QString text;
    if (value.typeId() == QMetaType::Bool)
        text = value.toBool() ? QStringLiteral("true") : QStringLiteral("false");
    else if (value.canConvert<QVariantList>() && value.typeId() != QMetaType::QString)
        text = QString::fromUtf8(QJsonDocument(QJsonArray::fromVariantList(value.toList())).toJson(QJsonDocument::Compact));
    else
        text = value.toString();
    return key + QLatin1Char('=') + text;
}

void ChoutesPlaySettings::run(const QStringList &args)
{
    const QString exe = program();
    if (exe.isEmpty())
        return;
    auto *p = new QProcess(this);
    m_busy = true;
    Q_EMIT busyChanged();
    connect(p, &QProcess::finished, this, [this, p](int code, QProcess::ExitStatus status) {
        p->deleteLater();
        m_busy = false;
        const QVariantMap map = QJsonDocument::fromJson(p->readAllStandardOutput()).toVariant().toMap();
        if (status == QProcess::NormalExit && code == 0 && !map.isEmpty()) {
            m_state = map;
            m_error.clear();
        } else {
            m_error = QString::fromUtf8(p->readAllStandardError()).trimmed().section(QLatin1Char('\n'), 0, 0);
            if (m_error.isEmpty())
                m_error = QStringLiteral("failed");
        }
        Q_EMIT busyChanged();
        Q_EMIT changed();
    });
    p->start(exe, args);
}

void ChoutesPlaySettings::refresh()
{
    run({QStringLiteral("--settings-get")});
}

void ChoutesPlaySettings::set(const QString &key, const QVariant &value)
{
    if (key.isEmpty() || key.contains(QLatin1Char('=')))
        return;
    run({QStringLiteral("--settings-set"), argument(key, value)});
}

void ChoutesPlaySettings::clearLogs()
{
    run({QStringLiteral("--clear-logs")});
}

void ChoutesPlaySettings::open(const QString &name)
{
    static const QStringList pages{QStringLiteral("proton-manager"), QStringLiteral("winetricks"), QStringLiteral("winecfg"),
                                   QStringLiteral("backup"), QStringLiteral("restore")};
    const QString exe = program();
    if (!exe.isEmpty() && pages.contains(name))
        QProcess::startDetached(exe, {QStringLiteral("--open"), name});
}
