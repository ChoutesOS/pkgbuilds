// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <PolkitQt1/Agent/Listener>
#include <PolkitQt1/Agent/Session>
#include <PolkitQt1/Identity>
#include <QObject>
#include <QPointer>

class QQmlApplicationEngine;

// One request of polkit at a time, shown in PasswordPrompt.qml. A wrong
// password asks again in the same window; Cancel ends the request.
class PromptAgent : public PolkitQt1::Agent::Listener
{
    Q_OBJECT
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QString user READ user NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)
    Q_PROPERTY(QString prompt READ prompt NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)

public:
    explicit PromptAgent(QObject *parent = nullptr);

    QString message() const { return m_message; }
    QString user() const { return m_user; }
    QString error() const { return m_error; }
    QString prompt() const { return m_prompt; }
    bool busy() const { return m_busy; }

    // --shot: the window as polkit would show it, for the test
    void preview(const QString &message, const QString &user);

    Q_INVOKABLE void submit(const QString &password);
    Q_INVOKABLE void cancel();

    // the user name to show and use: the person at the computer when polkit
    // accepts them, else the first administrator it offers
    static int pickIdentity(const QList<uint> &uids, uint self);

Q_SIGNALS:
    void changed();
    void closeRequested();

public Q_SLOTS:
    void initiateAuthentication(const QString &actionId, const QString &message, const QString &iconName,
                                const PolkitQt1::Details &details, const QString &cookie,
                                const PolkitQt1::Identity::List &identities,
                                PolkitQt1::Agent::AsyncResult *result) override;
    bool initiateAuthenticationFinish() override;
    void cancelAuthentication() override;

private:
    void startSession();
    void finish();

    QQmlApplicationEngine *m_engine = nullptr;
    QPointer<PolkitQt1::Agent::Session> m_session;
    PolkitQt1::Agent::AsyncResult *m_result = nullptr;
    PolkitQt1::Identity m_identity;
    QString m_cookie;
    QString m_message;
    QString m_user;
    QString m_error;
    QString m_prompt;
    bool m_busy = false;
    bool m_inProgress = false;
    bool m_cancelled = false;
    bool m_gained = false;
};
