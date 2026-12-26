// SPDX-License-Identifier: GPL-3.0-or-later
#include "kernelinfo.h"

#include <QFile>
#include <QProcess>
#include <QRegularExpression>
#include <QSysInfo>

namespace {
const QString package = QStringLiteral("linux-choutes");
}

KernelInfo::KernelInfo(QObject *parent)
    : QObject(parent)
{
    refresh();
}

QString KernelInfo::running() const
{
    return QSysInfo::kernelVersion();
}

bool KernelInfo::choutes() const
{
    // every kernel package names itself in its module folder
    QFile base(QStringLiteral("/usr/lib/modules/") + running() + QStringLiteral("/pkgbase"));
    return base.open(QIODevice::ReadOnly) && QString::fromUtf8(base.readAll()).trimmed() == package;
}

QString KernelInfo::versionIn(const QString &output)
{
    // "linux-choutes 6.18.2-1" (pacman -Q) or "Version         : 6.18.2-1" (pacman -Si)
    static const QRegularExpression version(QStringLiteral("^(?:Version\\s*:\\s*|\\S+\\s+)(\\S+)\\s*$"),
                                            QRegularExpression::MultilineOption);
    const QRegularExpressionMatch m = version.match(output);
    return m.hasMatch() ? m.captured(1) : QString();
}

void KernelInfo::refresh()
{
    auto *q = new QProcess(this);
    connect(q, &QProcess::finished, this, [this, q](int code) {
        q->deleteLater();
        m_installed = code == 0 ? versionIn(QString::fromUtf8(q->readAllStandardOutput()).section(QLatin1Char('\n'), 0, 0)) : QString();
        auto *si = new QProcess(this);
        connect(si, &QProcess::finished, this, [this, si](int code) {
            si->deleteLater();
            const QString out = QString::fromUtf8(si->readAllStandardOutput());
            QString v;
            for (const QString &line : out.split(QLatin1Char('\n'))) {
                if (line.startsWith(QLatin1String("Version"))) {
                    v = versionIn(line);
                    break;
                }
            }
            m_available = code == 0 ? v : QString();
            m_loaded = true;
            Q_EMIT changed();
        });
        si->start(QStringLiteral("pacman"), {QStringLiteral("-Si"), package});
    });
    q->start(QStringLiteral("pacman"), {QStringLiteral("-Q"), package});
}
