// SPDX-License-Identifier: GPL-3.0-or-later
// The firewall switch of Device security. ChoutesOS's firewall is ufw: on, it
// blocks the connections other computers start to this PC and lets every
// one this PC starts go out. The state is read from ufw's own settings
// file (readable by anyone); turning it on or off asks for an
// administrator's password and runs Settings' firewall helper.
#pragma once

#include <QObject>
#include <QStringList>
#include <QVariantList>

#include <functional>
#include <QtQml/qqmlregistration.h>

class Firewall : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool installed READ installed NOTIFY changed)
    Q_PROPERTY(bool enabled READ enabled NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    // the last change did not go through (not the password prompt closed)
    Q_PROPERTY(bool failed READ failed NOTIFY changed)
    // [{ number, to, action, from }] from "ufw status numbered", after loadRules()
    Q_PROPERTY(QVariantList rules READ rules NOTIFY changed)
    Q_PROPERTY(bool rulesLoaded READ rulesLoaded NOTIFY changed)

public:
    explicit Firewall(QObject *parent = nullptr);

    bool installed() const { return m_installed; }
    bool enabled() const { return m_enabled; }
    bool busy() const { return m_busy; }
    bool failed() const { return m_failed; }

    Q_INVOKABLE void refresh();
    // false when a change is already running
    Q_INVOKABLE bool setEnabled(bool on);
    QVariantList rules() const { return m_rules; }
    bool rulesLoaded() const { return m_rulesLoaded; }

    // The rules, read and changed in Settings (each asks for the
    // password, kept for a few minutes). false when a change is running.
    Q_INVOKABLE bool loadRules();
    // port "22" or a range "1714:1764", protocol "tcp", "udp" or "both"
    Q_INVOKABLE bool allowPort(const QString &port, const QString &protocol);
    Q_INVOKABLE bool removeRule(int number);

    // ufw.conf: 1 for ENABLED=yes, 0 otherwise
    static int parseConf(const QString &text);
    // "[ 2] 22/tcp   ALLOW IN   Anywhere" lines to rules
    static QVariantList parseStatus(const QString &text);

    // For the tests.
    void setConfPath(const QString &path) { m_confPath = path; }
    void setHelperCommand(const QStringList &command) { m_helper = command; }

Q_SIGNALS:
    void changed();
    void finished(bool ok);

private:
    // runs the helper with these arguments; done gets ok, dismissed, output
    bool run(const QStringList &args, std::function<void(bool, bool, const QString &)> done);

    QString m_confPath;
    QStringList m_helper;
    bool m_installed = false;
    bool m_enabled = false;
    bool m_busy = false;
    bool m_failed = false;
    QVariantList m_rules;
    bool m_rulesLoaded = false;
};
