// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/Scenes.h"

#include <QColor>
#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QUrl>

#include "Application.h"
#include "BuildConfig.h"
#include "settings/SettingsObject.h"

namespace {
/// The setting before anyone chose: a scene that ships as the default one, or else the painting.
const QString kAutomatic = "auto";

/// A file inside `folder`, or nothing.
QUrl fileIn(const QDir& folder, const QString& name, const QStringList& suffixes)
{
    const QFileInfo file(folder.filePath(name));
    if (name.isEmpty() || QDir::isAbsolutePath(name) || !file.isFile() || !suffixes.contains(file.suffix().toLower()) ||
        !file.canonicalFilePath().startsWith(folder.canonicalPath() + '/')) {
        return {};
    }
    return QUrl::fromLocalFile(file.canonicalFilePath());
}

/// [x, y, z], as long as all three are numbers.
void copyVector(const QJsonObject& from, const QString& key, QVariantMap& to)
{
    const auto array = from.value(key).toArray();
    if (array.size() == 3 && array[0].isDouble() && array[1].isDouble() && array[2].isDouble()) {
        to[key] = array.toVariantList();
    }
}

void copyNumber(const QJsonObject& from, const QString& key, QVariantMap& to, double least, double most)
{
    if (const auto value = from.value(key); value.isDouble()) {
        to[key] = qBound(least, value.toDouble(), most);
    }
}

void copyColor(const QJsonObject& from, const QString& key, QVariantMap& to)
{
    if (const auto text = from.value(key).toString(); QColor::isValidColorName(text)) {
        to[key] = text;
    }
}
}  // namespace

Scenes::Scenes(QObject* parent) : QObject(parent)
{
    refresh();
}

std::optional<QVariantMap> Scenes::read(const QString& path)
{
    const QDir folder(path);
    QFile file(folder.filePath("scene.json"));
    if (!file.open(QIODevice::ReadOnly)) {
        return {};
    }
    const auto root = QJsonDocument::fromJson(file.readAll()).object();

    QVariantList models;
    const auto listed = root.value("models").toArray();
    for (const auto& value : listed) {
        QJsonObject entry = value.toObject();
        if (value.isString()) {
            entry.insert("file", value);
        }
        const QUrl source = fileIn(folder, entry.value("file").toString(), { "glb", "gltf" });
        if (source.isEmpty()) {
            qWarning() << "Scene" << path << "names a model that is not in its folder:" << entry.value("file").toString();
            return {};
        }
        QVariantMap model;
        model["source"] = source;
        copyVector(entry, "position", model);
        copyVector(entry, "rotation", model);
        copyNumber(entry, "scale", model, 0.0001, 10000);
        models.append(model);
    }
    if (models.isEmpty()) {
        qWarning() << "Scene" << path << "has no models";
        return {};
    }

    QVariantMap scene;
    const QString id = QFileInfo(path).fileName();
    scene["id"] = id;
    scene["name"] = root.value("name").toString(id);
    scene["default"] = root.value("default").toBool();
    scene["models"] = models;
    if (const QUrl sky = fileIn(folder, root.value("environment").toString(), { "hdr", "exr", "ktx", "ktx2", "png", "jpg" }); !sky.isEmpty()) {
        scene["environment"] = sky;
    }
    copyColor(root, "background", scene);
    copyNumber(root, "exposure", scene, 0, 20);
    copyNumber(root, "turn", scene, 0, 3600);
    if (const auto from = root.value("camera").toObject(); !from.isEmpty()) {
        QVariantMap camera;
        copyVector(from, "position", camera);
        copyVector(from, "target", camera);
        copyNumber(from, "fov", camera, 5, 120);
        scene["camera"] = camera;
    }
    if (const auto from = root.value("sun").toObject(); !from.isEmpty()) {
        QVariantMap sun;
        copyVector(from, "rotation", sun);
        copyColor(from, "color", sun);
        copyNumber(from, "brightness", sun, 0, 50);
        sun["shadow"] = from.value("shadow").toBool(true);
        scene["sun"] = sun;
    }
    if (const auto from = root.value("fog").toObject(); !from.isEmpty()) {
        QVariantMap fog;
        copyColor(from, "color", fog);
        copyNumber(from, "near", fog, 0, 1e7);
        copyNumber(from, "far", fog, 0, 1e7);
        scene["fog"] = fog;
    }
    return scene;
}

void Scenes::refresh()
{
    m_scenes.clear();
#ifdef LAUNCHER_SCENE_3D
    const QDir program(QCoreApplication::applicationDirPath());
    const QStringList places{ program.filePath("scenes"), program.filePath("../share/" + BuildConfig.LAUNCHER_NAME + "/scenes"),
                              QDir::current().filePath("scenes") };
    QStringList seen;
    for (const auto& place : places) {
        const auto folders = QDir(place).entryInfoList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
        for (const auto& folder : folders) {
            // On a portable installation the first and the last place are the same.
            if (seen.contains(folder.canonicalFilePath())) {
                continue;
            }
            seen.append(folder.canonicalFilePath());
            if (auto scene = read(folder.absoluteFilePath())) {
                m_scenes.append(*scene);
            }
        }
    }
#endif
    choose();
}

QVariantList Scenes::list() const
{
    QVariantList out;
    out.append(QVariantMap{ { "id", QString() }, { "name", tr("The painting") } });
    for (const auto& scene : m_scenes) {
        out.append(QVariantMap{ { "id", scene["id"] }, { "name", scene["name"] } });
    }
    return out;
}

void Scenes::choose()
{
    const QString wanted = APPLICATION->settings()->get("AetheriaScene").toString();
    m_active.clear();
    for (const auto& scene : m_scenes) {
        if (wanted == kAutomatic ? scene["default"].toBool() : scene["id"].toString() == wanted) {
            m_active = scene;
            break;
        }
    }
    emit changed();
}

void Scenes::setCurrent(const QString& id)
{
    APPLICATION->settings()->set("AetheriaScene", id);
    choose();
}
