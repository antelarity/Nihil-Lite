pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root

    property real value: 0
    property bool available: false
    property bool software: false

    function refresh(): void {
        if (!reader.running)
            reader.running = true;
    }

    function readSoftware(): void {
        if (!softwareReader.running && !reader.running)
            softwareReader.running = true;
    }

    function set(v: real): void {
        const level = Math.max(0.01, Math.min(1, v));
        value = level;
        if (software) {
            Quickshell.execDetached([
                "${pkgs.systemd}/bin/busctl",
                "--user", "set-property",
                "rs.wl-gammarelay", "/", "rs.wl.gammarelay",
                "Brightness", "d", level.toFixed(4)
            ]);
        } else {
            const percent = Math.round(level * 100);
            Quickshell.execDetached([Config.cmd.brightnessctl, "-c", "backlight", "set", percent + "%"]);
        }
    }

    // Backlights alone: with none, brightnessctl takes a keyboard LED, Caps Lock's or Num Lock's,
    // and the row would move it. A line each, as there may be more than one: the first is shown.
    Process {
        id: reader
        command: [Config.cmd.brightnessctl, "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\n")[0].split(",");
                if (f.length >= 5 && parseInt(f[4]) > 0) {
                    root.software = false;
                    root.available = true;
                    root.value = parseInt(f[2]) / parseInt(f[4]);
                    retry.stop();
                } else {
                    root.readSoftware();
                }
            }
        }
        onExited: code => {
            if (code !== 0)
                root.readSoftware();
        }
    }

    // Monitors without a backlight use wl-gammarelay's gamma ramp.
    Process {
        id: softwareReader
        command: [
            "${pkgs.systemd}/bin/busctl",
            "--user", "get-property",
            "rs.wl-gammarelay", "/", "rs.wl-gammarelay",
            "Brightness"
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                const level = parseFloat(text.trim().split(/\s+/).pop());
                if (Number.isFinite(level)) {
                    root.software = true;
                    root.available = true;
                    root.value = Math.max(0.01, Math.min(1, level));
                    retry.stop();
                } else {
                    root.available = false;
                    retry.restart();
                }
            }
        }
        onExited: code => {
            if (code !== 0 && !root.available)
                retry.restart();
        }
    }

    Timer {
        id: retry
        interval: 1200
        repeat: true
        onTriggered: if (!root.available) root.readSoftware()
    }

    Component.onCompleted: root.refresh()
}
