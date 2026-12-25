// SPDX-License-Identifier: GPL-3.0-or-later
// Gaming > Windows App Support: the Wine environment of ChoutesOS, through
// the helper windows (which reads it with choutes-apps). Opening a .exe or
// .msi goes to /usr/lib/choutes/windows-apps, as a double-click does.
#pragma once

#include <QObject>
#include <QPointer>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

class QProcess;

class WindowsSupport : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QVariantMap info READ info NOTIFY changed)
    Q_PROPERTY(bool loaded READ loaded NOTIFY changed)
    // "prepare", "vcrun", "fonts", "dotnet", "reset" or "" when nothing runs
    Q_PROPERTY(QString busy READ busy NOTIFY changed)
    Q_PROPERTY(QString result READ result NOTIFY changed)

public:
    explicit WindowsSupport(QObject *parent = nullptr);

    QVariantMap info() const { return m_info; }
    bool loaded() const { return m_loaded; }
    QString busy() const { return m_busy; }
    QString result() const { return m_result; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void prepare() { start(QStringLiteral("prepare"), {QStringLiteral("prepare")}); }
    Q_INVOKABLE void installParts(const QString &which) { start(which, {QStringLiteral("parts"), which}); }
    Q_INVOKABLE void reset() { start(QStringLiteral("reset"), {QStringLiteral("reset")}); }
    // the file dialog of KDE, then the file opens as a program (Wine) or a game (Proton)
    Q_INVOKABLE void chooseFile(bool game);
    Q_INVOKABLE void openProgram(const QString &desktopFile);
    Q_INVOKABLE void openDrive();
    Q_INVOKABLE void openLog();
    Q_INVOKABLE void wineSettings();

    static QString helper();

Q_SIGNALS:
    void changed();

private:
    void start(const QString &task, const QStringList &arguments);

    QVariantMap m_info;
    bool m_loaded = false;
    QString m_busy;
    QString m_result;
    QPointer<QProcess> m_lister;
};
