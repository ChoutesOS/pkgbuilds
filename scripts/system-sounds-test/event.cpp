// Sends one notification event of a component (as Plasma does for sign out, restart and
// warnings) and waits until its sound has had time to play.
#include <KNotification>
#include <QGuiApplication>
#include <QTimer>
int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    const QString component = QString::fromUtf8(argv[1]);
    const QString event = QString::fromUtf8(argv[2]);
    KNotification::event(event, QStringLiteral("Test"), QStringLiteral("Test"), QString(),
                         KNotification::DefaultEvent, component);
    QTimer::singleShot(4000, &app, &QCoreApplication::quit);
    return app.exec();
}
