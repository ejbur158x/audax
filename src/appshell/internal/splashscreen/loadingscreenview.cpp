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

#include "loadingscreenview.h"

#include <algorithm>
#include <cmath>

#include <QEvent>
#include <QPainter>
#include <QSvgRenderer>

using namespace au::appshell;

static const QString logoPath(":/resources/audax-streak.svg");

static constexpr QSize viewSize(880, 300);       // logical pixels, fits the logo at full scale
static constexpr qreal logoWidth = 760.0;        // logo width at scale 1
static constexpr qreal haloPadding = 40.0;       // room for the soft shadow and colour fringes
static constexpr qreal imageScale = 2.0;         // render at 2x so it stays crisp on high-DPI screens

// Timeline, in seconds
static constexpr double peakOpacity = 0.85;
static constexpr double fadeInTime = 0.6;
static constexpr double minimumLifetime = 5.0;
static constexpr double fadeOutTime = 0.8;

static double scaleAt(double t)
{
    // 100% at launch, about 84% after five seconds, still drifting smaller if loading takes longer
    return 0.80 + 0.20 * std::exp(-t / 3.2);
}

static double aberrationAt(double t)
{
    // Red/blue split in logical pixels: a strong glitch as the logo appears, settling to a subtle fringe
    return 2.5 + 7.0 * std::exp(-t / 0.45);
}

LoadingScreenView::LoadingScreenView(const muse::modularity::ContextPtr& ctx, QWidget* parent)
    : QWidget(parent), muse::Contextable(ctx)
{
    setAttribute(Qt::WA_TranslucentBackground);
    setAttribute(Qt::WA_TransparentForMouseEvents);
    resize(viewSize);

    buildImages();

    m_clock.start();
    m_frameTimer.setTimerType(Qt::PreciseTimer);
    m_frameTimer.setInterval(16);
    connect(&m_frameTimer, &QTimer::timeout, this, &LoadingScreenView::onFrame);
    m_frameTimer.start();
}

void LoadingScreenView::buildImages()
{
    QSvgRenderer renderer(logoPath);
    const QSizeF svgSize = renderer.defaultSize();
    const qreal logoHeight = svgSize.isEmpty() ? logoWidth * 0.27 : logoWidth * svgSize.height() / svgSize.width();

    const QSizeF logical(logoWidth + 2 * haloPadding, logoHeight + 2 * haloPadding);
    const QRectF logoRect(haloPadding, haloPadding, logoWidth, logoHeight);

    auto blankImage = [&]() {
        QImage image((logical * imageScale).toSize(), QImage::Format_ARGB32_Premultiplied);
        image.setDevicePixelRatio(imageScale);
        image.fill(Qt::transparent);
        return image;
    };

    // The bare white logo
    QImage logo = blankImage();
    {
        QPainter p(&logo);
        p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform);
        renderer.render(&p, logoRect);
    }

    auto tinted = [](const QImage& source, const QColor& color) {
        QImage image = source;
        QPainter p(&image);
        p.setCompositionMode(QPainter::CompositionMode_SourceIn);
        p.fillRect(QRectF(QPointF(0, 0), image.deviceIndependentSize()), color);
        return image;
    };

    // A soft dark halo, so the white logo reads on light desktops too.
    // Shrinking and enlarging again in steps is a cheap, smooth blur.
    QImage blurred = logo;
    blurred.setDevicePixelRatio(1.0);
    const QSize full = blurred.size();
    for (int divisor : { 2, 4, 8, 16, 32 }) {
        blurred = blurred.scaled(full / divisor, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    }
    blurred = blurred.scaled(full, Qt::IgnoreAspectRatio, Qt::SmoothTransformation);
    blurred.setDevicePixelRatio(imageScale);
    m_halo = tinted(blurred, QColor(0, 0, 0, 140));

    m_channels[0] = tinted(logo, QColor(255, 0, 0));
    m_channels[1] = tinted(logo, QColor(0, 255, 0));
    m_channels[2] = tinted(logo, QColor(0, 0, 255));

    m_frame = blankImage();
}

void LoadingScreenView::composeFrame(double aberration)
{
    // Once the split has settled the last frame is reused
    if (std::abs(aberration - m_frameAberration) < 0.05) {
        return;
    }
    m_frameAberration = aberration;

    m_frame.fill(Qt::transparent);
    QPainter p(&m_frame);
    p.drawImage(QPointF(0, 0), m_halo);

    // Adding the channels back together gives white where they overlap
    // and red, yellow, cyan and blue fringes where they are shifted apart
    p.setCompositionMode(QPainter::CompositionMode_Plus);
    p.drawImage(QPointF(-aberration, aberration * 0.25), m_channels[0]);
    p.drawImage(QPointF(0, 0), m_channels[1]);
    p.drawImage(QPointF(aberration, -aberration * 0.25), m_channels[2]);
}

void LoadingScreenView::finish()
{
    if (m_fadeOutStart < 0) {
        m_fadeOutStart = std::max(elapsedSeconds(), minimumLifetime - fadeOutTime);
    }
}

double LoadingScreenView::elapsedSeconds() const
{
    return m_clock.nsecsElapsed() / 1e9;
}

double LoadingScreenView::opacityAt(double t) const
{
    const double in = 1.0 - std::pow(1.0 - std::min(t / fadeInTime, 1.0), 3.0);
    double out = 0.0;
    if (m_fadeOutStart >= 0) {
        out = std::clamp((t - m_fadeOutStart) / fadeOutTime, 0.0, 1.0);
    }
    return peakOpacity * in * (1.0 - out * out);
}

void LoadingScreenView::onFrame()
{
    if (m_fadeOutStart >= 0 && elapsedSeconds() >= m_fadeOutStart + fadeOutTime) {
        m_frameTimer.stop();
        emit finished();
        return;
    }

    update();
}

bool LoadingScreenView::event(QEvent* event)
{
    if (event->type() == QEvent::Paint) {
        QPainter painter(this);
        painter.setLayoutDirection(layoutDirection());
        draw(&painter);
    }

    return QWidget::event(event);
}

void LoadingScreenView::draw(QPainter* painter)
{
    const double t = elapsedSeconds();
    const double opacity = opacityAt(t);
    if (opacity <= 0.002) {
        return;
    }

    composeFrame(aberrationAt(t));

    painter->setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform);
    painter->setOpacity(opacity);

    const qreal scale = scaleAt(t);
    const QSizeF size = m_frame.deviceIndependentSize() * scale;
    const QRectF target(QPointF((width() - size.width()) / 2, (height() - size.height()) / 2), size);
    painter->drawImage(target, m_frame);
}
