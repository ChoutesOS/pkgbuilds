// SPDX-License-Identifier: GPL-3.0-or-later
#include "windowssupport.h"

#include <QDesktopServices>
#include <QDir>
#include <QFileInfo>
#include <QJsonDocument>
#include <QProcess>
#include <QStandardPaths>
#include <QUrl>

namespace {
const QString windowsApps = QStringLiteral("/usr/lib/choutes/windows-apps");

QString winePrefix()
{
    const QString env = qEnvironmentVariable("WINEPREFIX");
    return env.isEmpty() ? QDir::homePath() + QStringLiteral("/.wine") : env;
}
} // namespace

WindowsSupport::WindowsSupport(QObject *parent)
    : QObject(parent)
{
    refresh();
}

QString WindowsSupport::helper()
{
    return QStringLiteral(CHOUTES_LIBEXECDIR "/windows");
}

void WindowsSupport::refresh()
{
    if (m_lister)
        return;
    auto *process = new QProcess(this);
    m_lister = process;
    connect(process, &QProcess::finished, this, [this, process] {
        process->deleteLater();
        m_info = QJsonDocument::fromJson(process->readAllStandardOutput()).toVariant().toMap();
        m_loaded = true;
        Q_EMIT changed();
    });
    process->start(helper(), {QStringLiteral("info")});
}

void WindowsSupport::start(const QString &task, const QStringList &arguments)
{
    if (!m_busy.isEmpty())
        return;
    m_busy = task;
    m_result.clear();
    Q_EMIT changed();
    auto *process = new QProcess(this);
    connect(process, &QProcess::finished, this, [this, process, task](int code, QProcess::ExitStatus status) {
        process->deleteLater();
        m_busy.clear();
        m_result = (status == QProcess::NormalExit && code == 0 ? QStringLiteral("done:") : QStringLiteral("failed:")) + task;
        Q_EMIT changed();
        refresh();
    });
    process->start(helper(), arguments);
}

void WindowsSupport::chooseFile(bool game)
{
    auto *dialog = new QProcess(this);
    connect(dialog, &QProcess::finished, this, [dialog, game](int code) {
        dialog->deleteLater();
        const QString path = QString::fromUtf8(dialog->readAllStandardOutput()).trimmed();
        if (code != 0 || !QFileInfo(path).isFile())
            return;
        QProcess::startDetached(windowsApps, game ? QStringList{QStringLiteral("--game"), path} : QStringList{path});
    });
    QString start = QDir::homePath() + QStringLiteral("/Downloads");
    if (!QFileInfo(start).isDir())
        start = QDir::homePath();
    dialog->start(QStringLiteral("kdialog"),
                  {QStringLiteral("--title"), game ? tr("Choose a Windows game") : tr("Choose a Windows program"),
                   QStringLiteral("--getopenfilename"), start,
                   QStringLiteral("*.exe *.EXE *.msi *.MSI *.bat *.BAT *.lnk|Windows programs (*.exe, *.msi, *.bat, *.lnk)\n*|All files")});
}

void WindowsSupport::openProgram(const QString &desktopFile)
{
    // only the menu entries Wine made
    const QString menu = QDir::homePath() + QStringLiteral("/.local/share/applications/wine/");
    const QString path = QFileInfo(desktopFile).canonicalFilePath();
    if (path.startsWith(menu) && path.endsWith(QLatin1String(".desktop")))
        QProcess::startDetached(QStringLiteral("gio"), {QStringLiteral("launch"), path});
}

void WindowsSupport::openDrive()
{
    const QString drive = winePrefix() + QStringLiteral("/drive_c");
    if (QFileInfo(drive).isDir())
        QDesktopServices::openUrl(QUrl::fromLocalFile(drive));
}

void WindowsSupport::openLog()
{
    const QString log = QStandardPaths::writableLocation(QStandardPaths::GenericStateLocation) + QStringLiteral("/choutes/windows-apps.log");
    if (QFileInfo::exists(log))
        QDesktopServices::openUrl(QUrl::fromLocalFile(log));
}

void WindowsSupport::wineSettings()
{
    // Choutes Wine's own settings when it is installed, the same Wine that runs the programs
    const QString choutes = QStringLiteral("/opt/choutes-wine/bin/winecfg");
    QProcess::startDetached(QFileInfo(choutes).isExecutable() ? choutes : QStringLiteral("winecfg"), {});
}
