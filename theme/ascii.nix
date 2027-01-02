{ lib }:
let
  shapeIds = {
    rift = 1;
    moth = 2;
    star = 3;
    quill = 4;
    moon = 5;
    thorn = 6;
    image = 7;
    luna = 8;
    saturn = 9;
    jelly = 10;
    bloom = 11;
    tide = 13;
    abyss = 14;
    eclipse = 16;
    galaxy = 17;
    aurora = 21;
    sakura = 22;
    manta = 23;
    eye = 24;
    peaks = 25;
    jupiter = 26;
    whirlpool = 27;
    nursery = 28;
    comet = 29;
    binary = 30;
    helix = 31;
    sombrero = 32;
    pulsar = 33;
    sun = 34;
  };

  inks = [ "#FFDEE6" "#DBF5FF" "#D6FFDB" "#F8E6FF" "#FFF1C7" "#F4F7FF" ];
  glows = [ "#86182C" "#226AD2" "#19AA66" "#8136DC" "#DE530C" "#7181A0" ];
  tints = [ "#F4F7FF" "#FFAACA" "#F5EDBD" "#FF9834" ];

  frost = {
    color = 6;
    size = 94;
    season = 1;
    shimmer = true;
    snow = 44;
    speed = 80;
    fps = 15;
    bg = "#020308";
    detail = 3;
    glowLevel = 100;
    invert = false;
    motion = false;
  };

  jupiter = {
    color = 5;
    size = 100;
    season = 1;
    detail = 2;
    shimmer = false;
    snow = 0;
    speed = 100;
    fps = 24;
    bg = "#05070F";
    ink = "#FEDEA5";
    glow = "#A15549";
    motion = true;
    motionSpeed = 100;
    glowLevel = 100;
    invert = false;
  };

  space = {
    color = 1;
    size = 100;
    season = 1;
    detail = 2;
    shimmer = false;
    snow = 0;
    speed = 100;
    fps = 24;
    glowLevel = 100;
    invert = false;
    motion = true;
    motionSpeed = 100;
  };

  control = key: {
    inherit key;
    min = 0;
    max = 200;
    default = 100;
  };
  planets = {
    key = "planets";
    min = 1;
    max = 4;
    default = 4;
  };

  models = {
    whirlpool = {
      bg = "#030711";
      ink = "#C0EFFF";
      glow = "#4169CF";
      accent = "#FFDB9C";
      controls = [ (control "arms") (control "companion") (control "spiralTilt") ];
    };
    nursery = {
      bg = "#080712";
      ink = "#FFCB98";
      glow = "#B85A43";
      accent = "#CFEEFF";
      controls = [ planets (control "diskDensity") (control "diskTilt") ];
    };
    comet = {
      bg = "#020910";
      ink = "#83DCFF";
      glow = "#1183AC";
      accent = "#FFDFA7";
      controls = [ (control "dustTail") (control "ionTail") (control "nucleus") ];
    };
    binary = {
      bg = "#080410";
      ink = "#ADEDFF";
      glow = "#3159E8";
      accent = "#FF7846";
      controls = [ (control "separation") (control "binaryTilt") (control "gasStream") ];
    };
    helix = {
      bg = "#050811";
      ink = "#7FFFE2";
      glow = "#009DA9";
      accent = "#FF7D54";
      controls = [ (control "shellWidth") (control "coreGlow") (control "filaments") ];
    };
    sombrero = {
      bg = "#060610";
      ink = "#97AFFF";
      glow = "#684887";
      accent = "#FFDC99";
      controls = [ (control "galaxyTilt") (control "dustLane") (control "coreLight") ];
    };
    pulsar = {
      bg = "#030411";
      ink = "#ACFFFF";
      glow = "#2479FF";
      accent = "#CE7CFF";
      controls = [ (control "axisTilt") (control "beamWidth") (control "fieldLines") ];
    };
    sun = {
      bg = "#0C0305";
      ink = "#FF7240";
      glow = "#DE3611";
      accent = "#FFE6A3";
      controls = [ (control "flares") (control "corona") (control "sunspots") ];
    };
  };

  names = [
    "rift" "moth" "star" "quill" "moon" "thorn"
    "luna" "saturn" "jelly" "bloom" "tide" "abyss"
    "eclipse" "galaxy" "aurora" "sakura" "manta" "eye" "peaks" "jupiter"
    "whirlpool" "nursery" "comet" "binary" "helix" "sombrero" "pulsar" "sun"
  ];

  isInt = builtins.isInt;
  check = cond: message: if cond then true else throw message;
  hex = value: builtins.match "#[0-9A-Fa-f]{6}" value != null;
  raw = value: lib.removePrefix "#" value;

  encode = name: overrides: scale:
    let
      shape = shapeIds.${name};
      isModel = builtins.hasAttr name models;
      model = if isModel then models.${name} else { };
      base = (if isModel then space // (builtins.removeAttrs model [ "controls" ])
        else if name == "jupiter" then jupiter else frost) // { inherit shape; };
      scene = base // overrides;
      size = builtins.floor (scene.size * scale + 0.5);
      inherit (scene) color season shimmer snow speed fps detail glowLevel invert motion;
      ink = scene.ink or (builtins.elemAt inks (color - 1));
      glow = scene.glow or (builtins.elemAt glows (color - 1));
      tint = scene.fallColor or scene.snowColor or scene.petalColor or scene.seedColor or scene.leafColor
        or (builtins.elemAt tints (season - 1));
      accent = scene.accent or model.accent or ink;
      motionSpeed = scene.motionSpeed or speed;
      moving = if isModel && scene ? spaceMotion then scene.spaceMotion else motion;
      moonColor = scene.moonColor or (if isModel then accent else ink);
      starColor = scene.starColor or ink;
      sky = 1 + (if (scene.starTwinkle or true) != false then 2 else 0) + (if (scene.starDrift or true) != false then 4 else 0);
      moons = if (scene.moons or true) == false then 0 else 1;
      starCount = scene.starCount or 220;
      stars = if (scene.stars or true) == false then 0 else starCount;
      framing = scene.framing or null;
      alignX = scene.alignX or null;
      alignY = scene.alignY or null;
      controls = if isModel then model.controls else [ ];
      controlValues = map (c:
        let value = scene.${c.key} or c.default; in
        if isInt value && value >= c.min && value <= c.max then value
        else throw "ascii scene ${name} ${c.key} must be between ${toString c.min} and ${toString c.max}") controls;
      valid =
        check (isInt color && color >= 1 && color <= 6) "ascii scene color must be between 1 and 6"
        && check (isInt size && size >= 25 && size <= 200) "ascii scene size must be between 25 and 200"
        && check (isInt season && season >= 1 && season <= 4) "ascii scene season must be between 1 and 4"
        && check (isInt snow && snow >= 0 && snow <= 240) "ascii scene snow must be between 0 and 240"
        && check (isInt speed && speed >= 1 && speed <= 200) "ascii scene speed must be between 1 and 200"
        && check (isInt fps && fps >= 4 && fps <= 120) "ascii scene fps must be between 4 and 120"
        && check (hex scene.bg) "ascii scene bg must be a hex colour"
        && check (hex ink) "ascii scene ink must be a hex colour"
        && check (hex glow) "ascii scene glow must be a hex colour"
        && check (hex tint) "ascii scene fall colour must be a hex colour"
        && check (hex accent) "ascii scene accent must be a hex colour"
        && check (isInt detail && detail >= 1 && detail <= 4) "ascii scene detail must be between 1 and 4"
        && check (isInt glowLevel && glowLevel >= 0 && glowLevel <= 200) "ascii scene glow level must be between 0 and 200"
        && check (isInt motionSpeed && motionSpeed >= 1 && motionSpeed <= 200) "ascii scene motion speed must be between 1 and 200"
        && check (isInt starCount && starCount >= 1 && starCount <= 600) "ascii scene star count must be between 1 and 600"
        && check (hex moonColor) "ascii scene moon colour must be a hex colour"
        && check (hex starColor) "ascii scene star colour must be a hex colour"
        && (if shape == 7 && framing != null then check (isInt framing && framing >= 1 && framing <= 3) "ascii scene framing must be between 1 and 3" else true)
        && (if shape == 7 && alignX != null then check (isInt alignX && alignX >= 0 && alignX <= 100) "ascii scene alignX must be between 0 and 100" else true)
        && (if shape == 7 && alignY != null then check (isInt alignY && alignY >= 0 && alignY <= 100) "ascii scene alignY must be between 0 and 100" else true);
      main = [
        (toString (shape - 1))
        (toString (color - 1))
        (toString size)
        (toString (if season == 1 then 0 else season))
        (if shimmer then "1" else "0")
        (toString snow)
        (toString speed)
        (toString fps)
        (raw scene.bg)
        (toString detail)
        (raw ink)
        (raw glow)
        (raw tint)
        (toString glowLevel)
        (if invert then "1" else "0")
        (if moving then "1" else "0")
        (toString motionSpeed)
      ];
      extra =
        if shape == 7 then
          (if scene ? framing || scene ? alignX || scene ? alignY then [
            (toString (scene.framing or 1))
            (toString (scene.alignX or 50))
            (toString (scene.alignY or 50))
          ] else [ ])
        else if shape == 26 || isModel then [
          (toString sky)
          (toString moons)
          (toString stars)
          (raw moonColor)
          (raw starColor)
        ] ++ map toString controlValues
        else [ ];
    in
    assert valid;
    lib.concatStringsSep " " (main ++ extra);
in
{
  inherit names shapeIds;
  encode = encode;
}
