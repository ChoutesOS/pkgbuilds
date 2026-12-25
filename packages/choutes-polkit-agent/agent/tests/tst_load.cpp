// SPDX-License-Identifier: GPL-3.0-or-later
// Every QML file of the prompt compiles, with every type it uses (a missing type only shows when
// the prompt opens, so it is checked here, at build time).
#include <QDirIterator>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QtTest>

class TestLoad : public QObject
{
    Q_OBJECT
private Q_SLOTS:
    void everyFileCompiles()
    {
        QQmlEngine engine;
        int files = 0;
        QDirIterator it(QStringLiteral(":/qt/qml/org/choutes/polkitagent"), {QStringLiteral("*.qml")});
        while (it.hasNext()) {
            const QString path = it.next();
            QQmlComponent component(&engine, QUrl(QStringLiteral("qrc") + path));
            QVERIFY2(!component.isError(), qPrintable(path + QLatin1Char(' ') + component.errorString()));
            ++files;
        }
        QVERIFY(files >= 10);
    }
};

QTEST_MAIN(TestLoad)
#include "tst_load.moc"
