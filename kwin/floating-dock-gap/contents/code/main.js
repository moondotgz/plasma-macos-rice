/*
 * Floating Dock Gap - KWin script for Plasma 6 (Wayland)
 *
 * Shortens maximized windows from the bottom, on the dock's monitor only, so
 * that they do not touch a floating bottom dock.
 *
 * Safety rules:
 *  - Only frameGeometry is written. The one exception is a window that lost
 *    half of its maximize state because of that, see lostVertical().
 *  - Geometry is written from a timer, never from inside a KWin signal.
 *  - A window is only touched while it has the exact geometry KWin gives a
 *    maximized window, or the one this script gave it.
 *  - Non-finite numbers are never written.
 *  - Writes are rate limited per window, in case a client refuses the size.
 */

const MAXIMIZE_HORIZONTAL = 2;
const MAXIMIZE_FULL = 3;
const MAX_GAP = 200;
const RATE_WINDOW_MS = 2000;
const RATE_MAX_WRITES = 6;
const COOLDOWN_MS = 10000;

const clearanceSetting = Number(readConfig("clearance", 4));
const clearance = Number.isFinite(clearanceSetting)
    ? Math.min(50, Math.max(1, clearanceSetting))
    : 4;

const tracked = new Map(); // window id -> state
const pending = new Set(); // window ids waiting for the timer

const timer = new QTimer();
timer.singleShot = true;
timer.interval = 0;
timer.timeout.connect(flush);

function idOf(win) {
    return String(win.internalId);
}

function isValidRect(r) {
    return !!r && [r.x, r.y, r.width, r.height].every(Number.isFinite)
        && r.width > 0 && r.height > 0;
}

function sameRect(a, b) {
    return Math.abs(a.x - b.x) < 1 && Math.abs(a.y - b.y) < 1
        && Math.abs(a.width - b.width) < 1 && Math.abs(a.height - b.height) < 1;
}

function isBottomDock(win) {
    if (!win.dock || win.deleted || !win.output || String(win.resourceClass) !== "plasmashell") {
        return false;
    }
    const g = win.frameGeometry;
    const screen = workspace.clientArea(KWin.ScreenArea, win);
    return isValidRect(g) && isValidRect(screen)
        && g.width > g.height
        && g.y > screen.y + screen.height / 2
        && Math.abs(g.y + g.height - (screen.y + screen.height)) < 2;
}

function findDock(output) {
    return workspace.windowList().find(
        (w) => isBottomDock(w) && w.output.name === output.name);
}

// Returns the wanted geometry, or null if no gap applies.
function targetFor(win, base) {
    const dock = findDock(win.output);
    if (!dock) {
        return null;
    }
    const baseBottom = base.y + base.height;
    const dockTop = dock.frameGeometry.y;
    // A floating dock's surface is taller than the space it reserves. If it is
    // not, the dock is not floating and there is nothing to protect.
    if (dockTop >= baseBottom) {
        return null;
    }
    const gap = Math.ceil(baseBottom - dockTop + clearance);
    if (gap > MAX_GAP || gap > base.height / 4) {
        return null;
    }
    const target = { x: base.x, y: base.y, width: base.width, height: base.height - gap };
    return isValidRect(target) ? target : null;
}

// A window can lose only the vertical half of its maximize state (seen with
// Steam). KWin then keeps the shortened height but moves the window down by the
// gap, so it reaches into the dock, which stops floating. Recognised by having
// exactly the width and height this script gives; any other height is left alone.
function lostVertical(win, state) {
    if (win.maximizeMode !== MAXIMIZE_HORIZONTAL || state.requestedMode !== MAXIMIZE_HORIZONTAL) {
        return false;
    }
    const current = win.frameGeometry;
    const base = workspace.clientArea(KWin.MaximizeArea, win);
    if (!isValidRect(current) || !isValidRect(base)) {
        return false;
    }
    const target = targetFor(win, base);
    return !!target && sameRect(current, { x: target.x, y: current.y, width: target.width, height: target.height });
}

function mayWrite(state) {
    const now = Date.now();
    if (now < state.blockedUntil) {
        return false;
    }
    state.writes = state.writes.filter((t) => now - t < RATE_WINDOW_MS);
    if (state.writes.length >= RATE_MAX_WRITES) {
        state.blockedUntil = now + COOLDOWN_MS;
        state.writes = [];
        return false;
    }
    state.writes.push(now);
    return true;
}

function apply(state) {
    const win = state.win;
    if (win.deleted || !win.output || win.fullScreen || win.minimized || win.move || win.resize) {
        return;
    }
    if (lostVertical(win, state)) {
        if (mayWrite(state)) {
            win.setMaximize(true, true); // its signals bring it back here for the gap
        }
        return;
    }
    // requestedMode differs from maximizeMode while the client has not yet
    // acknowledged a maximize or restore.
    if (win.maximizeMode !== MAXIMIZE_FULL || state.requestedMode !== MAXIMIZE_FULL) {
        return;
    }
    const current = win.frameGeometry;
    const base = workspace.clientArea(KWin.MaximizeArea, win);
    if (!isValidRect(current) || !isValidRect(base)) {
        return;
    }
    const isOurs = state.target !== null && sameRect(current, state.target);
    if (!isOurs && !sameRect(current, base)) {
        return;
    }
    const target = targetFor(win, base);
    if (!target || sameRect(current, target) || !mayWrite(state)) {
        return;
    }
    state.target = target;
    win.frameGeometry = target;
}

function flush() {
    const ids = Array.from(pending);
    pending.clear();
    for (const id of ids) {
        const state = tracked.get(id);
        if (state) {
            apply(state);
        }
    }
}

function schedule(id) {
    pending.add(id);
    if (!timer.active) {
        timer.start();
    }
}

function scheduleAll() {
    for (const id of tracked.keys()) {
        schedule(id);
    }
}

function track(win) {
    if (!win) {
        return;
    }
    if (win.dock) {
        win.frameGeometryChanged.connect(scheduleAll);
        scheduleAll();
        return;
    }
    const id = idOf(win);
    if (!win.normalWindow || tracked.has(id)) {
        return;
    }
    const state = {
        win: win,
        requestedMode: win.maximizeMode,
        target: null,
        writes: [],
        blockedUntil: 0
    };
    tracked.set(id, state);

    win.maximizedAboutToChange.connect((mode) => {
        state.requestedMode = mode;
    });
    win.maximizedChanged.connect(() => {
        state.requestedMode = win.maximizeMode;
        schedule(id);
    });
    win.frameGeometryChanged.connect(() => {
        if (win.maximizeMode === MAXIMIZE_FULL || win.maximizeMode === MAXIMIZE_HORIZONTAL) {
            schedule(id);
        }
    });
    win.fullScreenChanged.connect(() => schedule(id));
    win.minimizedChanged.connect(() => schedule(id));
    schedule(id);
}

function untrack(win) {
    if (win) {
        const id = idOf(win);
        tracked.delete(id);
        pending.delete(id);
    }
}

workspace.windowAdded.connect(track);
workspace.windowRemoved.connect(untrack);
workspace.windowList().forEach(track);
