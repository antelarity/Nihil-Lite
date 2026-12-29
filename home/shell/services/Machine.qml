pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import "Widgets.js" as Widgets

Singleton {
    id: root

    property bool shown: false
    property string page: "look"
    // a part of the page to bring into view, for the page to take: "calendars", in appearance.
    property string section: ""
    property string screen: ""

    property string wallpaper: ""
    property string wallpaperSource: Config.defaultWallpaperSource
    property string wallpaperMode: Config.defaultWallpaperMode
    property var wallpapers: []
    property int wallpaperVersion: 0

    property var widgets: Config.widgetDefaults
    // where each widget was put on the desktop, by name, inside the frame: [x, y, "left" or
    // "right", "top" or "bottom"], how far it is from the edges it's nearest to, so it keeps to
    // them on a screen of another size; or, put there before, [x, y] from the top left. one with
    // none goes where there's room.
    property var widgetPlaces: ({})
    // how big each is, by name: how many times its own size, or its width and height for one made
    // to any shape. one not there is as it comes.
    property var widgetSizes: ({})
    // what a widget is told, by name and then by key: whose github contributions, a note's text.
    property var widgetOptions: ({})
    // moving them about: a long press on one, arrange in preferences, nihil-ipc widgets arrange.
    // nothing is kept until it ends with enter; esc puts back what was there when it began.
    property bool arranging: false
    property var arrangedFrom: null
    // while arranging: photos thrown away, whose pictures go once it's kept, and pictures put in,
    // beside the ones they'd take the place of until then.
    property var doomed: []
    property var staged: []
    // those being moved into place once it's kept, shown from where they were until they're there.
    property var moving: []
    property bool keptLast: false
    property bool widgetsRead: false
    // all of it, kept as it is: no rebuild for any.
    readonly property string widgetsFile: stateDir + "/widgets.json"

    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/nihil"

    function show(name: string): void {
        // opened while widgets are arranged, when nothing is kept until that ends: they're kept as
        // they are, as a click away from them does, so what changes here is kept as it's made and
        // esc on the desktop can't take it back.
        if (root.arranging)
            root.stopArranging(true);
        root.screen = Hyprland.focusedMonitor?.name ?? "";
        // "phone", as the page was called before it had devices of every kind.
        root.page = name === "phone" ? "devices" : name !== "" ? name : "look";
        root.shown = true;
    }

    function showCalendars(): void {
        root.section = "calendars";
        root.show("look");
    }

    function hide(): void {
        root.shown = false;
    }

    // written whole, and never as an argument, which anyone on the computer could read in /proc:
    // notes are in it.
    function saveWidgets(): void {
        if (root.arranging || !root.widgetsRead)
            return;
        widgetsKept.setText(JSON.stringify({ on: root.widgets, at: root.widgetPlaces, size: root.widgetSizes, opts: root.widgetOptions }));
    }

    // the widgets there are: one of each kind config has, and photos and notes as many as wanted.
    function known(name: string): bool {
        return Widgets.known(name, Config.widgets);
    }

    function several(name: string): bool {
        return Widgets.several(name);
    }

    function kindOf(name: string): string {
        return Widgets.kindOf(name);
    }

    function setWidget(name: string, on: bool): void {
        const next = root.widgets.filter(widget => widget !== name);
        if (on)
            next.push(name);
        root.widgets = next;
        root.saveWidgets();
    }

    // a widget's own settings, over those it has: texts, numbers, yes or no; null takes one away.
    function setWidgetOptions(name: string, values: var): void {
        const mine = Object.assign({}, root.widgetOptions[name] ?? {}, values);
        for (const key of Object.keys(mine)) {
            if (mine[key] === null)
                delete mine[key];
        }
        root.widgetOptions = Object.assign({}, root.widgetOptions, { [name]: mine });
        root.saveWidgets();
    }

    function setWidgetOption(name: string, key: string, value: var): void {
        root.setWidgetOptions(name, { [key]: value });
    }

    // places: { name: place }, over what's kept.
    function placeWidgets(places: var): void {
        root.widgetPlaces = Object.assign({}, root.widgetPlaces, places);
        root.saveWidgets();
    }

    // the same places said another way, as the desktop works them out from those put there before
    // they kept to edges: nothing moves, so they're written with whatever is kept next.
    function restatePlaces(places: var): void {
        root.widgetPlaces = Object.assign({}, root.widgetPlaces, places);
    }

    // how many times its size, or [width, height]; as it comes, it isn't kept.
    function sizeWidget(name: string, size: var): void {
        const sizes = Object.assign({}, root.widgetSizes);
        if (Array.isArray(size))
            sizes[name] = [Math.round(size[0]), Math.round(size[1])];
        else if (Math.abs(size - 1) < 0.005)
            delete sizes[name];
        else
            sizes[name] = Math.round(size * 1000) / 1000;
        root.widgetSizes = sizes;
        root.saveWidgets();
    }

    // another of a kind there can be several of, where it's put and as big as it's made, or where
    // there's room and as it comes.
    function addWidget(kind: string, at: var, size: var): string {
        const name = Widgets.freeName(kind, root.widgets, root.doomed.concat(Object.keys(root.photoTaken)));
        if (at)
            root.widgetPlaces = Object.assign({}, root.widgetPlaces, { [name]: at });
        if (size)
            root.widgetSizes = Object.assign({}, root.widgetSizes, { [name]: size });
        root.widgets = root.widgets.concat([name]);
        root.saveWidgets();
        return name;
    }

    // dropped on the cross: a photo or a note goes for good, with its picture or its text; any
    // other is turned off, keeping its place for when it's back.
    function removeWidget(name: string): void {
        if (!root.several(name)) {
            root.setWidget(name, false);
            return;
        }
        const places = Object.assign({}, root.widgetPlaces), sizes = Object.assign({}, root.widgetSizes);
        const options = Object.assign({}, root.widgetOptions), taken = Object.assign({}, root.photoTaken);
        delete places[name];
        delete sizes[name];
        delete options[name];
        delete taken[name];
        root.widgets = root.widgets.filter(widget => widget !== name);
        root.widgetPlaces = places;
        root.widgetSizes = sizes;
        root.widgetOptions = options;
        root.photoTaken = taken;
        root.saveWidgets();
        if (root.kindOf(name) !== "photo")
            return;
        if (root.arranging)
            root.doomed = root.doomed.concat([name]);
        else
            root.dropFiles([name, name + ".staged"], []);
    }

    // files in the state folder, by name: some go, and some put in while arranging take their places.
    function dropFiles(gone: var, moved: var): void {
        if (gone.length === 0 && moved.length === 0)
            return;
        if (filing.running) {
            filing.queue = filing.queue.concat([[gone, moved]]);
            return;
        }
        root.moving = moved;
        filing.command = [Config.cmd.sh, "-c", 'dir=$1; shift; while [ "$1" != -- ]; do rm -f -- "$dir/$1"; shift; done; shift; '
                          + 'for name in "$@"; do mv -f -- "$dir/$name.staged" "$dir/$name"; done', "sh", root.stateDir].concat(gone, ["--"], moved);
        filing.running = true;
    }

    Process {
        id: filing

        property var queue: []

        // read again from where they now are.
        onExited: {
            const taken = Object.assign({}, root.photoTaken);
            for (const name of root.moving)
                taken[name] = (taken[name] ?? 0) + 1;
            root.photoTaken = taken;
            root.moving = [];
            const next = filing.queue[0];
            filing.queue = filing.queue.slice(1);
            if (next !== undefined)
                root.dropFiles(next[0], next[1]);
        }
    }

    function arrangeWidgets(): void {
        root.hide();
        if (root.arranging)
            return;
        root.arrangedFrom = { on: root.widgets.slice(), at: Object.assign({}, root.widgetPlaces), size: Object.assign({}, root.widgetSizes),
                              opts: Object.assign({}, root.widgetOptions), taken: Object.assign({}, root.photoTaken) };
        root.doomed = [];
        root.staged = [];
        root.arranging = true;
    }

    // enter keeps what's there, esc puts back what was.
    function stopArranging(keep: bool): void {
        if (!root.arranging)
            return;
        const from = root.arrangedFrom;
        const files = Widgets.settle(keep, root.widgets, root.doomed, root.staged);
        if (!keep) {
            root.widgets = from.on;
            root.widgetPlaces = from.at;
            root.widgetSizes = from.size;
            root.widgetOptions = from.opts;
            root.photoTaken = from.taken;
        }
        root.arranging = false;
        root.keptLast = keep;
        root.arrangedFrom = null;
        root.doomed = [];
        root.staged = [];
        root.dropFiles(files.remove, files.move);
        if (keep)
            root.saveWidgets();
    }

    // photos, each with its picture: a copy, so it stays when the one it came from goes, named as
    // its widget. the name says nothing of what it is; the picture itself does. each one put in
    // counts, so the widget reads the file again; 0 is none yet.
    readonly property var photos: Widgets.instances(root.widgets, "photo")
    readonly property var notes: Widgets.instances(root.widgets, "note")
    property var photoTaken: ({})

    function photoFile(name: string): string {
        return root.stateDir + "/" + name;
    }

    function photoUrl(name: string): string {
        const taken = root.photoTaken[name] ?? 0;
        const file = root.photoFile(name) + (root.staged.indexOf(name) >= 0 || root.moving.indexOf(name) >= 0 ? ".staged" : "");
        return taken > 0 ? "file://" + file.split("/").map(encodeURIComponent).join("/") + "?" + taken : "";
    }

    // qt reads png, jpeg, gif and bmp by itself; a webp one goes in as png. only a file, of 50 mb
    // at most, by what a link points at: a link to /dev/zero or a pipe would never end, filling the
    // disk meanwhile. the copy stops there too, even if the file grew since it was looked at.
    readonly property string photoScript: 'max=52428800; install -d -m 700 "$(dirname "$2")" && '
        + '[ -f "$1" ] && [ "$(stat -Lc %s -- "$1")" -le $max ] && '
        + 'if [ "$(head -c 12 -- "$1" | tail -c 4)" = WEBP ]; then '
        + '"$3" -v error -y -f webp_pipe -i "file:$1" -frames:v 1 -c:v png -f image2pipe "file:$2.new"; '
        + 'else head -c $max -- "$1" > "$2.new"; fi && mv -f -- "$2.new" "$2"'

    // from a widget, where it shows at once; dropped on the desktop, a new one where it fell, at
    // `at`; or from files' open with, which says it's done: the first one on with none, else a new one.
    function setPhoto(path: string, told: bool, name: string, at: var): void {
        if (!path.startsWith("/")) {
            root.notify(Lang.widgetPhotoFailed, "");
            return;
        }
        if (photoCopy.running) {
            photoCopy.waiting = photoCopy.waiting.concat([[path, told, name, at]]);
            return;
        }
        const empty = root.photos.find(photo => (root.photoTaken[photo] ?? 0) === 0 && root.staged.indexOf(photo) < 0);
        const into = root.known(name) && root.kindOf(name) === "photo" ? name
            : at === null && empty !== undefined ? empty
            : Widgets.freeName("photo", root.widgets, root.doomed.concat(Object.keys(root.photoTaken)));
        photoCopy.path = path;
        photoCopy.told = told;
        photoCopy.into = into;
        photoCopy.at = at;
        photoCopy.staging = root.arranging;
        photoCopy.command = [Config.cmd.sh, "-c", root.photoScript, "sh", path, root.photoFile(into) + (root.arranging ? ".staged" : ""), Config.cmd.ffmpeg];
        photoCopy.running = true;
    }

    Process {
        id: photoCopy

        property string path: ""
        property bool told: false
        property string into: ""
        property var at: null
        property bool staging: false
        property var waiting: []

        onExited: code => {
            if (code !== 0) {
                root.notify(Lang.widgetPhotoFailed, "");
            } else if (photoCopy.staging && !root.arranging) {
                // arranging ended while it was copied: put back, it goes; kept, it goes in again
                // as one put in now.
                root.dropFiles([photoCopy.into + ".staged"], []);
                if (root.keptLast)
                    root.setPhoto(photoCopy.path, photoCopy.told, photoCopy.into, photoCopy.at);
            } else {
                if (photoCopy.staging && root.staged.indexOf(photoCopy.into) < 0)
                    root.staged = root.staged.concat([photoCopy.into]);
                root.photoTaken = Object.assign({}, root.photoTaken, { [photoCopy.into]: (root.photoTaken[photoCopy.into] ?? 0) + 1 });
                if (photoCopy.at !== null)
                    root.widgetPlaces = Object.assign({}, root.widgetPlaces, { [photoCopy.into]: photoCopy.at });
                if (root.widgets.indexOf(photoCopy.into) < 0)
                    root.setWidget(photoCopy.into, true);
                else if (photoCopy.at !== null)
                    root.saveWidgets();
                if (photoCopy.told)
                    root.notify(Lang.widgetPhotoSet, "");
            }
            const next = photoCopy.waiting[0];
            photoCopy.waiting = photoCopy.waiting.slice(1);
            if (next !== undefined)
                root.setPhoto(next[0], next[1], next[2], next[3]);
        }
    }

    // the pictures there are, by the names of their widgets. the folder is the user's alone, as
    // notes and pictures are in it: made so, or made so again if it was anyone's to read.
    Process {
        command: [Config.cmd.sh, "-c", 'install -d -m 700 "$0" && cd "$0" || exit 0; for name in photo photo-*; do '
                  + 'case "$name" in *[!a-z0-9-]*) continue ;; esac; [ -s "$name" ] && echo "$name"; done; true', root.stateDir]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const taken = Object.assign({}, root.photoTaken);
                for (const name of text.split("\n")) {
                    if (root.kindOf(name) === "photo" && (taken[name] ?? 0) === 0)
                        taken[name] = 1;
                }
                root.photoTaken = taken;
            }
        }
    }

    function startWallpaperAction(args: var): void {
        wallpaperAction.command = [Config.cmd.wallpaper].concat(args);
        wallpaperAction.running = true;
    }

    function queueWallpaper(args: var): void {
        const replaceLast = args[0] === "set" && wallpaperAction.queue.length > 0
            && wallpaperAction.queue[wallpaperAction.queue.length - 1][0] === "set";
        if (replaceLast)
            wallpaperAction.queue[wallpaperAction.queue.length - 1] = args;
        else
            wallpaperAction.queue = wallpaperAction.queue.concat([args]);
        if (!wallpaperAction.running) {
            const next = wallpaperAction.queue[0];
            wallpaperAction.queue = wallpaperAction.queue.slice(1);
            startWallpaperAction(next);
        }
    }

    function refreshWallpaper(): void {
        if (wallpaperStatus.running) {
            wallpaperStatus.pending = true;
            return;
        }
        wallpaperStatus.running = true;
    }

    function refreshWallpaperList(): void {
        if (wallpaperList.running) {
            wallpaperList.pending = true;
            return;
        }
        wallpaperList.running = true;
    }

    function refreshWallpaperPreviews(): void {
        if (root.wallpaperSource !== "custom")
            return;
        if (wallpaperPreviews.running) {
            wallpaperPreviews.pending = true;
            return;
        }
        wallpaperPreviews.running = true;
    }

    function liveWallpaper(name: string): void {
        if (name === "")
            return;
        root.wallpaper = name;
        queueWallpaper(["set", name]);
    }

    function setWallpaper(name: string): void {
        liveWallpaper(name);
    }

    function setWallpaperSource(source: string): void {
        if (source === root.wallpaperSource)
            return;
        root.wallpaperSource = source;
        root.wallpaper = "";
        root.wallpapers = [];
        queueWallpaper(["source", source]);
    }

    function setWallpaperMode(mode: string): void {
        if (mode === root.wallpaperMode)
            return;
        root.wallpaperMode = mode;
        queueWallpaper(["mode", mode]);
    }

    function cycleWallpaperMode(delta: int): void {
        const modes = ["dots", "ascii", "image"];
        const index = modes.indexOf(root.wallpaperMode);
        root.setWallpaperMode(modes[(index + delta + modes.length) % modes.length]);
    }

    function previewUrl(name: string, output: string): string {
        const target = output !== "" ? output : Config.primaryOutput;
        if (name === "")
            return "file://" + Config.wallpaperDir + "/fallback/" + encodeURIComponent(target) + ".png";
        if (root.wallpaperSource === "asciispace")
            return "file://" + Config.wallpaperDir + "/" + encodeURIComponent(name) + "/" + encodeURIComponent(target) + ".png";
        return "file://" + Config.wallpaperCacheDir + "/custom/" + encodeURIComponent(root.wallpaperMode)
            + "/" + encodeURIComponent(name) + "/" + encodeURIComponent(target) + ".png?v=" + root.wallpaperVersion;
    }

    function wallpaperName(name: string): string {
        const plain = root.wallpaperSource === "asciispace" ? name : name.replace(/\.[^.]+$/, "");
        return Case.sentence(plain.replace(/[-_]/g, " "));
    }

    function wallpaperModeName(mode: string): string {
        return mode === "dots" ? Lang.cfgModeDots : mode === "ascii" ? Lang.cfgModeAscii : Lang.cfgModeImage;
    }

    function notify(title: string, body: string): void {
        Quickshell.execDetached([Config.cmd.notifySend, "-a", "NIHIL", "--", title, body]);
    }

    FileView {
        id: widgetsKept
        path: root.widgetsFile
        printErrors: false
        // read once: what's written after is what it already has.
        onLoaded: {
            if (root.widgetsRead)
                return;
            const kept = Widgets.read(text(), Config.widgets);
            if (kept !== null) {
                if (kept.on !== null)
                    root.widgets = kept.on;
                root.widgetPlaces = kept.at;
                root.widgetSizes = kept.size;
                root.widgetOptions = kept.opts;
            }
            root.widgetsRead = true;
        }
        onLoadFailed: root.widgetsRead = true
    }

    Process {
        id: wallpaperStatus

        property bool pending: false

        command: [Config.cmd.wallpaper, "status"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const status = JSON.parse(text);
                    root.wallpaperSource = status.source ?? Config.defaultWallpaperSource;
                    root.wallpaperMode = status.mode ?? Config.defaultWallpaperMode;
                    root.wallpaper = status.name ?? "";
                } catch (error) {
                    console.warn("nihil: wallpaper status:", error);
                }
                root.wallpaperVersion += 1;
                root.refreshWallpaperList();
                root.refreshWallpaperPreviews();
            }
        }
        onExited: {
            if (wallpaperStatus.pending) {
                wallpaperStatus.pending = false;
                wallpaperStatus.running = true;
            }
        }
    }

    Process {
        id: wallpaperList

        property bool pending: false

        command: [Config.cmd.wallpaper, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.wallpapers = text.split("\n").filter(name => name !== "");
                root.refreshWallpaperPreviews();
            }
        }
        onExited: {
            if (wallpaperList.pending) {
                wallpaperList.pending = false;
                wallpaperList.running = true;
            }
        }
    }

    Process {
        id: wallpaperPreviews

        property bool pending: false

        command: [Config.cmd.wallpaper, "previews"]
        onExited: {
            root.wallpaperVersion += 1;
            if (wallpaperPreviews.pending) {
                wallpaperPreviews.pending = false;
                wallpaperPreviews.running = true;
            }
        }
    }

    Process {
        id: wallpaperAction

        property var queue: []

        command: [Config.cmd.wallpaper]
        onExited: code => {
            if (code !== 0)
                console.warn("nihil: wallpaper command failed:", wallpaperAction.command.join(" "));
            root.refreshWallpaper();
            const next = wallpaperAction.queue[0];
            wallpaperAction.queue = wallpaperAction.queue.slice(1);
            if (next !== undefined)
                root.startWallpaperAction(next);
        }
    }

    readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") ?? ""

    IpcHandler {
        target: "widgets"

        function arrange(): void { root.arrangeWidgets(); }
        function done(): void { root.stopArranging(true); }
        function cancel(): void { root.stopArranging(false); }
        function list(): string { return JSON.stringify({ on: root.widgets, at: root.widgetPlaces, size: root.widgetSizes }); }
        // a whole path, from /, as files' open with gives it.
        function photo(path: string): void { root.setPhoto(path, true, "", null); }
    }

    IpcHandler {
        target: "settings"

        function open(): void { root.show(""); }
        function page(name: string): void { root.show(name); }
        function toggle(): void { if (root.shown) root.hide(); else root.show(""); }
        function close(): void { root.hide(); }
        function wallpapers(): void { Drawers.toggle("wallpapers", ""); }
    }
}
