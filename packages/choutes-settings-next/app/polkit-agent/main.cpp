// SPDX-License-Identifier: GPL-3.0-or-later
// choutes-polkit-agent: asks for the password when an app needs the rights
// of an administrator, in a ChoutesOS window. One per session.
#include "agent.h"

#include <PolkitQt1/Subject>
#include <QGuiApplication>
#include <QQuickWindow>
#include <QTimer>

#include <cstdio>
#include <cstring>
#include <unistd.h>

int main(int argc, char **argv)
{
    // --self-test: the choice of the user to ask, without a session
    if (argc == 2 && std::strcmp(argv[1], "--self-test") == 0) {
        const bool ok = PromptAgent::pickIdentity({0, 1000}, 1000) == 1 && PromptAgent::pickIdentity({1001}, 1000) == 0
            && PromptAgent::pickIdentity({}, 1000) == -1;
        std::puts(ok ? "choutes-polkit-agent: ok" : "choutes-polkit-agent: FAIL");
        return ok ? 0 : 1;
    }
    QGuiApplication app(argc, argv);
    app.setQuitOnLastWindowClosed(false);
    app.setDesktopFileName(QStringLiteral("org.choutes.settings"));
    PromptAgent agent;
    if (argc == 3 && std::strcmp(argv[1], "--shot") == 0) {
        const QString file = QString::fromLocal8Bit(argv[2]);
        agent.preview(QStringLiteral("Authentication is needed to install software from outside ChoutesOS."),
                      QStringLiteral("Wafiq"));
        QTimer::singleShot(2000, &app, [&] {
            const auto windows = app.topLevelWindows();
            auto *win = windows.isEmpty() ? nullptr : qobject_cast<QQuickWindow *>(windows.first());
            app.exit(win && win->grabWindow().save(file) ? 0 : 1);
        });
        return app.exec();
    }
    PolkitQt1::UnixSessionSubject session(getpid());
    if (!agent.registerListener(session, QStringLiteral("/org/choutes/PolicyKit1/AuthenticationAgent"))) {
        std::fputs("choutes-polkit-agent: another agent already runs in this session\n", stderr);
        return 1;
    }
    return app.exec();
}
