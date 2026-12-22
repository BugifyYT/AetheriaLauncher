// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QObject>
#include <QVariantList>

class Modpack;

/// The player's own things: worlds and screenshots.
class PlayerLibrary : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList worlds READ worlds NOTIFY changed)
    Q_PROPERTY(QVariantList screenshots READ screenshots NOTIFY changed)
    Q_PROPERTY(QString lastWorldName READ lastWorldName NOTIFY changed)
    Q_PROPERTY(QString lastWorldFolder READ lastWorldFolder NOTIFY changed)

   public:
    PlayerLibrary(Modpack* modpack, QObject* parent);

    QVariantList worlds() const { return m_worlds; }
    QVariantList screenshots() const { return m_screenshots; }
    QString lastWorldName() const { return m_worlds.isEmpty() ? QString() : m_worlds.first().toMap().value("name").toString(); }
    QString lastWorldFolder() const { return m_worlds.isEmpty() ? QString() : m_worlds.first().toMap().value("folder").toString(); }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void openFolder(const QString& shelf);
    Q_INVOKABLE void openFile(const QString& path);

   signals:
    void changed();

   private:
    Modpack* m_modpack;
    QVariantList m_worlds;
    QVariantList m_screenshots;
    int m_request = 0;
};
