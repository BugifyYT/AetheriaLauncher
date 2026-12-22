// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include "FusionTheme.h"

/// Dresses the classic dialogs in the colours and type of the main window.
class AetheriaTheme : public FusionTheme {
   public:
    QString id() override;
    QString name() override;
    QString tooltip() override;
    bool hasStyleSheet() override;
    QString appStyleSheet() override;
    QPalette colorScheme() override;
    double fadeAmount() override;
    QColor fadeColor() override;
};
