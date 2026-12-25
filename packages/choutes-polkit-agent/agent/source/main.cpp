// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted for ChoutesOS from the administrator prompt by techoraye.
// choutes-polkit-agent: answers polkit for the signed-in session with the
// ChoutesOS administrator prompt. Started by choutes-polkit-agent.service.
#include "listener.h"

#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QGuiApplication>

#include <cstdio>

int main(int argc, char **argv)
{
    QGuiApplication::setDesktopSettingsAware(true);
    QGuiApplication app(argc, argv);
    app.setApplicationName(QStringLiteral("choutes-polkit-agent"));
    app.setQuitOnLastWindowClosed(false);

    // polkit takes one agent per session; the bus name keeps a second copy
    // of this one from even trying
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.registerService(QStringLiteral("org.choutes.PolkitAgent"))) {
        std::fprintf(stderr, "choutes-polkit-agent: already running\n");
        return 0;
    }

    Listener listener;
    QString error;
    if (!listener.registerAgent(&error)) {
        std::fprintf(stderr, "choutes-polkit-agent: polkit refused the agent: %s\n", qPrintable(error));
        return 1;
    }
    return app.exec();
}
