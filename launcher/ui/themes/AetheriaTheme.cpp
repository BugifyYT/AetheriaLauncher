// SPDX-License-Identifier: GPL-3.0-only
#include "AetheriaTheme.h"

#include <QObject>

namespace {
// The same colours as aetheria/ui/qml/Theme.qml.
constexpr auto kWindow = "#1c1b1f";
constexpr auto kGroup = "#262529";
constexpr auto kControl = "#3a393f";
constexpr auto kText = "#f3f1f3";
constexpr auto kAccent = "#f2bd62";
constexpr auto kAccentInk = "#271a04";
}  // namespace

QString AetheriaTheme::id()
{
    return "aetheria";
}

QString AetheriaTheme::name()
{
    return "Aetheria";
}

QString AetheriaTheme::tooltip()
{
    return {};
}

QPalette AetheriaTheme::colorScheme()
{
    QPalette p;
    p.setColor(QPalette::Window, QColor(kWindow));
    p.setColor(QPalette::WindowText, QColor(kText));
    p.setColor(QPalette::Base, QColor("#232226"));
    p.setColor(QPalette::AlternateBase, QColor(kGroup));
    p.setColor(QPalette::ToolTipBase, QColor(kControl));
    p.setColor(QPalette::ToolTipText, QColor(kText));
    p.setColor(QPalette::Text, QColor(kText));
    p.setColor(QPalette::Button, QColor(kControl));
    p.setColor(QPalette::ButtonText, QColor(kText));
    p.setColor(QPalette::BrightText, QColor("#ff8272"));
    p.setColor(QPalette::Link, QColor(kAccent));
    p.setColor(QPalette::Highlight, QColor(kAccent));
    p.setColor(QPalette::HighlightedText, QColor(kAccentInk));
    p.setColor(QPalette::PlaceholderText, QColor("#8b8890"));
    return fadeInactive(p, fadeAmount(), fadeColor());
}

double AetheriaTheme::fadeAmount()
{
    return 0.5;
}

QColor AetheriaTheme::fadeColor()
{
    return { kWindow };
}

bool AetheriaTheme::hasStyleSheet()
{
    return true;
}

QString AetheriaTheme::appStyleSheet()
{
    return QStringLiteral(R"(
QToolTip { color: #f3f1f3; background: #3a393f; border: 1px solid #4a494f; padding: 5px 8px; }
QPushButton { background: #3a393f; color: #f3f1f3; border: none; border-radius: 6px; padding: 7px 16px; font-weight: 500; }
QPushButton:hover { background: #45444b; }
QPushButton:pressed { background: #323136; }
QPushButton:default { background: #f2bd62; color: #271a04; }
QPushButton:default:hover { background: #f7ca7c; }
QPushButton:disabled { background: #262529; color: #716e76; }
QPushButton:focus { outline: none; border: 1px solid #f2bd62; }
QPushButton::menu-indicator { width: 0; }
QLineEdit, QPlainTextEdit, QTextEdit, QSpinBox, QDoubleSpinBox, QComboBox { background: #262529; color: #f3f1f3; border: 1px solid #3a393f; border-radius: 6px; padding: 6px 8px; selection-background-color: #f2bd62; selection-color: #271a04; }
QLineEdit:focus, QPlainTextEdit:focus, QTextEdit:focus, QSpinBox:focus, QDoubleSpinBox:focus, QComboBox:focus { border-color: #f2bd62; }
QGroupBox { border: none; border-top: 1px solid #343338; margin-top: 14px; padding-top: 14px; font-weight: 600; }
QGroupBox::title { subcontrol-origin: margin; left: 0; padding-right: 8px; }
QTabWidget::pane { border: none; border-top: 1px solid #343338; }
QTabBar::tab { background: transparent; color: #a9a6ad; padding: 8px 14px; font-weight: 600; border-bottom: 2px solid transparent; }
QTabBar::tab:hover { color: #f3f1f3; }
QTabBar::tab:selected { color: #f3f1f3; border-bottom-color: #f2bd62; }
QTreeView, QListView, QTableView { background: #232226; border: 1px solid #343338; border-radius: 6px; outline: none; }
QHeaderView::section { background: #232226; color: #a9a6ad; border: none; border-bottom: 1px solid #343338; padding: 6px 8px; }
QToolBar { border: none; spacing: 4px; }
QToolButton { border: none; border-radius: 6px; padding: 6px 8px; }
QToolButton:hover { background: #3a393f; }
QMenu { background: #262529; border: 1px solid #3a393f; padding: 6px; }
QMenu::item { padding: 7px 22px; border-radius: 5px; }
QMenu::item:selected { background: #45444b; color: #f3f1f3; }
QMenu::separator { height: 1px; background: #3a393f; margin: 6px 8px; }
QProgressBar { background: #262529; border: none; border-radius: 3px; height: 6px; text-align: center; color: transparent; }
QProgressBar::chunk { background: #f2bd62; border-radius: 3px; }
QScrollBar:vertical { background: transparent; width: 12px; margin: 0; }
QScrollBar::handle:vertical { background: #4a494f; border-radius: 3px; min-height: 32px; margin: 2px 3px; }
QScrollBar::handle:vertical:hover { background: #66646c; }
QScrollBar:horizontal { background: transparent; height: 12px; margin: 0; }
QScrollBar::handle:horizontal { background: #4a494f; border-radius: 3px; min-width: 32px; margin: 3px 2px; }
QScrollBar::handle:horizontal:hover { background: #66646c; }
QScrollBar::add-line, QScrollBar::sub-line { width: 0; height: 0; }
QScrollBar::add-page, QScrollBar::sub-page { background: transparent; }
)");
}
