/*
    ChoutesOS window motion, as on a Mac: a window that opens grows out of its app's icon in the
    taskbar (or, with no icon, from 90 % of its size in place) and fades in, smoothly and without a
    bounce; a window that closes shrinks a little and fades out. Dialogs drop in from just above
    their place, like the sheets of a Mac.

    Based on the Scale effect of KWin:
    SPDX-FileCopyrightText: 2018, 2021 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-FileCopyrightText: 2026 ChoutesOS
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

// The timing of a Mac: opening takes about a third of a second on a smooth ease out (no
// overshoot), closing about a fifth.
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
        this.openDuration = animationTime(320);
        this.fadeInDuration = animationTime(180);
        this.closeDuration = animationTime(200);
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
        const animations = [{
            type: Effect.Opacity,
            curve: QEasingCurve.OutCubic,
            duration: this.fadeInDuration,
            from: 0.0,
            to: 1.0
        }];
        const icon = window.iconGeometry;
        const frame = window.geometry;
        if (dialog) {
            // a sheet: it drops in from a little above its place
            animations.push({ type: Effect.Translation, from: { value1: 0, value2: -Math.min(48, frame.height / 6) },
                              to: { value1: 0, value2: 0 } });
        } else if (icon && icon.width > 0 && icon.height > 0 && frame.width > 0 && frame.height > 0) {
            // out of its icon in the taskbar: from the icon's size and place to the window's
            const iconScale = Math.max(icon.width / frame.width, icon.height / frame.height, 0.05);
            animations.push({ type: Effect.Scale, from: iconScale, to: 1.0 });
            animations.push({ type: Effect.Translation,
                              from: { value1: (icon.x + icon.width / 2) - (frame.x + frame.width / 2),
                                      value2: (icon.y + icon.height / 2) - (frame.y + frame.height / 2) },
                              to: { value1: 0, value2: 0 } });
        } else {
            animations.push({ type: Effect.Scale, from: 0.9, to: 1.0 });
        }
        window.choutesOpen = animate({
            window: window,
            curve: QEasingCurve.OutCubic,
            duration: this.openDuration,
            animations: animations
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
            curve: QEasingCurve.InOutQuad,
            duration: this.closeDuration,
            animations: [
                {
                    type: Effect.Scale,
                    from: 1.0,
                    to: dialog ? 0.96 : 0.92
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
