// SPDX-License-Identifier: GPL-3.0-only
/*
 *  Prism Launcher - Minecraft Launcher
 *  Copyright (C) 2026 Aetheria Contributors
 *
 *  This program is free software: you can redistribute it and/or modify
 *  it under the terms of the GNU General Public License as published by
 *  the Free Software Foundation, version 3.
 *
 *  This program is distributed in the hope that it will be useful,
 *  but WITHOUT ANY WARRANTY; without even the implied warranty of
 *  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *  GNU General Public License for more details.
 *
 *  You should have received a copy of the GNU General Public License
 *  along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

#pragma once

#include <QByteArray>
#include <QString>

#include "Validator.h"

namespace Net {
/// Validates that a downloaded file has exactly the expected number of bytes.
class SizeValidator : public Validator {
   public:
    explicit SizeValidator(qint64 expectedSize) : m_expectedSize(expectedSize) {}
    ~SizeValidator() override = default;

    void init() override { m_writtenBytes = 0; }
    void write(const QByteArray& data) override { m_writtenBytes += data.size(); }
    void abort() override { m_writtenBytes = 0; }

    Result<> validate() override
    {
        if (m_expectedSize > 0 && m_writtenBytes != m_expectedSize) {
            return std::unexpected(
                QString("Size mismatch: expected %1 bytes, got %2 bytes").arg(m_expectedSize).arg(m_writtenBytes));
        }
        return {};
    }

   private:
    qint64 m_expectedSize = -1;
    qint64 m_writtenBytes = 0;
};
}  // namespace Net
