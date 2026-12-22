// SPDX-License-Identifier: GPL-3.0-only
#include "AetheriaTheme.h"

#include <QObject>

namespace {
constexpr auto kInk = "#110e19";
constexpr auto kInkRaised = "#1b1727";
constexpr auto kInkHover = "#282238";
constexpr auto kCream = "#f7efe4";
constexpr auto kLamp = "#ffd98c";
constexpr auto kLampInk = "#2b1d06";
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
    p.setColor(QPalette::Window, QColor(kInk));
    p.setColor(QPalette::WindowText, QColor(kCream));
    p.setColor(QPalette::Base, QColor("#16121f"));
    p.setColor(QPalette::AlternateBase, QColor(kInkRaised));
    p.setColor(QPalette::ToolTipBase, QColor(kInkHover));
    p.setColor(QPalette::ToolTipText, QColor(kCream));
    p.setColor(QPalette::Text, QColor(kCream));
    p.setColor(QPalette::Button, QColor(kInkHover));
    p.setColor(QPalette::ButtonText, QColor(kCream));
    p.setColor(QPalette::BrightText, QColor("#ff8f6b"));
    p.setColor(QPalette::Link, QColor(kLamp));
    p.setColor(QPalette::Highlight, QColor(kLamp));
    p.setColor(QPalette::HighlightedText, QColor(kLampInk));
    p.setColor(QPalette::PlaceholderText, QColor("#8d8398"));
    return fadeInactive(p, fadeAmount(), fadeColor());
}

double AetheriaTheme::fadeAmount()
{
    return 0.5;
}

QColor AetheriaTheme::fadeColor()
{
    return { kInk };
}

bool AetheriaTheme::hasStyleSheet()
{
    return true;
}

QString AetheriaTheme::appStyleSheet()
{
    return QStringLiteral(R"(
QToolTip { color: #f7efe4; background: #282238; border: 1px solid #3a3250; padding: 5px 8px; }
QPushButton { background: #282238; color: #f7efe4; border: none; border-radius: 7px; padding: 8px 16px; font-weight: 600; }
QPushButton:hover { background: #342c48; }
QPushButton:pressed { background: #221c31; }
QPushButton:default { background: #ffd98c; color: #2b1d06; }
QPushButton:default:hover { background: #ffe5ad; }
QPushButton:disabled { background: #1b1727; color: #6d6479; }
QPushButton:focus { outline: none; border: 1px solid #ffd98c; }
QPushButton::menu-indicator { width: 0; }
QLineEdit, QPlainTextEdit, QTextEdit, QSpinBox, QDoubleSpinBox, QComboBox { background: #1b1727; color: #f7efe4; border: 1px solid #332b47; border-radius: 6px; padding: 6px 8px; selection-background-color: #ffd98c; selection-color: #2b1d06; }
QLineEdit:focus, QPlainTextEdit:focus, QTextEdit:focus, QSpinBox:focus, QDoubleSpinBox:focus, QComboBox:focus { border-color: #ffd98c; }
QGroupBox { border: none; border-top: 1px solid #2b243d; margin-top: 14px; padding-top: 14px; font-weight: 600; }
QGroupBox::title { subcontrol-origin: margin; left: 0; padding-right: 8px; }
QTabWidget::pane { border: none; border-top: 1px solid #2b243d; }
QTabBar::tab { background: transparent; color: #b5aabf; padding: 8px 14px; font-weight: 600; border-bottom: 2px solid transparent; }
QTabBar::tab:hover { color: #f7efe4; }
QTabBar::tab:selected { color: #f7efe4; border-bottom-color: #ffd98c; }
QTreeView, QListView, QTableView { background: #16121f; border: 1px solid #2b243d; border-radius: 6px; outline: none; }
QHeaderView::section { background: #16121f; color: #b5aabf; border: none; border-bottom: 1px solid #2b243d; padding: 6px 8px; }
QToolBar { border: none; spacing: 4px; }
QToolButton { border: none; border-radius: 6px; padding: 6px 8px; }
QToolButton:hover { background: #282238; }
QMenu { background: #1b1727; border: 1px solid #332b47; padding: 6px; }
QMenu::item { padding: 7px 22px; border-radius: 5px; }
QMenu::item:selected { background: #342c48; color: #f7efe4; }
QMenu::separator { height: 1px; background: #332b47; margin: 6px 8px; }
QProgressBar { background: #1b1727; border: none; border-radius: 3px; height: 6px; text-align: center; color: transparent; }
QProgressBar::chunk { background: #ffd98c; border-radius: 3px; }
QScrollBar:vertical { background: transparent; width: 12px; margin: 0; }
QScrollBar::handle:vertical { background: #3a3250; border-radius: 3px; min-height: 32px; margin: 2px 3px; }
QScrollBar::handle:vertical:hover { background: #5b5076; }
QScrollBar:horizontal { background: transparent; height: 12px; margin: 0; }
QScrollBar::handle:horizontal { background: #3a3250; border-radius: 3px; min-width: 32px; margin: 3px 2px; }
QScrollBar::handle:horizontal:hover { background: #5b5076; }
QScrollBar::add-line, QScrollBar::sub-line { width: 0; height: 0; }
QScrollBar::add-page, QScrollBar::sub-page { background: transparent; }
)");
}
