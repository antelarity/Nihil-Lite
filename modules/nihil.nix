# nihil.nix by poligle

{ config, lib, pkgs, ... }:
let
    cfg = config.nihil;
    firstWord = text: lib.head (lib.splitString " " text);

    outputType = lib.types.submodule
    {
        options =
        {
            width = lib.mkOption
            {
                type = lib.types.ints.positive;
                description = "Width in pixels of its mode, after rotation (not divided by the scale).";
            };
            height = lib.mkOption
            {
                type = lib.types.ints.positive;
                description = "Height in pixels of its mode, after rotation (not divided by the scale).";
            };
            bar = lib.mkOption
            {
                type = lib.types.bool;
                default = true;
                description = "Whether the frame widens into the bar on this output.";
            };
            pitch = lib.mkOption
            {
                type = lib.types.ints.positive;
                default = 9;
                description = "Distance between wallpaper dots in px.";
            };
            mode = lib.mkOption
            {
                type = lib.types.str;
                default = "preferred";
                description = "Hyprland's mode for it: preferred, or one like 2560x1440@144.";
            };
            position = lib.mkOption
            {
                type = lib.types.str;
                default = "auto";
                description = "Where it sits among the others: auto, or a position like 2560x0.";
            };
            scale = lib.mkOption
            {
                type = lib.types.number;
                default = 1;
                description = "Hyprland's scale for it.";
            };
            transform = lib.mkOption
            {
                type = lib.types.ints.between 0 7;
                default = 0;
                description = "Rotation: 0 none, 1 90 degrees, 2 180 degrees, 3 270 degrees; 4 to 7 the same, flipped.";
            };
        };
    };
in
{
    imports =
    [
        ./nilo.nix
        ./ascii.nix
        (lib.mkRemovedOptionModule [ "nihil" "soundPack" ] "NIHIL has one pack of sounds, sounds/nihil.")
    ];

    options.nihil =
    {
        flake = lib.mkOption
        {
            type = lib.types.str;
            default = "/etc/nixos";
            description = "Where the machine's flake is.";
        };

        user =
        {
            name = lib.mkOption
            {
                type = lib.types.strMatching "[a-z_][a-z0-9_-]*";
                default = "nihil";
                description = "The account of the person using this machine.";
            };

            fullName = lib.mkOption
            {
                type = lib.types.str;
                default = "";
                description = "Their name, as the greeter and the welcome say it.";
            };

            greeting = lib.mkOption
            {
                type = lib.types.str;
                default = if config.nihil.user.fullName != "" then firstWord config.nihil.user.fullName else "";
                description = "The name the greeter uses (the first word of fullName).";
            };
        };

        fingerprint = lib.mkOption
        {
            type = lib.types.bool;
            default = false;
            description = "Fingerprint reader for sudo, polkit and the greeter (fprintd).";
        };

        tokens = lib.mkOption
        {
            type = lib.types.attrs;
            default = import ../theme/nihil.nix;
            readOnly = true;
            description = "NIHIL design tokens (theme/nihil.nix).";
        };

        outputs = lib.mkOption
        {
            type = lib.types.attrsOf outputType;
            default = { };
            description = "Outputs of this host, keyed by connector name.";
        };

        primaryOutput = lib.mkOption
        {
            type = lib.types.str;
            description = "Output for the desktop widgets and the lock/login backgrounds.";
        };

        wallpaperSource = lib.mkOption
        {
            type = lib.types.enum [ "asciispace" "custom" ];
            default = "asciispace";
            description = "Default wallpaper source: built-in asciispace scenes or images from ~/Images/Wallpapers.";
        };

        wallpaperMode = lib.mkOption
        {
            type = lib.types.enum [ "dots" "ascii" "image" ];
            default = "dots";
            description = "Default render mode for custom wallpapers.";
        };

        wallpaper = lib.mkOption
        {
            type = lib.types.str;
            default = "rift";
            description = "Default asciispace scene name.";
        };

        wallpaperSubdir = lib.mkOption
        {
            type = lib.types.str;
            readOnly = true;
            description = "Directory under nihil.wallpapers holding the default wallpaper's renders.";
        };

        wallpaperDir = lib.mkOption
        {
            type = lib.types.str;
            readOnly = true;
            description = "Store directory of the default wallpaper's renders.";
        };

        language = lib.mkOption
        {
            type = lib.types.enum [ "es" "en" ];
            default = "en";
            description = "Language of the shell, the lock screen, the greeter, the boot and the notices scripts send (theme/i18n.nix); the commands answer in English.";
        };

        strings = lib.mkOption
        {
            type = lib.types.attrsOf lib.types.str;
            default = (import ../theme/i18n.nix).${cfg.language};
            defaultText = lib.literalExpression "(import ../theme/i18n.nix).\${config.nihil.language}";
            readOnly = true;
            description = "Strings of the selected language.";
        };

        clipboard = lib.mkOption
        {
            type = lib.types.ints.between 0 100;
            default = 8;
            description = ''
                How many copies the clipboard history keeps, text and pictures
                (home/clipboard.nix; SUPER + V held down brings it out); 0 turns
                it off, and SUPER + V only pastes.
            '';
        };

        trayHidden = lib.mkOption
        {
            type = lib.types.listOf lib.types.str;
            default = [ "nm-applet" "blueman" ];
            example = [ "nm-applet" "blueman" "steam" ];
            description = ''
                Tray items the bar leaves out, matched case-insensitively against
                part of each item's id or title. The Wi-Fi and Bluetooth applets
                are hidden because the bar has its own icons for both; they keep
                running for password and pairing prompts.
            '';
        };

        sounds = lib.mkOption
        {
            type = lib.types.attrsOf lib.types.path;
            readOnly = true;
            description = "Sound file for each interface event (sounds/nihil).";
        };

        wallpapers = lib.mkOption
        {
            type = lib.types.package;
            readOnly = true;
            description = "Rendered asciispace scenes and the fallback image for every output.";
        };

        fonts = lib.mkOption
        {
            type = lib.types.package;
            readOnly = true;
            description = "NIHIL font families.";
        };
    };

    config =
    {
        assertions =
        [
            {
                assertion = cfg.outputs ? ${cfg.primaryOutput};
                message = "nihil.primaryOutput must be one of nihil.outputs.";
            }
            {
                assertion = cfg.wallpaperSource != "asciispace"
                    || (cfg.ascii.enable && builtins.elem cfg.wallpaper cfg.wallpapers.names);
                message = "nihil.wallpaper must be one of the asciispace scenes and nihil.ascii.enable must be true: ${lib.concatStringsSep ", " cfg.wallpapers.names}.";
            }
            {
                assertion = let languages = builtins.attrValues (import ../theme/i18n.nix); in
                    lib.all (strings: builtins.attrNames strings == builtins.attrNames (lib.head languages)) languages;
                message = "theme/i18n.nix: every language needs the same keys.";
            }
        ];

        # The lock screen's date is in the language's own locale, which the machine's may not be.
        i18n.extraLocales = lib.optional (cfg.strings.lockLocale != "C.UTF-8") "${cfg.strings.lockLocale}/UTF-8";

        nihil.wallpapers = import ../theme/wallpapers.nix
        {
            inherit pkgs lib;
            outputs = cfg.outputs;
            ascii = lib.optionalAttrs cfg.ascii.enable
            {
                sceneNames = cfg.ascii.scenes;
                inherit (cfg.ascii) sceneLines package;
            };
        };
        nihil.wallpaperSubdir = if cfg.wallpaperSource == "asciispace" && cfg.ascii.enable
            && builtins.elem cfg.wallpaper cfg.wallpapers.names
            then cfg.wallpaper
            else "fallback";
        nihil.wallpaperDir = "${cfg.wallpapers}/${cfg.wallpaperSubdir}";
        nihil.fonts = import ../theme/fonts.nix { inherit pkgs; };

        nihil.sounds = lib.genAttrs [ "switch" "open" "close" "special" "fullscreen" "lock" "power" "menu" "notify" "critical" "volume" "charge" ]
            (event: ../sounds/nihil + "/${event}.ogg");

        fonts.packages = [ cfg.fonts ];

        services.upower.enable = lib.mkDefault true;
    };
}
