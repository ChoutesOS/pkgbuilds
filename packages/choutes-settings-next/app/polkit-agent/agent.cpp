// SPDX-License-Identifier: GPL-3.0-or-later
#include "agent.h"

#include <QQmlApplicationEngine>
#include <QQmlContext>

#include <pwd.h>
#include <unistd.h>


PromptAgent::PromptAgent(QObject *parent)
    : PolkitQt1::Agent::Listener(parent)
{
}

int PromptAgent::pickIdentity(const QList<uint> &uids, uint self)
{
    const int mine = uids.indexOf(self);
    return mine >= 0 ? mine : (uids.isEmpty() ? -1 : 0);
}

void PromptAgent::initiateAuthentication(const QString &, const QString &message, const QString &, const PolkitQt1::Details &,
                                   const QString &cookie, const PolkitQt1::Identity::List &identities,
                                   PolkitQt1::Agent::AsyncResult *result)
{
    if (m_inProgress) {
        // polkit sends one request at a time; a second one is refused, not lost
        result->setError(QStringLiteral("Another password prompt is open"));
        result->setCompleted();
        return;
    }
    QList<uint> uids;
    QList<PolkitQt1::Identity> users;
    for (PolkitQt1::Identity id : identities) {
        if (!id.toString().startsWith(QLatin1String("unix-user:")))
            continue;       // a group: polkit also lists each of its people
        uids << id.toUnixUserIdentity().uid();
        users << id;
    }
    const int pick = pickIdentity(uids, getuid());
    if (pick < 0) {
        result->setError(QStringLiteral("No user can give the password"));
        result->setCompleted();
        return;
    }
    m_inProgress = true;
    m_cancelled = false;
    m_gained = false;
    m_result = result;
    m_cookie = cookie;
    m_identity = users.at(pick);
    const passwd *pw = getpwuid(uids.at(pick));
    m_user = pw ? QString::fromLocal8Bit(pw->pw_gecos).section(QLatin1Char(','), 0, 0) : QString();
    if (m_user.isEmpty())
        m_user = pw ? QString::fromLocal8Bit(pw->pw_name) : m_identity.toString();
    m_message = message;
    m_error.clear();
    m_prompt.clear();
    m_busy = false;
    Q_EMIT changed();

    m_engine = new QQmlApplicationEngine(this);
    m_engine->rootContext()->setContextProperty(QStringLiteral("agent"), this);
    m_engine->loadFromModule("org.choutes.polkitagent", "PasswordPrompt");
    startSession();
}

void PromptAgent::preview(const QString &message, const QString &user)
{
    m_message = message;
    m_user = user;
    m_engine = new QQmlApplicationEngine(this);
    m_engine->rootContext()->setContextProperty(QStringLiteral("agent"), this);
    m_engine->loadFromModule("org.choutes.polkitagent", "PasswordPrompt");
}

void PromptAgent::startSession()
{
    if (m_session)
        m_session->deleteLater();
    m_session = new PolkitQt1::Agent::Session(m_identity, m_cookie, m_result, this);
    connect(m_session, &PolkitQt1::Agent::Session::request, this, [this](const QString &request, bool) {
        m_prompt = request;
        m_busy = false;
        Q_EMIT changed();
    });
    connect(m_session, &PolkitQt1::Agent::Session::showError, this, [this](const QString &text) {
        m_error = text;
        Q_EMIT changed();
    });
    connect(m_session, &PolkitQt1::Agent::Session::completed, this, [this](bool gained) {
        m_gained = gained;
        if (!gained && !m_cancelled) {
            // a wrong password: ask again in the same window
            m_error = QStringLiteral("That password is not right. Try again.");
            m_busy = false;
            Q_EMIT changed();
            startSession();
            return;
        }
        finish();
    });
    m_session->initiate();
}

void PromptAgent::submit(const QString &password)
{
    if (!m_session || m_busy)
        return;
    m_busy = true;
    m_error.clear();
    Q_EMIT changed();
    m_session->setResponse(password);
}

void PromptAgent::cancel()
{
    if (!m_inProgress)
        return;
    m_cancelled = true;
    if (m_session)
        m_session->cancel();
    finish();
}

bool PromptAgent::initiateAuthenticationFinish()
{
    return true;
}

void PromptAgent::cancelAuthentication()
{
    cancel();
}

void PromptAgent::finish()
{
    if (!m_inProgress)
        return;
    m_inProgress = false;
    if (m_session) {
        m_session->result()->setCompleted();
        m_session->deleteLater();
    } else if (m_result) {
        m_result->setCompleted();
    }
    m_result = nullptr;
    Q_EMIT closeRequested();
    if (m_engine) {
        m_engine->deleteLater();
        m_engine = nullptr;
    }
}
