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

  names = [
    "rift" "moth" "star" "quill" "moon" "thorn"
    "luna" "saturn" "jelly" "bloom" "tide" "abyss"
    "eclipse" "galaxy" "aurora" "sakura" "manta" "eye" "peaks" "jupiter"
  ];

  isInt = builtins.isInt;
  check = cond: message: if cond then true else throw message;
  hex = value: builtins.match "#[0-9A-Fa-f]{6}" value != null;
  raw = value: lib.removePrefix "#" value;

  encode = name: overrides:
    let
      shape = shapeIds.${name};
      base = (if name == "jupiter" then jupiter else frost) // { inherit shape; };
      scene = base // overrides;
      inherit (scene) color size season shimmer snow speed fps bg detail glowLevel invert motion;
      ink = scene.ink or (builtins.elemAt inks (color - 1));
      glow = scene.glow or (builtins.elemAt glows (color - 1));
      tint = scene.fallColor or scene.snowColor or scene.petalColor or scene.seedColor or scene.leafColor
        or (builtins.elemAt tints (season - 1));
      motionSpeed = scene.motionSpeed or speed;
      moonColor = scene.moonColor or ink;
      starColor = scene.starColor or ink;
      sky = 1 + (if scene.starTwinkle or true then 2 else 0) + (if scene.starDrift or true then 4 else 0);
      moons = if scene.moons or true then 1 else 0;
      starCount = scene.starCount or 220;
      stars = if scene.stars or true then starCount else 0;
      valid =
        check (isInt color && color >= 1 && color <= 6) "ascii scene color must be between 1 and 6"
        && check (isInt size && size >= 25 && size <= 200) "ascii scene size must be between 25 and 200"
        && check (isInt season && season >= 1 && season <= 4) "ascii scene season must be between 1 and 4"
        && check (isInt snow && snow >= 0 && snow <= 240) "ascii scene snow must be between 0 and 240"
        && check (isInt speed && speed >= 1 && speed <= 200) "ascii scene speed must be between 1 and 200"
        && check (isInt fps && fps >= 4 && fps <= 120) "ascii scene fps must be between 4 and 120"
        && check (hex bg) "ascii scene bg must be a hex colour"
        && check (hex ink) "ascii scene ink must be a hex colour"
        && check (hex glow) "ascii scene glow must be a hex colour"
        && check (hex tint) "ascii scene fall colour must be a hex colour"
        && check (isInt detail && detail >= 1 && detail <= 4) "ascii scene detail must be between 1 and 4"
        && check (isInt glowLevel && glowLevel >= 0 && glowLevel <= 200) "ascii scene glow level must be between 0 and 200"
        && check (isInt motionSpeed && motionSpeed >= 1 && motionSpeed <= 200) "ascii scene motion speed must be between 1 and 200"
        && check (isInt starCount && starCount >= 1 && starCount <= 600) "ascii scene star count must be between 1 and 600";
      main = [
        (toString (shape - 1))
        (toString (color - 1))
        (toString size)
        (toString (if season == 1 then 0 else season))
        (if shimmer then "1" else "0")
        (toString snow)
        (toString speed)
        (toString fps)
        (raw bg)
        (toString detail)
        (raw ink)
        (raw glow)
        (raw tint)
        (toString glowLevel)
        (if invert then "1" else "0")
        (if motion then "1" else "0")
        (toString motionSpeed)
      ];
      extra =
        if shape == 26 then [
          (toString sky)
          (toString moons)
          (toString stars)
          (raw moonColor)
          (raw starColor)
        ] else [ ];
    in
    assert valid;
    lib.concatStringsSep " " (main ++ extra);
in
{
  inherit names shapeIds;
  encode = encode;
}
