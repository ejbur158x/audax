/*
 * SPDX-License-Identifier: GPL-3.0-only
 * MuseScore-CLA-applies
 *
 * MuseScore
 * Music Composition & Notation
 *
 * Copyright (C) 2022 MuseScore BVBA and others
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License version 3 as
 * published by the Free Software Foundation.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <https://www.gnu.org/licenses/>.
 */

#include "splashscreen.h"

#include <QApplication>
#include <QPainter>
#include <QScreen>
#include <QTimer>

#include "loadingscreenview.h"
#include "newinstanceloadingscreenview.h"
#include "startupsound.h"

using namespace au::appshell;

#ifdef Q_OS_MAC
// Necessary to remove undesired background, so that we really get our rounded corners
static constexpr Qt::WindowFlags splashScreenWindowFlags = (Qt::SplashScreen | Qt::FramelessWindowHint) & ~Qt::Sheet | Qt::Window;
#else
static constexpr Qt::WindowFlags splashScreenWindowFlags = Qt::SplashScreen | Qt::FramelessWindowHint;
#endif

SplashScreen::SplashScreen(const muse::modularity::ContextPtr& ctx, SplashScreen::SplashScreenType type, bool forNewScore,
                           const QString& openingFileName)
    : QWidget(nullptr, splashScreenWindowFlags), muse::Contextable(ctx)
{
    setAttribute(Qt::WA_TranslucentBackground);

    switch (type) {
    case SplashScreen::Default:
        // The opener floats above everything, including the main window once
        // it appears, and lets clicks through to whatever is underneath.
        // No system shadow: macOS would trace one around the soft halo's edge.
        setWindowFlags(windowFlags() | Qt::WindowStaysOnTopHint | Qt::WindowTransparentForInput
                       | Qt::NoDropShadowWindowHint);
        setAttribute(Qt::WA_ShowWithoutActivating);
        setAttribute(Qt::WA_TransparentForMouseEvents);
        m_view = new LoadingScreenView(iocContext(), this);
        break;
    case SplashScreen::ForNewInstance:
        m_view = new NewInstanceLoadingScreenView(forNewScore, openingFileName, this);
        break;
    }

    setSize(m_view->size());

    repaint();
}

// The views paint themselves as child widgets. The splash no longer paints
// them a second time on top, which would double the opener's translucency.
void SplashScreen::repaint()
{
    QWidget::repaint();
    QCoreApplication::processEvents(QEventLoop::ExcludeUserInputEvents);
}

void SplashScreen::finish()
{
    if (auto loadingView = qobject_cast<LoadingScreenView*>(m_view)) {
        // The blip marks the main window being ready: it is queued behind the
        // start page opening, while the logo is still fading over the window
        QTimer::singleShot(200, qApp, []() { playStartupSound(); });

        connect(loadingView, &LoadingScreenView::finished, this, [this]() {
            close();
            deleteLater();
        });
        loadingView->finish();
        return;
    }

    close();
    deleteLater();
}

void SplashScreen::setSize(const QSize& size)
{
    if (m_view) {
        resize(m_view->size());

        if (screen()) {
            move(screen()->geometry().center() - QPoint(size.width() / 2, size.height() / 2));
        }
    }
}
