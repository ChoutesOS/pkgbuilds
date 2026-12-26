// SPDX-License-Identifier: GPL-3.0-or-later
// Personalization > Taskbar style: the ChoutesOS taskbar styles of
// choutes-plasma-theme (/usr/lib/choutes/taskbar-style). Each style sets the
// taskbar, the window decoration and the accent colour together. The style in
// use is choutesrc [Taskbar] Style (islands when none was chosen).
#pragma once

#include <KConfigWatcher>
#include <KSharedConfig>
#include <QObject>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

class ShellLook : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString look READ look WRITE setLook NOTIFY changed)
    // [{ value, text, description }], in the order the styles tool lists them
    Q_PROPERTY(QVariantList styles READ styles CONSTANT)
    // the taskbar is being changed (Plasma restarts its taskbar for it)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    // kept for the pages drawn flat in the earlier layout: always false now
    Q_PROPERTY(bool windows10 READ windows10 CONSTANT)

public:
    explicit ShellLook(QObject *parent = nullptr);

    QString look() const;
    // a style the tool does not list is ignored
    void setLook(const QString &look);
    QVariantList styles() const { return m_styles; }
    bool busy() const { return m_busy; }
    bool windows10() const { return false; }

    // the lines of "taskbar-style --list" (id TAB name TAB description)
    static QVariantList parseList(const QString &output);
    static bool isWindows10(const KSharedConfigPtr &) { return false; }

Q_SIGNALS:
    void changed();
    void busyChanged();

private:
    KSharedConfigPtr m_config;
    KConfigWatcher::Ptr m_watcher;
    QVariantList m_styles;
    bool m_busy = false;
};
