// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QObject>
#include <QVariant>

#include <optional>

/// What can stand behind the Play button: the painting, and scenes made in Blender.
/// A scene is a folder with a scene.json and the models it names. docs/SCENES.md has the format.
/// Scenes that ship with the launcher come first, then the ones in the player's data folder.
class Scenes : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList list READ list NOTIFY changed)
    Q_PROPERTY(QString current READ current WRITE setCurrent NOTIFY changed)
    Q_PROPERTY(QVariantMap active READ active NOTIFY changed)

   public:
    explicit Scenes(QObject* parent = nullptr);

    /// {id, name} of each choice. The painting has the empty id.
    QVariantList list() const;
    QString current() const { return m_active.value("id").toString(); }
    void setCurrent(const QString& id);
    QVariantMap active() const { return m_active; }

    Q_INVOKABLE void refresh();

    /// Reads one scene folder. Nothing outside the folder can be named, and only known keys come back.
    static std::optional<QVariantMap> read(const QString& path);

   signals:
    void changed();

   private:
    void choose();

    QList<QVariantMap> m_scenes;
    QVariantMap m_active;
};
