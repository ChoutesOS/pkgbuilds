/*
    ChoutesOS minimise motion, in the manner of rust-glass (github.com/MasterKPG/rust-glass, MIT
    or Apache-2.0): a minimised window shrinks into its button in the taskbar and fades out; when
    it is restored it springs back out of the button with a small bounce. Pressing the button
    again during the motion turns it around without a jump.

    Based on the Squash effect of KWin:
    SPDX-FileCopyrightText: 2018 Vlad Zahorodnii <vlad.zahorodnii@kde.org>
    SPDX-FileCopyrightText: 2026 ChoutesOS
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

class ChoutesMinimizeEffect {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));
        effect.animationEnded.connect(this.cleanup.bind(this));
        effects.windowAdded.connect(this.manage.bind(this));
        for (const window of effects.stackingOrder) {
            this.manage(window);
        }
        this.loadConfig();
    }

    manage(window) {
        window.minimizedChanged.connect(() => {
            // Squash or Magic Lamp stays in charge when the user turned one back on.
            if (effects.isEffectLoaded("squash") || effects.isEffectLoaded("magiclamp")) {
                return;
            }
            if (window.minimized) {
                this.slotWindowMinimized(window);
            } else {
                this.slotWindowUnminimized(window);
            }
        });
    }

    loadConfig() {
        this.minimizeDuration = animationTime(300);
        this.restoreDuration = animationTime(420);
        this.fadeInDuration = animationTime(180);
    }

    cleanup(window) {
        window.setData(Effect.WindowForceBlurRole, null);
    }

    // Where the window goes: its taskbar button, or, without one, the middle of the window.
    target(window) {
        const g = window.geometry;
        const icon = window.iconGeometry;
        const hasIcon = icon.width > 0 && icon.height > 0;
        const ix = hasIcon ? icon.x + icon.width / 2 : g.x + g.width / 2;
        const iy = hasIcon ? icon.y + icon.height / 2 : g.y + g.height / 2;
        let scale = hasIcon ? Math.max(icon.width / g.width, icon.height / g.height) : 0.3;
        scale = Math.min(Math.max(scale, 0.08), 0.3);
        return {
            offset: { value1: ix - (g.x + g.width / 2), value2: iy - (g.y + g.height / 2) },
            scale: scale
        };
    }

    slotWindowMinimized(window) {
        if (effects.hasActiveFullScreenEffect) {
            return;
        }
        if (window.choutesRestore) {
            if (redirect(window.choutesRestore, Effect.Backward)) {
                return;
            }
            cancel(window.choutesRestore);
            delete window.choutesRestore;
        }
        if (window.choutesMinimize) {
            if (redirect(window.choutesMinimize, Effect.Forward)) {
                return;
            }
            cancel(window.choutesMinimize);
        }
        const t = this.target(window);
        window.setData(Effect.WindowForceBlurRole, true);
        window.choutesMinimize = animate({
            window: window,
            curve: QEasingCurve.InOutCubic,
            duration: this.minimizeDuration,
            keepAlive: false,
            animations: [
                { type: Effect.Translation, from: { value1: 0, value2: 0 }, to: t.offset },
                { type: Effect.Scale, from: 1.0, to: t.scale },
                { type: Effect.Opacity, from: 1.0, to: 0.0, curve: QEasingCurve.InQuad }
            ]
        });
    }

    slotWindowUnminimized(window) {
        if (effects.hasActiveFullScreenEffect) {
            return;
        }
        if (window.choutesMinimize) {
            if (redirect(window.choutesMinimize, Effect.Backward)) {
                return;
            }
            cancel(window.choutesMinimize);
            delete window.choutesMinimize;
        }
        if (window.choutesRestore) {
            if (redirect(window.choutesRestore, Effect.Forward)) {
                return;
            }
            cancel(window.choutesRestore);
        }
        const t = this.target(window);
        window.setData(Effect.WindowForceBlurRole, true);
        window.choutesRestore = animate({
            window: window,
            curve: QEasingCurve.OutBack,
            duration: this.restoreDuration,
            keepAlive: false,
            animations: [
                { type: Effect.Translation, from: t.offset, to: { value1: 0, value2: 0 } },
                { type: Effect.Scale, from: t.scale, to: 1.0 },
                { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutCubic, duration: this.fadeInDuration }
            ]
        });
    }
}

new ChoutesMinimizeEffect();
