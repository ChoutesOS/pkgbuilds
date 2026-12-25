// A small stand-in for the notification server of the desktop (org.freedesktop.Notifications),
// so notifications are handled as they are in a running session.
#include <QCoreApplication>
#include <QDBusAbstractAdaptor>
#include <QDBusConnection>
#include <QVariantMap>
class Server : public QDBusAbstractAdaptor
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.Notifications")
public:
    explicit Server(QObject *parent) : QDBusAbstractAdaptor(parent) {}
public Q_SLOTS:
    QStringList GetCapabilities() { return {QStringLiteral("body"), QStringLiteral("actions")}; }
    uint Notify(const QString &, uint, const QString &, const QString &, const QString &,
                const QStringList &, const QVariantMap &, int) { return ++m_id; }
    void CloseNotification(uint) {}
    QString GetServerInformation(QString &vendor, QString &version, QString &spec)
    {
        vendor = QStringLiteral("test"); version = QStringLiteral("1"); spec = QStringLiteral("1.2");
        return QStringLiteral("test");
    }
private:
    uint m_id = 0;
};
int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QObject root;
    new Server(&root);
    auto bus = QDBusConnection::sessionBus();
    if (!bus.registerObject(QStringLiteral("/org/freedesktop/Notifications"), &root)
        || !bus.registerService(QStringLiteral("org.freedesktop.Notifications")))
        return 1;
    return app.exec();
}
#include "notifyd.moc"
