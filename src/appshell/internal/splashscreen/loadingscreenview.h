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

#ifndef AU_APPSHELL_LOADINGSCREENVIEW_H
#define AU_APPSHELL_LOADINGSCREENVIEW_H

#include <QElapsedTimer>
#include <QImage>
#include <QTimer>
#include <QWidget>

#include "modularity/ioc.h"

namespace au::appshell {
//! The AUDAX opener: the wordmark floats over the desktop with a chromatic
//! aberration that settles after it appears, fades in, shrinks slowly and
//! fades out after at least five seconds.
class LoadingScreenView : public QWidget, public muse::Contextable
{
    Q_OBJECT

public:
    explicit LoadingScreenView(const muse::modularity::ContextPtr& ctx, QWidget* parent = nullptr);

    //! Loading is done: fade out once the minimum display time has passed
    void finish();

signals:
    void finished();

private:
    bool event(QEvent* event) override;
    void draw(QPainter* painter);
    void onFrame();
    void buildImages();
    void composeFrame(double aberration);

    double elapsedSeconds() const;
    double opacityAt(double t) const;

    QImage m_halo;
    QImage m_channels[3]; // the logo in pure red, green and blue
    QImage m_frame;       // halo plus the shifted channels, redrawn while the aberration settles
    double m_frameAberration = -1.0;
    QElapsedTimer m_clock;
    QTimer m_frameTimer;
    double m_fadeOutStart = -1.0;
};
}

#endif // AU_APPSHELL_LOADINGSCREENVIEW_H
