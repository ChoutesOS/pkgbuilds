// SPDX-License-Identifier: GPL-3.0-or-later
// Adapted for ChoutesOS from the administrator prompt by techoraye.
#include "appinfo.h"

#include <QTest>

using namespace AppInfo;

class TestAppInfo : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void desktopIdFromCgroup_data()
    {
        QTest::addColumn<QString>("cgroup");
        QTest::addColumn<QString>("id");

        QTest::newRow("scope") << "0::/user.slice/user-1000.slice/user@1000.service/app.slice/app-org.kde.konsole-12345.scope"
                               << "org.kde.konsole";
        QTest::newRow("escaped dash") << "0::/user.slice/user@1000.service/app.slice/app-choutes\\x2dsettings-4021.scope\n"
                                      << "choutes-settings";
        QTest::newRow("transient service") << "0::/user.slice/user@1000.service/app.slice/app-org.choutes.Store@0f3a2b.service"
                                           << "org.choutes.Store";
        QTest::newRow("launcher prefix") << "0::/user.slice/user@1000.service/app.slice/app-flatpak-org.mozilla.firefox-5521.scope"
                                         << "org.mozilla.firefox";
        QTest::newRow("random suffix") << "0::/user.slice/user@1000.service/app.slice/app-org.kde.dolphin-a1b2c3d4e5f6.scope"
                                       << "org.kde.dolphin";
        QTest::newRow("plasma service") << "0::/user.slice/user@1000.service/session.slice/plasma-plasmashell.service"
                                        << "";
        QTest::newRow("system") << "0::/system.slice/packagekit.service" << "";
        QTest::newRow("empty") << "" << "";
    }

    void desktopIdFromCgroup()
    {
        QFETCH(QString, cgroup);
        QFETCH(QString, id);
        QCOMPARE(AppInfo::desktopIdFromCgroup(cgroup), id);
    }

    void parseDesktopEntry()
    {
        const QString text = QStringLiteral(
            "# comment\n"
            "[Desktop Entry]\n"
            "Type=Application\n"
            "Name=Settings\n"
            "Name[fr]=Paramètres\n"
            "Name[fr_CA]=Réglages\n"
            "Icon=choutes-settings\n"
            "Exec=env QT_X=1 /usr/bin/choutes-settings %u\n"
            "\n"
            "[Desktop Action New]\n"
            "Name=Something else\n"
            "Exec=other\n");

        DesktopEntry e = AppInfo::parseDesktopEntry(text, QStringLiteral("en_US"));
        QCOMPARE(e.name, QStringLiteral("Settings"));
        QCOMPARE(e.icon, QStringLiteral("choutes-settings"));
        QCOMPARE(e.program, QStringLiteral("choutes-settings"));
        QVERIFY(!e.hidden);

        QCOMPARE(AppInfo::parseDesktopEntry(text, QStringLiteral("fr_FR")).name, QStringLiteral("Paramètres"));
        QCOMPARE(AppInfo::parseDesktopEntry(text, QStringLiteral("fr_CA")).name, QStringLiteral("Réglages"));
        QCOMPARE(AppInfo::parseDesktopEntry(text, QStringLiteral("fr_CA.UTF-8")).name, QStringLiteral("Réglages"));

        e = AppInfo::parseDesktopEntry(QStringLiteral("[Desktop Entry]\nName=X\nNoDisplay=true\nExec=x\n"), QString());
        QVERIFY(e.hidden);
    }

    void execProgram_data()
    {
        QTest::addColumn<QString>("exec");
        QTest::addColumn<QString>("program");

        QTest::newRow("plain") << "konsole" << "konsole";
        QTest::newRow("path and codes") << "/usr/bin/choutes-store %U" << "choutes-store";
        QTest::newRow("env") << "env LANG=C FOO=bar /opt/app/bin/app --x" << "app";
        QTest::newRow("quoted") << "\"/opt/My App/app\" %f" << "app";
        QTest::newRow("flatpak") << "/usr/bin/flatpak run --branch=stable --arch=x86_64 --command=firefox org.mozilla.firefox @@u %u @@"
                                 << "org.mozilla.firefox";
        QTest::newRow("empty") << "" << "";
    }

    void execProgram()
    {
        QFETCH(QString, exec);
        QFETCH(QString, program);
        QCOMPARE(AppInfo::execProgram(exec), program);
    }

    void packageFromOwner()
    {
        QCOMPARE(AppInfo::packageFromOwner(QStringLiteral("coreutils\n")), QStringLiteral("coreutils"));
        QCOMPARE(AppInfo::packageFromOwner(QStringLiteral("lib32-gcc-libs\n")), QStringLiteral("lib32-gcc-libs"));
        QCOMPARE(AppInfo::packageFromOwner(QStringLiteral("error: No package owns /no/such/file\n")), QString());
        QCOMPARE(AppInfo::packageFromOwner(QString()), QString());
    }

    void infoField()
    {
        const QString si = QStringLiteral("Repository      : extra\nName            : konsole\nPackager        : Someone <a@b.c>\n");
        QCOMPARE(AppInfo::infoField(si, QStringLiteral("Repository")), QStringLiteral("extra"));
        QCOMPARE(AppInfo::infoField(si, QStringLiteral("Packager")), QStringLiteral("Someone <a@b.c>"));
        QCOMPARE(AppInfo::infoField(QStringLiteral("Packager        : None\n"), QStringLiteral("Packager")), QString());
        QCOMPARE(AppInfo::infoField(QString(), QStringLiteral("Repository")), QString());
    }

    void publisherFor_data()
    {
        QTest::addColumn<QString>("package");
        QTest::addColumn<QString>("repository");
        QTest::addColumn<QString>("packager");
        QTest::addColumn<QString>("publisher");
        QTest::newRow("core") << "coreutils" << "core" << "x" << "ChoutesOS";
        QTest::newRow("extra") << "konsole" << "extra" << "x" << "ChoutesOS";
        QTest::newRow("multilib") << "steam" << "multilib" << "x" << "ChoutesOS";
        QTest::newRow("choutes repository") << "choutes-settings" << "choutes" << "" << "ChoutesOS";
        QTest::newRow("other repository") << "foo" << "chaotic-aur" << "" << "Chaotic-aur";
        QTest::newRow("built by ChoutesOS") << "choutes-files" << "" << "ChoutesOS <admin@choutes.com>" << "ChoutesOS";
        QTest::newRow("AUR") << "paru-bin" << "" << "Unknown Packager" << "";
        QTest::newRow("no package") << "" << "extra" << "" << "";
    }

    void publisherFor()
    {
        QFETCH(QString, package);
        QFETCH(QString, repository);
        QFETCH(QString, packager);
        QFETCH(QString, publisher);
        QCOMPARE(AppInfo::publisherFor(package, repository, packager), publisher);
    }

    void pkexecCommand()
    {
        QCOMPARE(AppInfo::pkexecCommand({"pkexec", "true"}), QStringList{"true"});
        QCOMPARE(AppInfo::pkexecCommand({"/usr/bin/pkexec", "--disable-internal-agent", "/usr/lib/choutes/secure-boot", "enable"}),
                 (QStringList{"/usr/lib/choutes/secure-boot", "enable"}));
        QCOMPARE(AppInfo::pkexecCommand({"pkexec", "--user", "root", "--keep-cwd", "apt", "install", "x"}),
                 (QStringList{"apt", "install", "x"}));
        QCOMPARE(AppInfo::pkexecCommand({"pkexec", "-u", "root", "id"}), QStringList{"id"});
        QVERIFY(AppInfo::pkexecCommand({"bash", "-c", "x"}).isEmpty());
        QVERIFY(AppInfo::pkexecCommand({}).isEmpty());
    }

    void isInterpreter()
    {
        QVERIFY(AppInfo::isInterpreter(QStringLiteral("python3")));
        QVERIFY(AppInfo::isInterpreter(QStringLiteral("python3.14")));
        QVERIFY(AppInfo::isInterpreter(QStringLiteral("bash")));
        QVERIFY(AppInfo::isInterpreter(QStringLiteral("perl")));
        QVERIFY(!AppInfo::isInterpreter(QStringLiteral("choutes-store")));
        QVERIFY(!AppInfo::isInterpreter(QStringLiteral("pythonista")));
    }

    void resolveSelf()
    {
        // the test itself: no desktop file, but a program and a name
        const Caller c = AppInfo::resolve(QCoreApplication::applicationPid(), QString(), QString());
        QVERIFY(!c.name.isEmpty());
        QVERIFY(c.program.endsWith(QLatin1String("tst_appinfo")));
        QVERIFY(c.publisher.isEmpty());
    }

    void resolvePkexecProgram()
    {
        const Caller c = AppInfo::resolve(0, QStringLiteral("/no/such/program"), QStringLiteral("/no/such/program --flag"));
        QCOMPARE(c.program, QStringLiteral("/no/such/program"));
        QCOMPARE(c.command, QStringLiteral("/no/such/program --flag"));
        QCOMPARE(c.name, QStringLiteral("program"));
        QVERIFY(c.publisher.isEmpty());
    }
};

QTEST_GUILESS_MAIN(TestAppInfo)
#include "tst_appinfo.moc"
