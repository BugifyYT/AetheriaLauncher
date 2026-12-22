// SPDX-License-Identifier: GPL-3.0-only
#pragma once

#include <QObject>
#include <QUrl>
#include <QVariantList>

#include "minecraft/auth/AuthFlow.h"
#include "minecraft/auth/MinecraftAccount.h"

/// Who is playing, and the Microsoft sign-in.
class Accounts : public QObject {
    Q_OBJECT
    Q_PROPERTY(int count READ count NOTIFY changed)
    Q_PROPERTY(QVariantList list READ list NOTIFY changed)
    Q_PROPERTY(bool microsoftAvailable READ microsoftAvailable CONSTANT)
    Q_PROPERTY(QString currentName READ currentName NOTIFY changed)
    Q_PROPERTY(QString currentFace READ currentFace NOTIFY changed)
    Q_PROPERTY(bool currentIsMicrosoft READ currentIsMicrosoft NOTIFY changed)
    Q_PROPERTY(bool signingIn READ signingIn NOTIFY signInChanged)
    Q_PROPERTY(QString signInCode READ signInCode NOTIFY signInChanged)
    Q_PROPERTY(bool browserReady READ browserReady NOTIFY signInChanged)
    Q_PROPERTY(QString signInError READ signInError NOTIFY signInChanged)
    Q_PROPERTY(QString signInStatus READ signInStatus NOTIFY signInChanged)
    Q_PROPERTY(QString signInQr READ signInQr NOTIFY signInChanged)

   public:
    explicit Accounts(QWidget* window);
    ~Accounts() override;

    int count() const { return int(m_list.size()); }
    QVariantList list() const { return m_list; }
    bool microsoftAvailable() const;
    QString currentName() const { return m_currentName; }
    QString currentFace() const { return m_currentFace; }
    bool currentIsMicrosoft() const { return m_currentIsMicrosoft; }
    bool signingIn() const { return m_pending != nullptr; }
    QString signInCode() const { return m_code; }
    bool browserReady() const { return m_browserUrl.isValid(); }
    QString signInError() const { return m_error; }
    QString signInStatus() const { return m_status; }
    QString signInQr() const { return m_qr; }

    Q_INVOKABLE void setCurrent(int index);
    Q_INVOKABLE void addOffline(const QString& name);
    Q_INVOKABLE void remove(int index);
    Q_INVOKABLE void confirmRemove(int index);
    Q_INVOKABLE void manageSkin();
    Q_INVOKABLE void beginMicrosoft();
    Q_INVOKABLE void cancelMicrosoft();
    Q_INVOKABLE void openSignInPage();

   signals:
    void changed();
    void signInChanged();
    void removalAsked(int index, const QString& name);
    void welcomed(const QString& name);

   private:
    void rebuild();
    void follow(AuthFlow* flow);
    void signedIn();
    void endSignIn();

    QWidget* m_window;
    QVariantList m_list;
    QString m_currentName;
    QString m_currentFace;
    bool m_currentIsMicrosoft = false;

    // Two ways in at once: the browser on this PC, or a code on another device.
    MinecraftAccountPtr m_pending;
    shared_qobject_ptr<AuthFlow> m_browserFlow;
    shared_qobject_ptr<AuthFlow> m_codeFlow;
    QUrl m_browserUrl;
    QString m_code;
    QString m_qr;
    QString m_status;
    QString m_error;
};
