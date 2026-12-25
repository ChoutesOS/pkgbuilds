// SPDX-License-Identifier: GPL-3.0-or-later
// ChoutesOS Update > Optional updates: the drivers that ChoutesOS's Drivers
// finds for the devices of this PC (the helper drivers, which reads them
// from choutes-apps), with the one it recommends and the one in use.
// Installing or removing one is prepared now and done at the next restart,
// on the boot screen, as every system change of ChoutesOS is.
#pragma once

#include <QAbstractListModel>
#include <QJsonArray>
#include <QPointer>
#include <QtQml/qqmlregistration.h>

class QProcess;

class DriverUpdates : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)
    Q_PROPERTY(bool checking READ checking NOTIFY checkingChanged)
    Q_PROPERTY(bool supported READ supported CONSTANT)
    // the driver being prepared, "" when none
    Q_PROPERTY(QString busyPackage READ busyPackage NOTIFY busyChanged)
    Q_PROPERTY(bool busyRemoving READ busyRemoving NOTIFY busyChanged)
    Q_PROPERTY(int busyPercent READ busyPercent NOTIFY busyChanged)

public:
    enum Roles {
        DeviceRole = Qt::UserRole + 1,
        PackageRole,        // the choice's id, "device:option"
        LabelRole,          // what the page shows for it
        RecommendedRole,
        InstalledRole,
        BuiltinRole,
        StateRole,          // "installable", "installed", "builtin"
    };
    Q_ENUM(Roles)

    explicit DriverUpdates(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    bool checking() const { return m_checking; }
    bool supported() const;
    QString busyPackage() const { return m_busyPackage; }
    bool busyRemoving() const { return m_busyRemoving; }
    int busyPercent() const { return 0; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE bool install(const QString &id);
    Q_INVOKABLE bool remove(const QString &id);

Q_SIGNALS:
    void countChanged();
    void checkingChanged();
    void busyChanged();
    // package is the label of the choice
    void finished(const QString &package, bool removed, bool ok, const QString &message);

private:
    bool run(const QString &id, bool removing);
    QString labelOf(const QString &id) const;

    QJsonArray m_rows;
    bool m_checking = false;
    QString m_busyPackage;
    bool m_busyRemoving = false;
    QPointer<QProcess> m_process;
};
