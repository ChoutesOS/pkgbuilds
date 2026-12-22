/*
    ChoutesOS pop-up motion, in the manner of rust-glass (github.com/MasterKPG/rust-glass, MIT or
    Apache-2.0): a pop-up grows out of the place that opened it with a small bounce, instead of
    sliding or fading in.

    - Menus and other pop-ups grow from the corner or edge nearest the pointer.
    - Panel pop-ups (Application Launcher, system tray, calendar) grow out of the panel.
    - Notifications slide in from the side of the screen they are on, and slide back out.
    - On-screen displays (volume, brightness) pop in at the centre.
    - Tooltips appear with a short fade and a slight growth, without a bounce.
    - A panel that hides itself springs back in when it is shown again.

    Based on the Fading Popups effect of KWin (KDE, GPL-2.0-or-later).
    SPDX-FileCopyrightText: 2026 ChoutesOS
    SPDX-License-Identifier: GPL-2.0-or-later
*/

"use strict";

class ChoutesPopupsEffect {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));
        effect.animationEnded.connect(this.cleanupForcedRoles.bind(this));
        effects.windowAdded.connect(this.slotWindowAdded.bind(this));
        effects.windowClosed.connect(this.slotWindowClosed.bind(this));
        effects.windowDataChanged.connect(this.slotWindowDataChanged.bind(this));
        for (const window of effects.stackingOrder) {
            this.watchDock(window);
        }
        this.loadConfig();
    }

    // rust-glass pop-ups: shape spring 0.36-0.40 s with damping 0.72-0.80, fade 0.30 s; closing
    // 0.24-0.30 s without a bounce. Toasts: 0.46 s, damping 0.70.
    loadConfig() {
        this.menuIn = animationTime(300);
        this.appletIn = animationTime(360);
        this.notificationIn = animationTime(420);
        this.osdIn = animationTime(340);
        this.dockIn = animationTime(380);
        this.fadeIn = animationTime(170);
        this.tooltipIn = animationTime(140);
        this.out = animationTime(180);
        this.notificationOut = animationTime(240);
    }

    kind(window) {
        // The stock popup effects stay in charge when the user turned one back on;
        // sliding popups takes Plasma's applet popups, notifications and panels by force.
        const sliding = effects.isEffectLoaded("slidingpopups");
        if (window.dock) {
            return sliding ? "" : "dock";
        }
        if (!window.canBeAnimatedByPopupOpenCloseEffect || effects.isEffectLoaded("fadingpopups")) {
            return "";
        }
        if (sliding && (window.appletPopup || window.notification || window.criticalNotification)) {
            return "";
        }
        if (window.tooltip) {
            return "tooltip";
        }
        if (window.notification || window.criticalNotification) {
            return "notification";
        }
        if (window.onScreenDisplay) {
            return "osd";
        }
        if (window.appletPopup) {
            return "applet";
        }
        return "menu";
    }

    screenOf(window) {
        try {
            const s = window.screen && window.screen.geometry;
            if (s && s.width > 0 && s.height > 0) {
                return s;
            }
        } catch (e) {
        }
        return effects.virtualScreenGeometry;
    }

    // The side of the window that faces where it comes from: the panel next to it, or else the
    // nearest edge of its screen. Returns Effect.Top, Effect.Bottom, Effect.Left or Effect.Right.
    edge(window) {
        const g = window.geometry;
        let best = null;
        let bestDistance = 64;
        for (const d of effects.stackingOrder) {
            if (d === window || !d.dock || !d.visible) {
                continue;
            }
            const r = d.geometry;
            const dx = Math.max(r.x - (g.x + g.width), g.x - (r.x + r.width), 0);
            const dy = Math.max(r.y - (g.y + g.height), g.y - (r.y + r.height), 0);
            const distance = Math.max(dx, dy);
            if (distance < bestDistance) {
                best = r;
                bestDistance = distance;
            }
        }
        if (best) {
            if (best.y >= g.y + g.height - 2) {
                return Effect.Bottom;
            }
            if (best.y + best.height <= g.y + 2) {
                return Effect.Top;
            }
            if (best.x >= g.x + g.width - 2) {
                return Effect.Right;
            }
            if (best.x + best.width <= g.x + 2) {
                return Effect.Left;
            }
        }
        const s = this.screenOf(window);
        const gaps = [
            [g.y + g.height / 2 - s.y, Effect.Top],
            [s.y + s.height - (g.y + g.height / 2), Effect.Bottom],
            [g.x + g.width / 2 - s.x, Effect.Left],
            [s.x + s.width - (g.x + g.width / 2), Effect.Right]
        ];
        gaps.sort((a, b) => a[0] - b[0]);
        return gaps[0][1];
    }

    // The corner or edge of a menu nearest the pointer, where the menu was opened.
    pointerAnchor(window) {
        const g = window.geometry;
        const p = effects.cursorPos;
        let anchor = 0;
        const fx = g.width > 0 ? (p.x - g.x) / g.width : 0.5;
        const fy = g.height > 0 ? (p.y - g.y) / g.height : 0.5;
        if (fx < 0.34) {
            anchor |= Effect.Left;
        } else if (fx > 0.66) {
            anchor |= Effect.Right;
        }
        if (fy < 0.34) {
            anchor |= Effect.Top;
        } else if (fy > 0.66) {
            anchor |= Effect.Bottom;
        }
        return anchor;
    }

    // How far, and in which direction, a window comes in from the edge it faces.
    offset(window, edge, distance) {
        switch (edge) {
        case Effect.Top:
            return { value1: 0, value2: -distance };
        case Effect.Left:
            return { value1: -distance, value2: 0 };
        case Effect.Right:
            return { value1: distance, value2: 0 };
        default:
            return { value1: 0, value2: distance };
        }
    }

    // Notifications come in from the side of the screen they are on.
    side(window) {
        const g = window.geometry;
        const s = this.screenOf(window);
        return g.x + g.width / 2 >= s.x + s.width / 2 ? Effect.Right : Effect.Left;
    }

    setupForcedRoles(window) {
        window.setData(Effect.WindowForceBlurRole, true);
    }

    cleanupForcedRoles(window) {
        window.setData(Effect.WindowForceBlurRole, null);
    }

    openAnimations(window, kind) {
        switch (kind) {
        case "tooltip":
            return [
                { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutCubic, duration: this.tooltipIn },
                { type: Effect.Scale, from: 0.96, to: 1.0, curve: QEasingCurve.OutCubic, duration: this.tooltipIn,
                  sourceAnchor: this.pointerAnchor(window) }
            ];
        case "notification":
            return [
                { type: Effect.Translation, from: this.offset(window, this.side(window), 56), to: { value1: 0, value2: 0 },
                  curve: QEasingCurve.OutBack, duration: this.notificationIn },
                { type: Effect.Scale, from: 0.96, to: 1.0, curve: QEasingCurve.OutBack, duration: this.notificationIn },
                { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutCubic, duration: this.fadeIn }
            ];
        case "osd":
            return [
                { type: Effect.Scale, from: 0.86, to: 1.0, curve: QEasingCurve.OutBack, duration: this.osdIn },
                { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutCubic, duration: this.fadeIn }
            ];
        case "applet":
            return [
                { type: Effect.Scale, from: 0.88, to: 1.0, curve: QEasingCurve.OutBack, duration: this.appletIn,
                  sourceAnchor: this.edge(window) },
                { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutCubic, duration: this.fadeIn }
            ];
        case "dock": {
            const edge = this.edge(window);
            const size = (edge == Effect.Top || edge == Effect.Bottom) ? window.height : window.width;
            return [
                { type: Effect.Translation, from: this.offset(window, edge, size + 16), to: { value1: 0, value2: 0 },
                  curve: QEasingCurve.OutBack, duration: this.dockIn }
            ];
        }
        default:
            return [
                { type: Effect.Scale, from: 0.9, to: 1.0, curve: QEasingCurve.OutBack, duration: this.menuIn,
                  sourceAnchor: this.pointerAnchor(window) },
                { type: Effect.Opacity, from: 0.0, to: 1.0, curve: QEasingCurve.OutCubic, duration: this.fadeIn }
            ];
        }
    }

    closeAnimations(window, kind) {
        switch (kind) {
        case "tooltip":
            return [{ type: Effect.Opacity, from: 1.0, to: 0.0, curve: QEasingCurve.OutCubic, duration: this.out }];
        case "notification":
            return [
                { type: Effect.Translation, from: { value1: 0, value2: 0 }, to: this.offset(window, this.side(window), 56),
                  curve: QEasingCurve.InCubic, duration: this.notificationOut },
                { type: Effect.Opacity, from: 1.0, to: 0.0, curve: QEasingCurve.InCubic, duration: this.notificationOut }
            ];
        case "osd":
            return [
                { type: Effect.Scale, from: 1.0, to: 0.94, curve: QEasingCurve.OutCubic, duration: this.out },
                { type: Effect.Opacity, from: 1.0, to: 0.0, curve: QEasingCurve.OutCubic, duration: this.out }
            ];
        case "applet":
            return [
                { type: Effect.Scale, from: 1.0, to: 0.94, curve: QEasingCurve.OutCubic, duration: this.out,
                  sourceAnchor: this.edge(window) },
                { type: Effect.Opacity, from: 1.0, to: 0.0, curve: QEasingCurve.OutCubic, duration: this.out }
            ];
        case "dock":
            return [];
        default:
            return [
                { type: Effect.Scale, from: 1.0, to: 0.95, curve: QEasingCurve.OutCubic, duration: this.out,
                  sourceAnchor: this.pointerAnchor(window) },
                { type: Effect.Opacity, from: 1.0, to: 0.0, curve: QEasingCurve.OutCubic, duration: this.out }
            ];
        }
    }

    open(window) {
        if (effects.hasActiveFullScreenEffect || !window.visible) {
            return;
        }
        const kind = this.kind(window);
        if (!kind || !effect.grab(window, Effect.WindowAddedGrabRole)) {
            return;
        }
        if (window.choutesPopupClose) {
            cancel(window.choutesPopupClose);
            delete window.choutesPopupClose;
        }
        if (window.choutesPopupOpen) {
            cancel(window.choutesPopupOpen);
        }
        this.setupForcedRoles(window);
        window.choutesPopupOpen = animate({
            window: window,
            animations: this.openAnimations(window, kind)
        });
    }

    watchDock(window) {
        if (!window.dock || window.choutesWatched) {
            return;
        }
        window.choutesWatched = true;
        // A panel that hides itself is shown again by KWin; it springs back in from its edge.
        window.windowHiddenChanged.connect((w) => {
            if (w.visible) {
                this.open(w);
            }
        });
    }

    slotWindowAdded(window) {
        this.watchDock(window);
        this.open(window);
    }

    slotWindowClosed(window) {
        if (effects.hasActiveFullScreenEffect || !window.visible || window.skipsCloseAnimation) {
            return;
        }
        const kind = this.kind(window);
        if (!kind || kind == "dock" || !effect.grab(window, Effect.WindowClosedGrabRole)) {
            return;
        }
        if (window.choutesPopupOpen) {
            cancel(window.choutesPopupOpen);
            delete window.choutesPopupOpen;
        }
        this.setupForcedRoles(window);
        window.choutesPopupClose = animate({
            window: window,
            animations: this.closeAnimations(window, kind)
        });
    }

    slotWindowDataChanged(window, role) {
        if (role == Effect.WindowAddedGrabRole) {
            if (window.choutesPopupOpen && effect.isGrabbed(window, role)) {
                cancel(window.choutesPopupOpen);
                delete window.choutesPopupOpen;
                this.cleanupForcedRoles(window);
            }
        } else if (role == Effect.WindowClosedGrabRole) {
            if (window.choutesPopupClose && effect.isGrabbed(window, role)) {
                cancel(window.choutesPopupClose);
                delete window.choutesPopupClose;
                this.cleanupForcedRoles(window);
            }
        }
    }
}

new ChoutesPopupsEffect();
