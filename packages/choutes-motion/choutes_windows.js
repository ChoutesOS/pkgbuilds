/*
    ChoutesOS window motion: windows open and close on a spring, in the manner of rust-glass
    (github.com/MasterKPG/rust-glass, MIT or Apache-2.0): a window grows from 78 % of its size
    with a small bounce and fades in; it closes quickly, without a bounce. Dialogs settle from a
    little larger than their size, like the dialogs of rust-glass.

    Based on the Scale effect of KWin:
    SPDX-FileCopyrightText: 2018, 2021 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-FileCopyrightText: 2026 ChoutesOS
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

// rust-glass opens a window with a spring of 0.44 s and damping 0.70, and closes it with a
// critically damped spring of 0.26 s. OutBack is the KWin curve closest to the first (it passes
// the target by a few percent and settles), OutCubic to the second (fast at first, no bounce).
class ChoutesWindowsEffect {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));
        effect.animationEnded.connect(this.cleanupForcedRoles.bind(this));
        effects.windowAdded.connect(this.slotWindowAdded.bind(this));
        effects.windowClosed.connect(this.slotWindowClosed.bind(this));
        effects.windowDataChanged.connect(this.slotWindowDataChanged.bind(this));
        this.loadConfig();
    }

    loadConfig() {
        this.openDuration = animationTime(380);
        this.fadeInDuration = animationTime(200);
        this.closeDuration = animationTime(220);
    }

    setupForcedRoles(window) {
        window.setData(Effect.WindowForceBlurRole, true);
    }

    cleanupForcedRoles(window) {
        window.setData(Effect.WindowForceBlurRole, null);
    }

    skip(window) {
        return effects.hasActiveFullScreenEffect
            || !window.canBeAnimatedByToplevelOpenCloseEffect
            || !window.visible
            // The stock open/close effects stay in charge when the user turned one back on.
            || effects.isEffectLoaded("scale")
            || effects.isEffectLoaded("glide");
    }

    slotWindowAdded(window) {
        if (this.skip(window) || effect.isGrabbed(window, Effect.WindowAddedGrabRole)) {
            return;
        }
        this.setupForcedRoles(window);
        const dialog = window.modal;
        window.choutesOpen = animate({
            window: window,
            curve: QEasingCurve.OutBack,
            duration: this.openDuration,
            animations: [
                {
                    type: Effect.Scale,
                    from: dialog ? 1.08 : 0.78,
                    to: 1.0
                },
                {
                    type: Effect.Opacity,
                    curve: QEasingCurve.OutCubic,
                    duration: this.fadeInDuration,
                    from: 0.0,
                    to: 1.0
                }
            ]
        });
    }

    slotWindowClosed(window) {
        if (this.skip(window) || window.skipsCloseAnimation
            || effect.isGrabbed(window, Effect.WindowClosedGrabRole)) {
            return;
        }
        if (window.choutesOpen) {
            cancel(window.choutesOpen);
            delete window.choutesOpen;
        }
        this.setupForcedRoles(window);
        const dialog = window.modal;
        window.choutesClose = animate({
            window: window,
            curve: QEasingCurve.OutCubic,
            duration: this.closeDuration,
            animations: [
                {
                    type: Effect.Scale,
                    from: 1.0,
                    to: dialog ? 1.04 : 0.84
                },
                {
                    type: Effect.Opacity,
                    from: 1.0,
                    to: 0.0
                }
            ]
        });
    }

    slotWindowDataChanged(window, role) {
        if (role == Effect.WindowAddedGrabRole) {
            if (window.choutesOpen && effect.isGrabbed(window, role)) {
                cancel(window.choutesOpen);
                delete window.choutesOpen;
                this.cleanupForcedRoles(window);
            }
        } else if (role == Effect.WindowClosedGrabRole) {
            if (window.choutesClose && effect.isGrabbed(window, role)) {
                cancel(window.choutesClose);
                delete window.choutesClose;
                this.cleanupForcedRoles(window);
            }
        }
    }
}

new ChoutesWindowsEffect();
