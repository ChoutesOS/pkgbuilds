// Copies one URL to a folder the way Dolphin does: a KIO copy job with the default UI delegate,
// reported to Plasma under Dolphin's desktop name, so the transfer window shows it.
#include <QApplication>
#include <QUrl>
#include <KIO/CopyJob>
#include <KIO/JobUiDelegateFactory>
#include <KIO/JobTracker>
#include <KJobTrackerInterface>

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QApplication::setDesktopFileName(QStringLiteral("org.kde.dolphin"));
    if (argc != 3)
        return 2;
    auto *job = KIO::copy(QUrl(QString::fromLocal8Bit(argv[1])), QUrl::fromLocalFile(QString::fromLocal8Bit(argv[2])));
    job->setUiDelegate(KIO::createDefaultJobUiDelegate());
    KIO::getJobTracker()->registerJob(job);
    int code = 1;
    QObject::connect(job, &KJob::result, &app, [&](KJob *j) {
        code = j->error();
        if (code)
            qWarning("copy failed: %s", qPrintable(j->errorString()));
        app.quit();
    });
    app.exec();
    return code;
}
