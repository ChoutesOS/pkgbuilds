/*
 * The window buttons of ChoutesOS, drawn on Klassy's 18 x 18 grid. ChoutesOS's own shapes:
 * close is a short, round-ended cross; minimise a round-ended line at the middle; maximise a
 * square with soft round corners; restore two soft squares, the back one shown only by its
 * corner. Every other button (keep above, shade, menu, ...) is drawn as in Klassy.
 *
 * It takes the place of Klassy's stylecairncentered.h (the style named in klassyrc), so the
 * settings of ChoutesOS stay as they are.
 *
 * SPDX-FileCopyrightText: 2026 ChoutesOS <admin@choutes.com>
 * SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
 */

#pragma once

#include "stylecairndynamic.h"

#include <QPainter>
#include <QPainterPath>
#include <QPen>

namespace Klassy
{

class RenderCairnCentered18By18 : public RenderCairnDynamic18By18
{
public:
    RenderCairnCentered18By18(QPainter *painter)
        : RenderCairnDynamic18By18(painter) { };

    void renderCloseIcon() override
    {
        QPen pen = choutesPen();
        // The cross is a little smaller than the square, so all three buttons look the same size.
        const qreal a = m_shrinkCloseIcon ? 6.25 : 5.75;
        const qreal b = 18.0 - a;
        m_painter->setPen(pen);
        m_painter->drawLine(QPointF(a, a), QPointF(b, b));
        m_painter->drawLine(QPointF(b, a), QPointF(a, b));
    }

    void renderMinimizeIcon() override
    {
        m_painter->setPen(choutesPen());
        m_painter->drawLine(QPointF(5.25, 9.0), QPointF(12.75, 9.0));
    }

    void renderMaximizeIcon() override
    {
        m_painter->setPen(choutesPen());
        m_painter->setBrush(Qt::NoBrush);
        m_painter->drawRoundedRect(QRectF(5.25, 5.25, 7.5, 7.5), 2.25, 2.25);
    }

    void renderFloatIcon() override
    {
        m_painter->setPen(choutesPen());
        m_painter->setBrush(Qt::NoBrush);
        // The front square, low and to the left.
        m_painter->drawRoundedRect(QRectF(4.75, 7.25, 6.0, 6.0), 1.75, 1.75);
        // The back square, high and to the right: only the part outside the front square.
        QPainterPath back;
        back.moveTo(7.25, 7.25 - 0.01);
        back.lineTo(7.25, 6.5);
        back.arcTo(QRectF(7.25, 4.75, 3.5, 3.5), 180, -90);
        back.lineTo(11.5, 4.75);
        back.arcTo(QRectF(9.75, 4.75, 3.5, 3.5), 90, -90);
        back.lineTo(13.25, 9.0);
        back.arcTo(QRectF(9.75, 7.25, 3.5, 3.5), 0, -90);
        back.lineTo(10.75 + 0.01, 10.75);
        m_painter->drawPath(back);
    }

private:
    // The pen Klassy set up for this button (its colour, and the width of the user's "bold
    // button icons" choice), with round ends and joins.
    QPen choutesPen() const
    {
        QPen pen = m_painter->pen();
        pen.setCapStyle(Qt::RoundCap);
        pen.setJoinStyle(Qt::RoundJoin);
        m_painter->setRenderHint(QPainter::Antialiasing, true);
        return pen;
    }
};

}
