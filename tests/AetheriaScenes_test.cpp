// SPDX-License-Identifier: GPL-3.0-only
#include <QDir>
#include <QFile>
#include <QTemporaryDir>
#include <QTest>

#include "aetheria/Scenes.h"

/// Reading the scenes people make in Blender and drop into a folder.
class AetheriaScenesTest : public QObject {
    Q_OBJECT

    /// Single quotes keep the samples readable.
    static void put(const QString& path, QByteArray text)
    {
        QDir().mkpath(QFileInfo(path).path());
        QFile file(path);
        QVERIFY(file.open(QIODevice::WriteOnly));
        file.write(text.replace('\'', '"'));
    }

   private slots:
    void complete()
    {
        QTemporaryDir dir;
        put(dir.filePath("castle/castle.glb"), "x");
        put(dir.filePath("castle/sky.hdr"), "x");
        put(dir.filePath("castle/scene.json"),
            "{'name':'Castle','default':true,'models':['castle.glb',{'file':'castle.glb','position':[1,2,3],'scale':2}],'environment':'sky.hdr',"
            "'background':'#102030','camera':{'position':[0,1,5],'fov':500},'sun':{'brightness':2},'surprise':1}");
        const auto scene = Scenes::read(dir.filePath("castle"));
        QVERIFY(scene);
        QCOMPARE(scene->value("id").toString(), "castle");
        QCOMPARE(scene->value("name").toString(), "Castle");
        QVERIFY(scene->value("default").toBool());
        QCOMPARE(scene->value("models").toList().size(), 2);
        QCOMPARE(scene->value("models").toList()[1].toMap()["position"].toList()[2].toDouble(), 3.0);
        QVERIFY(scene->value("environment").toUrl().isLocalFile());
        QCOMPARE(scene->value("camera").toMap()["fov"].toDouble(), 120.0);
        QVERIFY(!scene->contains("surprise"));
        QVERIFY(!scene->contains("fog"));
    }

    void unusable_data()
    {
        QTest::addColumn<QByteArray>("json");
        QTest::newRow("not json") << QByteArray("nonsense");
        QTest::newRow("no models") << QByteArray("{'name':'Empty'}");
        QTest::newRow("missing model") << QByteArray("{'models':['gone.glb']}");
        QTest::newRow("outside the folder") << QByteArray("{'models':['../outside.glb']}");
        QTest::newRow("not a model") << QByteArray("{'models':['scene.json']}");
    }
    void unusable()
    {
        QFETCH(QByteArray, json);
        QTemporaryDir dir;
        put(dir.filePath("outside.glb"), "x");
        put(dir.filePath("bad/scene.json"), json);
        QVERIFY(!Scenes::read(dir.filePath("bad")));
        QVERIFY(!Scenes::read(dir.filePath("nowhere")));
    }
};

QTEST_GUILESS_MAIN(AetheriaScenesTest)

#include "AetheriaScenes_test.moc"
