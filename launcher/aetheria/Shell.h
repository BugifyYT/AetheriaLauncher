// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QObject>
#include <QTimer>
#include <QVariantMap>

class MainWindow;

/// What the interface needs to know about the window and the machine around it.
class Shell : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool reducedMotion READ reducedMotion NOTIFY reducedMotionChanged)
    Q_PROPERTY(bool ambient READ ambient NOTIFY ambientChanged)
    Q_PROPERTY(double hour READ hour NOTIFY hourChanged)
    Q_PROPERTY(bool keyboardNavigation READ keyboardNavigation NOTIFY keyboardNavigationChanged)
    Q_PROPERTY(bool customChrome READ customChrome CONSTANT)
    Q_PROPERTY(bool maximized READ maximized NOTIFY windowStateChanged)
    Q_PROPERTY(bool maximizeHovered READ maximizeHovered NOTIFY maximizeHoveredChanged)

   public:
    explicit Shell(MainWindow* window);

    bool reducedMotion() const { return m_reducedMotion; }
    bool ambient() const { return m_visible && m_active && !m_gameRunning; }
    double hour() const { return m_hour; }
    bool keyboardNavigation() const { return m_keyboard; }
    bool customChrome() const;
    bool maximized() const;
    bool maximizeHovered() const { return m_maximizeHovered; }

    void setVisible(bool visible);
    void setActive(bool active);
    void setGameRunning(bool running);
    void setKeyboardNavigation(bool keyboard);
    void setMaximizeHovered(bool hovered);

    Q_INVOKABLE void minimize();
    Q_INVOKABLE void toggleMaximize();
    Q_INVOKABLE void close();
    Q_INVOKABLE void quitAnyway();
    Q_INVOKABLE void openUrl(const QString& url);
    Q_INVOKABLE void copy(const QString& text);
    Q_INVOKABLE void openDataFolder();
    Q_INVOKABLE void openLogs();
    Q_INVOKABLE void openAdvancedSettings();
    Q_INVOKABLE void openAbout();

   public slots:
    void updateReducedMotion();

   signals:
    void reducedMotionChanged();
    void ambientChanged();
    void hourChanged();
    void keyboardNavigationChanged();
    void windowStateChanged();
    void maximizeHoveredChanged();

    void notice(const QString& text);
    void problem(const QString& title, const QString& body);
    void pageRequested(const QString& page);
    void signInRequested();
    void quitQuestioned();

   private:
    void updateHour();

    MainWindow* m_window;
    QTimer m_clock;
    double m_hour = 12;
    bool m_reducedMotion = false;
    bool m_visible = true;
    bool m_active = true;
    bool m_gameRunning = false;
    bool m_keyboard = false;
    bool m_maximizeHovered = false;
};
