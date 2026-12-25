// SPDX-License-Identifier: GPL-3.0-or-later
#include "drivers.h"

#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>

namespace
{
QString helper()
{
    return QStringLiteral(CHOUTES_LIBEXECDIR "/drivers");
}
}

DriverUpdates::DriverUpdates(QObject *parent)
    : QAbstractListModel(parent)
{
    refresh();
}

bool DriverUpdates::supported() const
{
    return QFileInfo(QStringLiteral("/usr/lib/choutes/driver-install")).isExecutable();
}

int DriverUpdates::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_rows.size();
}

QVariant DriverUpdates::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_rows.size())
        return {};
    const QJsonObject row = m_rows.at(index.row()).toObject();
    const bool builtin = row.value(QLatin1String("installed")).toBool() && !row.value(QLatin1String("removable")).toBool();
    switch (role) {
    case DeviceRole:
        return row.value(QLatin1String("device")).toString();
    case PackageRole:
        return row.value(QLatin1String("id")).toString();
    case LabelRole:
        return row.value(QLatin1String("label")).toString();
    case RecommendedRole:
        return row.value(QLatin1String("recommended")).toBool();
    case InstalledRole:
        return row.value(QLatin1String("installed")).toBool();
    case BuiltinRole:
        return builtin;
    case StateRole:
        return builtin ? QStringLiteral("builtin")
             : row.value(QLatin1String("installed")).toBool() ? QStringLiteral("installed")
                                                               : QStringLiteral("installable");
    }
    return {};
}

QHash<int, QByteArray> DriverUpdates::roleNames() const
{
    return {{DeviceRole, "device"}, {PackageRole, "package"}, {LabelRole, "label"}, {RecommendedRole, "recommended"},
            {InstalledRole, "installed"}, {BuiltinRole, "builtin"}, {StateRole, "state"}};
}

void DriverUpdates::refresh()
{
    if (m_checking || !supported())
        return;
    m_checking = true;
    Q_EMIT checkingChanged();
    // the helper reads the PCI devices and the package database: a few seconds
    auto *list = new QProcess(this);
    connect(list, &QProcess::finished, this, [this, list](int code) {
        list->deleteLater();
        const QJsonArray rows = QJsonDocument::fromJson(list->readAllStandardOutput()).array();
        if (code == 0) {
            beginResetModel();
            m_rows = rows;
            endResetModel();
            Q_EMIT countChanged();
        }
        m_checking = false;
        Q_EMIT checkingChanged();
    });
    list->start(helper(), {QStringLiteral("list")});
}

QString DriverUpdates::labelOf(const QString &id) const
{
    for (const QJsonValue &v : m_rows)
        if (v.toObject().value(QLatin1String("id")).toString() == id)
            return v.toObject().value(QLatin1String("label")).toString();
    return id;
}

bool DriverUpdates::install(const QString &id)
{
    return run(id, false);
}

bool DriverUpdates::remove(const QString &id)
{
    return run(id, true);
}

bool DriverUpdates::run(const QString &id, bool removing)
{
    if (m_process || m_checking)
        return false;
    m_busyPackage = id;
    m_busyRemoving = removing;
    Q_EMIT busyChanged();
    m_process = new QProcess(this);
    connect(m_process, &QProcess::finished, this, [this, removing](int code) {
        const QString label = labelOf(m_busyPackage);
        const QString message = QString::fromLocal8Bit(m_process->readAllStandardError()).trimmed();
        m_process->deleteLater();
        m_busyPackage.clear();
        Q_EMIT busyChanged();
        Q_EMIT finished(label, removing, code == 0, message);
    });
    m_process->start(helper(), {removing ? QStringLiteral("remove") : QStringLiteral("install"), id});
    return true;
}
