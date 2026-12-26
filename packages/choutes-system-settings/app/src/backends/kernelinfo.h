// SPDX-License-Identifier: GPL-3.0-or-later
// System > Kernel: the Choutes Kernel (linux-choutes), the one kernel of
// ChoutesOS. It is installed and kept up to date by system updates
// (/usr/lib/choutes/kernel, at the restart), so the page only says which
// kernel runs, which is installed, and whether an update has a newer one.
#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

class KernelInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    // uname -r
    Q_PROPERTY(QString running READ running CONSTANT)
    // the installed linux-choutes version, "" when it isn't installed
    Q_PROPERTY(QString installed READ installed NOTIFY changed)
    // the version in the package database, "" when unknown
    Q_PROPERTY(QString available READ available NOTIFY changed)
    // the running kernel is the Choutes Kernel
    Q_PROPERTY(bool choutes READ choutes CONSTANT)
    Q_PROPERTY(bool loaded READ loaded NOTIFY changed)

public:
    explicit KernelInfo(QObject *parent = nullptr);

    QString running() const;
    QString installed() const { return m_installed; }
    QString available() const { return m_available; }
    bool choutes() const;
    bool loaded() const { return m_loaded; }

    Q_INVOKABLE void refresh();

    // the version in `pacman -Q`/`pacman -Si` output (for the tests)
    static QString versionIn(const QString &output);

Q_SIGNALS:
    void changed();

private:
    QString m_installed;
    QString m_available;
    bool m_loaded = false;
};
