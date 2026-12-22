// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QMap>
#include <QQuickView>

class Shell;

/// The surface the interface is drawn on: a Qt Quick window inside the main window.
class StageView : public QQuickView {
    Q_OBJECT

   public:
    enum class Zone { Content, Caption, TopEdge, Maximize };

    /// `singletons` become the module Aetheria.Core.
    StageView(Shell* shell, const QMap<QByteArray, QObject*>& singletons);

    /// What a spot in the window does to the window itself. In device pixels.
    Zone zoneAt(QPoint native) const;

   signals:
    void graphicsFailed(const QString& message);

   protected:
    bool event(QEvent* event) override;
    bool nativeEvent(const QByteArray& eventType, void* message, qintptr* result) override;

   private:
    Shell* m_shell;
};
