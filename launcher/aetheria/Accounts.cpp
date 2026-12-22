// SPDX-License-Identifier: GPL-3.0-only
#include "aetheria/Accounts.h"

#include <QBuffer>
#include <QImage>
#include <QPixmap>
#include <memory>

#include <qrencode.h>

#include "Application.h"
#include "DesktopServices.h"
#include "minecraft/auth/AccountList.h"
#include "ui/dialogs/skins/SkinManageDialog.h"

namespace {
QString dataUrl(const QImage& image)
{
    if (image.isNull()) {
        return {};
    }
    QByteArray png;
    QBuffer buffer(&png);
    buffer.open(QIODevice::WriteOnly);
    image.save(&buffer, "PNG");
    return "data:image/png;base64," + QString::fromLatin1(png.toBase64());
}

/// One pixel per module; the interface scales it up without smoothing.
QString qrCode(const QString& text)
{
    const std::unique_ptr<QRcode, decltype(&QRcode_free)> qr(
        QRcode_encodeString(text.toUtf8().constData(), 0, QR_ECLEVEL_M, QR_MODE_8, 1), &QRcode_free);
    if (!qr) {
        return {};
    }
    QImage image(qr->width, qr->width, QImage::Format_ARGB32);
    for (int y = 0; y < qr->width; ++y) {
        for (int x = 0; x < qr->width; ++x) {
            image.setPixel(x, y, (qr->data[y * qr->width + x] & 1) ? qRgb(0x11, 0x0e, 0x19) : qRgba(0, 0, 0, 0));
        }
    }
    return dataUrl(image);
}
}  // namespace

Accounts::Accounts(QWidget* window) : QObject(window), m_window(window)
{
    auto* accounts = APPLICATION->accounts();
    connect(accounts, &AccountList::listChanged, this, &Accounts::rebuild);
    connect(accounts, &AccountList::defaultAccountChanged, this, &Accounts::rebuild);
    connect(accounts, &AccountList::listActivityChanged, this, &Accounts::rebuild);
    connect(accounts, &QAbstractItemModel::dataChanged, this, &Accounts::rebuild);
    rebuild();
}

Accounts::~Accounts()
{
    endSignIn();
}

bool Accounts::microsoftAvailable() const
{
    return APPLICATION->capabilities().testFlag(Application::SupportsMSA);
}

void Accounts::rebuild()
{
    auto* accounts = APPLICATION->accounts();
    const auto current = accounts->defaultAccount();
    QVariantList list;
    m_currentName.clear();
    m_currentFace.clear();
    m_currentIsMicrosoft = false;
    for (int i = 0; i < accounts->count(); ++i) {
        const auto account = accounts->at(i);
        const bool microsoft = account->accountType() == AccountType::MSA;
        QString detail = microsoft ? tr("Microsoft") : tr("Offline");
        bool trouble = false;
        if (microsoft) {
            switch (account->accountState()) {
                case AccountState::Working:
                    detail = tr("Checking with Microsoft");
                    break;
                case AccountState::Offline:
                    detail = tr("Microsoft, not reachable right now");
                    break;
                case AccountState::Disabled:
                case AccountState::Errored:
                case AccountState::Expired:
                    detail = tr("Sign in with Microsoft again");
                    trouble = true;
                    break;
                case AccountState::Gone:
                    detail = tr("This account no longer exists");
                    trouble = true;
                    break;
                default:
                    if (account->accountState() == AccountState::Online && !account->ownsMinecraft()) {
                        detail = tr("Does not own Minecraft");
                        trouble = true;
                    }
                    break;
            }
        }
        const QString name = account->profileName().isEmpty() ? account->displayName() : account->profileName();
        const QString face = dataUrl(account->getFace(8, 8).toImage());
        list.append(QVariantMap{ { "name", name }, { "detail", detail }, { "face", face }, { "current", account == current }, { "trouble", trouble } });
        if (account == current) {
            m_currentName = name;
            m_currentFace = face;
            m_currentIsMicrosoft = microsoft && !account->isActive();
        }
    }
    m_list = list;
    emit changed();
}

void Accounts::setCurrent(int index)
{
    if (index >= 0 && index < APPLICATION->accounts()->count()) {
        APPLICATION->accounts()->setDefaultAccount(APPLICATION->accounts()->at(index));
    }
}

void Accounts::addOffline(const QString& name)
{
    static const QRegularExpression valid("^[A-Za-z0-9_]{3,16}$");
    if (!valid.match(name).hasMatch()) {
        return;
    }
    if (const auto account = MinecraftAccount::createOffline(name)) {
        account->login()->start();  // completes right here
        APPLICATION->accounts()->addAccount(account);
        APPLICATION->accounts()->setDefaultAccount(account);
        emit welcomed(name);
    }
}

void Accounts::remove(int index)
{
    if (index >= 0 && index < m_list.size()) {
        emit removalAsked(index, m_list[index].toMap().value("name").toString());
    }
}

void Accounts::confirmRemove(int index)
{
    auto* accounts = APPLICATION->accounts();
    if (index < 0 || index >= accounts->count()) {
        return;
    }
    const bool wasCurrent = accounts->defaultAccount() == accounts->at(index);
    accounts->removeAccount(accounts->index(index));
    if (wasCurrent && accounts->count() > 0) {
        accounts->setDefaultAccount(accounts->at(0));
    }
    rebuild();
}

void Accounts::manageSkin()
{
    const auto account = APPLICATION->accounts()->defaultAccount();
    if (account && account->accountType() == AccountType::MSA && !account->isActive()) {
        SkinManageDialog(m_window, account).exec();
    }
}

// ---- Microsoft

void Accounts::beginMicrosoft()
{
    if (m_pending || !microsoftAvailable()) {
        return;
    }
    m_pending = MinecraftAccount::createBlankMSA();
    m_status = tr("Getting a sign-in link");
    m_error.clear();
    m_browserFlow.reset(new AuthFlow(m_pending->accountData(), AuthFlow::Action::Login));
    m_codeFlow.reset(new AuthFlow(m_pending->accountData(), AuthFlow::Action::DeviceCode));
    follow(m_browserFlow.get());
    follow(m_codeFlow.get());
    emit signInChanged();
    QMetaObject::invokeMethod(m_browserFlow.get(), &Task::start, Qt::QueuedConnection);
    QMetaObject::invokeMethod(m_codeFlow.get(), &Task::start, Qt::QueuedConnection);
}

void Accounts::follow(AuthFlow* flow)
{
    connect(flow, &Task::succeeded, this, &Accounts::signedIn, Qt::QueuedConnection);
    connect(flow, &AuthFlow::authorizeWithBrowser, this, [this](const QUrl& url) {
        m_browserUrl = url;
        m_status = tr("Waiting for you to sign in");
        emit signInChanged();
    });
    connect(flow, &AuthFlow::authorizeWithBrowserWithExtra, this, [this](QString url, const QString& code, int) {
        if (url == "https://www.microsoft.com/link" && !code.isEmpty()) {
            url += "?otc=" + code;
        }
        m_code = code;
        m_qr = qrCode(url);
        m_status = tr("Waiting for you to sign in");
        emit signInChanged();
    });
    connect(flow, &Task::status, this, [this](const QString& text) {
        // Only interesting once Microsoft has said yes and the rest of the checks run.
        if (!m_browserUrl.isValid() && m_code.isEmpty()) {
            return;
        }
        m_status = text;
        emit signInChanged();
    });
    connect(flow, &Task::failed, this, [this, flow](const QString& reason) {
        flow->disconnect(this);
        if (flow == m_browserFlow.get()) {
            m_browserUrl.clear();
        } else {
            m_code.clear();
            m_qr.clear();
        }
        // One way in can fail while the other still works.
        const bool otherFailed = m_browserFlow->getState() == Task::State::Failed && m_codeFlow->getState() == Task::State::Failed;
        if (otherFailed) {
            m_error = reason.trimmed();
        }
        emit signInChanged();
    });
}

void Accounts::signedIn()
{
    if (!m_pending) {
        return;
    }
    const auto account = m_pending;
    endSignIn();
    APPLICATION->accounts()->addAccount(account);
    APPLICATION->accounts()->setDefaultAccount(account);
    rebuild();
    emit welcomed(account->profileName().isEmpty() ? account->displayName() : account->profileName());
}

void Accounts::endSignIn()
{
    for (auto* flow : { &m_browserFlow, &m_codeFlow }) {
        if (*flow) {
            (*flow)->disconnect(this);
            if ((*flow)->isRunning()) {
                (*flow)->abort();
            }
        }
    }
    // Both flows write into the account, so they have to go first.
    m_browserFlow.reset();
    m_codeFlow.reset();
    m_pending.reset();
    m_browserUrl.clear();
    m_code.clear();
    m_qr.clear();
    m_error.clear();
    m_status.clear();
    emit signInChanged();
}

void Accounts::cancelMicrosoft()
{
    endSignIn();
}

void Accounts::openSignInPage()
{
    if (m_browserUrl.isValid() && DesktopServices::openUrl(m_browserUrl)) {
        m_status = tr("Finish signing in in your browser");
        emit signInChanged();
    }
}
