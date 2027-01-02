# ascii.nix by antelarity

{ config, lib, pkgs, ... }:
let
    ascii = import ../theme/ascii.nix { inherit lib; };
    cfg = config.nihil.ascii;
in
{
    options.nihil.ascii =
    {
        enable = lib.mkEnableOption "asciispace animated wallpaper scenes";

        scenes = lib.mkOption
        {
            type = lib.types.listOf (lib.types.enum ascii.names);
            default = ascii.names;
            description = "Built-in asciispace scenes offered as wallpapers.";
        };

        scale = lib.mkOption
        {
            type = lib.types.number;
            default = 1;
            example = 0.8;
            description = "Scale multiplier for built-in scene sizes: 1 is the default size, 0.8 is 80%.";
        };

        settings = lib.mkOption
        {
            type = lib.types.attrsOf (lib.types.attrsOf lib.types.anything);
            default = { };
            example = { moth = { speed = 90; fps = 20; }; };
            description = "Per-scene overrides for the asciispace scene fields.";
        };

        sceneLines = lib.mkOption
        {
            type = lib.types.attrsOf lib.types.str;
            readOnly = true;
            description = "Encoded asciispace scene line for each enabled scene.";
        };

        imageScene = lib.mkOption
        {
            type = lib.types.str;
            readOnly = true;
            description = "Encoded asciispace scene line for custom image wallpapers.";
        };

        package = lib.mkOption
        {
            type = lib.types.package;
            readOnly = true;
            description = "The asciispace engine.";
        };
    };

    config.nihil.ascii.sceneLines = lib.genAttrs cfg.scenes
        (name: ascii.encode name (cfg.settings.${name} or { }) cfg.scale);
    config.nihil.ascii.imageScene = ascii.encode "image" { } 1;
    config.nihil.ascii.package = import ../pkgs/asciispace.nix { inherit pkgs; };
}
