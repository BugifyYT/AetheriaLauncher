// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/StageView.h"

#include <QFontDatabase>
#include <QKeyEvent>
#include <QPointer>
#include <QQmlEngine>
#include <QQuickItem>

#include "aetheria/Shell.h"

#ifdef Q_OS_WIN
#include <windows.h>
#include <windowsx.h>
#endif

// Resources in a static library are only linked in when asked for by name, outside any namespace.
static void initResources()
{
    Q_INIT_RESOURCE(aetheria_ui);
}

namespace {
// The window can be closed and opened again while the game runs, each time with new
// objects, but a QML type is registered once per process. So the type looks them up here.
QHash<QByteArray, QPointer<QObject>> s_singletons;

void loadFonts()
{
    static const bool loaded = [] {
        for (const char* file : { "HankenGrotesk-Regular", "HankenGrotesk-Medium", "HankenGrotesk-SemiBold", "HankenGrotesk-Bold", "Jacquard24-Regular" }) {
            QFontDatabase::addApplicationFont(QString(":/aetheria/ui/fonts/%1.ttf").arg(file));
        }
        return true;
    }();
    Q_UNUSED(loaded)
}
}  // namespace

StageView::StageView(Shell* shell, const QMap<QByteArray, QObject*>& singletons) : m_shell(shell)
{
    initResources();
    loadFonts();
    for (auto it = singletons.begin(); it != singletons.end(); ++it) {
        const QByteArray name = it.key();
        if (!s_singletons.contains(name)) {
            qmlRegisterSingletonType<QObject>("Aetheria.Core", 1, 0, name.constData(), [name](QQmlEngine*, QJSEngine*) -> QObject* {
                QObject* object = s_singletons.value(name);
                QJSEngine::setObjectOwnership(object, QJSEngine::CppOwnership);
                return object;
            });
        }
        s_singletons[name] = it.value();
    }

    QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering);
    setTitle("Aetheria Launcher");  // what a screen reader announces
    setColor(QColor(0x11, 0x0e, 0x19));
    setResizeMode(QQuickView::SizeRootObjectToView);
    connect(this, &QQuickWindow::sceneGraphError, this,
            [this](QQuickWindow::SceneGraphError, const QString& message) { emit graphicsFailed(message); });
    setSource(QUrl("qrc:/aetheria/ui/qml/Main.qml"));
    for (const auto& error : errors()) {
        qCritical() << error.toString();
    }
}

StageView::Zone StageView::zoneAt(QPoint native) const
{
    const QPointF point = QPointF(native) / devicePixelRatio();
    if (point.y() < 5 && !m_shell->maximized()) {
        return Zone::TopEdge;
    }
    if (!rootObject() || point.y() > 60) {
        return Zone::Content;
    }
    QVariant zone;
    QMetaObject::invokeMethod(rootObject(), "zoneAt", Q_RETURN_ARG(QVariant, zone), Q_ARG(QVariant, point.x()), Q_ARG(QVariant, point.y()));
    const QString name = zone.toString();
    return name == "caption" ? Zone::Caption : name == "maximize" ? Zone::Maximize : Zone::Content;
}

bool StageView::event(QEvent* event)
{
    switch (event->type()) {
        case QEvent::KeyPress: {
            const int key = static_cast<QKeyEvent*>(event)->key();
            if (key == Qt::Key_Tab || key == Qt::Key_Backtab) {
                m_shell->setKeyboardNavigation(true);
            }
            break;
        }
        case QEvent::MouseButtonPress:
            m_shell->setKeyboardNavigation(false);
            break;
        default:
            break;
    }
    return QQuickView::event(event);
}

bool StageView::nativeEvent(const QByteArray& eventType, void* message, qintptr* result)
{
#ifdef Q_OS_WIN
    // Where the interface acts as the title bar, let the window behind us have the mouse.
    auto* msg = static_cast<MSG*>(message);
    if (msg->message == WM_NCHITTEST) {
        POINT point{ GET_X_LPARAM(msg->lParam), GET_Y_LPARAM(msg->lParam) };
        ScreenToClient(msg->hwnd, &point);
        if (zoneAt(QPoint(point.x, point.y)) != Zone::Content) {
            *result = HTTRANSPARENT;
            return true;
        }
    }
#endif
    return QQuickView::nativeEvent(eventType, message, result);
}
