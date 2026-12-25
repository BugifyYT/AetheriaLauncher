// SPDX-License-Identifier: GPL-3.0-only
#include <QCryptographicHash>
#include <QFileInfo>
#include <QTemporaryDir>
#include <QTest>

#include "aetheria/AetheriaModpackTask.h"
#include "aetheria/Updater.h"

namespace {
/// Single quotes keep the samples readable, and moc cannot parse raw strings with links in them.
QByteArray json(QByteArray text)
{
    return text.replace('\'', '"');
}
const QByteArray kRelease = json("{'tag_name':'v1.2.0','body':' Faster \\n','html_url':'https://github.com/x/y/releases/tag/v1.2.0','assets':[{'name':'source.zip','size':1,'browser_download_url':'https://github.com/x/y/source.zip'},{'name':'AetheriaLauncher-x86_64.AppImage','size':43,'digest':'sha256:0a0b','browser_download_url':'https://github.com/x/y/A.AppImage'},{'name':'AetheriaLauncher-Setup.exe','size':42,'digest':'sha256:00ff','browser_download_url':'https://github.com/x/y/Setup.exe'}]}");
const QByteArray kReleaseElsewhere = json("{'tag_name':'v1.2.0','assets':[{'name':'Setup.exe','browser_download_url':'https://example.com/Setup.exe'},{'name':'Setup.exe','browser_download_url':'http://github.com/Setup.exe'}]}");
const QByteArray kManifest = json("{'version':'1.0.4','mcVersion':'1.21.11','fabricVersion':'0.20.1','files':[{'path':'mods/a b.jar','sha256':'00ff','size':3},{'nopath':1}]}");
const QByteArray kIncomplete = json("{'version':'1'}");
}  // namespace

/// The two update systems: the launcher's own releases, and the modpack manifest.
class AetheriaUpdateTest : public QObject {
    Q_OBJECT

   private slots:
    void launcherVersions_data()
    {
        QTest::addColumn<QString>("candidate");
        QTest::addColumn<QString>("current");
        QTest::addColumn<bool>("newer");
        QTest::newRow("patch") << "v1.1.1" << "1.1.0" << true;
        QTest::newRow("same") << "v1.1.0" << "1.1.0" << false;
        QTest::newRow("shorter is the same") << "v1.1" << "1.1.0" << false;
        QTest::newRow("older") << "v1.0.4" << "1.1.0" << false;
        QTest::newRow("numbers, not text") << "v1.10.0" << "1.9.0" << true;
        QTest::newRow("major beats minor") << "v2.0.0" << "1.9.9" << true;
        QTest::newRow("not a version") << "nightly" << "1.1.0" << false;
        QTest::newRow("empty") << "" << "1.1.0" << false;
    }
    void launcherVersions()
    {
        QFETCH(QString, candidate);
        QFETCH(QString, current);
        QFETCH(bool, newer);
        QCOMPARE(Updater::isNewer(candidate, current), newer);
    }

    void launcherRelease()
    {
        const auto release = Updater::parseRelease(kRelease, "setup.exe");
        QCOMPARE(release.version, "1.2.0");
        QCOMPARE(release.notes, "Faster");
        QCOMPARE(release.setup, QUrl("https://github.com/x/y/Setup.exe"));
        QCOMPARE(release.size, 42);
        QCOMPARE(release.sha256, QByteArray::fromHex("00ff"));

        const auto appImage = Updater::parseRelease(kRelease, ".AppImage");
        QCOMPARE(appImage.setup, QUrl("https://github.com/x/y/A.AppImage"));
        QCOMPARE(appImage.sha256, QByteArray::fromHex("0a0b"));

        // Installed by other means: the version is known, but there is nothing to swap.
        const auto packaged = Updater::parseRelease(kRelease, {});
        QCOMPARE(packaged.version, "1.2.0");
        QVERIFY(!packaged.setup.isValid());
    }

    void launcherReleaseFromElsewhereIsIgnored()
    {
        const auto release = Updater::parseRelease(kReleaseElsewhere, "setup.exe");
        QVERIFY(!release.setup.isValid());
        QVERIFY(Updater::parseRelease("<html>", "setup.exe").version.isEmpty());
    }

    void modpackManifest()
    {
        const auto manifest = AetheriaModpackTask::parseManifest(kManifest);
        QVERIFY(manifest);
        QCOMPARE(manifest->version, "1.0.4");
        QCOMPARE(manifest->files.size(), 1);
        QVERIFY(manifest->files[0].url.toEncoded().endsWith("/mods/a%20b.jar"));
        QVERIFY(!AetheriaModpackTask::parseManifest(kIncomplete));
        QVERIFY(!AetheriaModpackTask::parseManifest("nonsense"));
    }

    void modpackPaths()
    {
        QCOMPARE(AetheriaModpackTask::validateFilePath("mods\\a.jar").value(), "mods/a.jar");
        for (const char* bad : { "", "/etc/passwd", "../a.jar", "mods/../../a.jar", "C:/a.jar", "mods/a.exe", "run.BAT" }) {
            if (QString(bad) == "C:/a.jar" && !QFileInfo(bad).isAbsolute()) {
                continue;  // only absolute on Windows
            }
            QVERIFY2(!AetheriaModpackTask::validateFilePath(bad), bad);
        }
    }

    void modpackFileOnDisk()
    {
        QTemporaryDir dir;
        const QString path = dir.filePath("a.jar");
        QFile out(path);
        QVERIFY(out.open(QIODevice::WriteOnly));
        out.write("abc");
        out.close();
        AetheriaFile file;
        file.size = 3;
        file.hash = QCryptographicHash::hash("abc", QCryptographicHash::Sha256);
        QVERIFY(AetheriaModpackTask::isExistingFileValid(file, path));
        file.hash = QCryptographicHash::hash("abd", QCryptographicHash::Sha256);
        QVERIFY(!AetheriaModpackTask::isExistingFileValid(file, path));
        QVERIFY(!AetheriaModpackTask::isExistingFileValid(file, dir.filePath("missing.jar")));
    }
};

QTEST_GUILESS_MAIN(AetheriaUpdateTest)

#include "AetheriaUpdate_test.moc"
