// SPDX-License-Identifier: GPL-3.0-or-later
#include "firewall.h"

#include <QFile>
#include <QTimer>
#include <QProcess>
#include <QRegularExpression>

namespace {
// pkexec: the password prompt was closed
constexpr int pkexecDismissed = 126;
} // namespace

Firewall::Firewall(QObject *parent)
    : QObject(parent)
    , m_confPath(QStringLiteral("/etc/ufw/ufw.conf"))
    , m_helper{QStringLiteral("pkexec"), QStringLiteral(CHOUTES_LIBEXECDIR "/firewall")}
{
    refresh();
}

int Firewall::parseConf(const QString &text)
{
    int enabled = 0;
    for (const QString &raw : text.split(QLatin1Char('\n'))) {
        const QString line = raw.trimmed();
        if (line.startsWith(QLatin1Char('#')) || !line.startsWith(QLatin1String("ENABLED")))
            continue;
        const QString key = line.section(QLatin1Char('='), 0, 0).trimmed();
        if (key != QLatin1String("ENABLED"))
            continue;
        QString value = line.section(QLatin1Char('='), 1).trimmed();
        if (value.size() >= 2 && (value.startsWith(QLatin1Char('"')) || value.startsWith(QLatin1Char('\'')))
            && value.endsWith(value.at(0)))
            value = value.mid(1, value.size() - 2);
        // the last one wins, the way the shell reads the file
        enabled = value.compare(QLatin1String("yes"), Qt::CaseInsensitive) == 0 ? 1 : 0;
    }
    return enabled;
}

void Firewall::refresh()
{
    QFile conf(m_confPath);
    m_installed = conf.exists();
    m_enabled = conf.open(QIODevice::ReadOnly) && parseConf(QString::fromUtf8(conf.readAll())) == 1;
    Q_EMIT changed();
}

bool Firewall::run(const QStringList &args, std::function<void(bool, bool, const QString &)> done)
{
    if (m_busy || !m_installed || m_helper.isEmpty())
        return false;
    m_busy = true;
    m_failed = false;
    Q_EMIT changed();
    auto *process = new QProcess(this);
    process->setStandardInputFile(QProcess::nullDevice());
    process->setStandardErrorFile(QProcess::nullDevice());
    auto finish = [this, process, done](bool ok, bool dismissed) {
        const QString output = QString::fromUtf8(process->readAllStandardOutput());
        process->deleteLater();
        m_busy = false;
        m_failed = !ok && !dismissed;
        done(ok, dismissed, output);
        refresh();
        Q_EMIT finished(ok);
    };
    connect(process, &QProcess::finished, this, [finish](int code, QProcess::ExitStatus status) {
        const bool normal = status == QProcess::NormalExit;
        finish(normal && code == 0, normal && code == pkexecDismissed);
    });
    connect(process, &QProcess::errorOccurred, this, [finish](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            finish(false, false);
    });
    process->start(m_helper.first(), m_helper.mid(1) + args);
    return true;
}

bool Firewall::setEnabled(bool on)
{
    return run({on ? QStringLiteral("on") : QStringLiteral("off")}, [](bool, bool, const QString &) {});
}

QVariantList Firewall::parseStatus(const QString &text)
{
    QVariantList rules;
    // "[ 1] 22/tcp                     ALLOW IN    Anywhere"
    static const QRegularExpression line(QStringLiteral("^\\[\\s*(\\d+)\\]\\s+(.+?)\\s{2,}(ALLOW|DENY|REJECT|LIMIT)(?:\\s+(IN|OUT|FWD))?\\s+(.+?)\\s*$"));
    for (const QString &raw : text.split(QLatin1Char('\n'))) {
        const auto m = line.match(raw.trimmed());
        if (!m.hasMatch())
            continue;
        rules << QVariantMap{{QStringLiteral("number"), m.captured(1).toInt()},
                             {QStringLiteral("to"), m.captured(2).trimmed()},
                             {QStringLiteral("action"), m.captured(3)},
                             {QStringLiteral("direction"), m.captured(4)},
                             {QStringLiteral("from"), m.captured(5).trimmed()}};
    }
    return rules;
}

bool Firewall::loadRules()
{
    return run({QStringLiteral("list")}, [this](bool ok, bool, const QString &output) {
        if (!ok)
            return;
        m_rules = parseStatus(output);
        m_rulesLoaded = true;
    });
}

bool Firewall::allowPort(const QString &port, const QString &protocol)
{
    static const QRegularExpression valid(QStringLiteral("^\\d{1,5}(:\\d{1,5})?$"));
    if (!valid.match(port).hasMatch()
        || !QStringList{QStringLiteral("tcp"), QStringLiteral("udp"), QStringLiteral("both")}.contains(protocol))
        return false;
    return run({QStringLiteral("allow"), port, protocol}, [this](bool ok, bool, const QString &) {
        if (ok)
            QTimer::singleShot(0, this, [this]() { loadRules(); });
    });
}

bool Firewall::removeRule(int number)
{
    if (number < 1)
        return false;
    return run({QStringLiteral("delete"), QString::number(number)}, [this](bool ok, bool, const QString &) {
        if (ok)
            QTimer::singleShot(0, this, [this]() { loadRules(); });
    });
}
