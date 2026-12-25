{ pkgs }:
pkgs.stdenv.mkDerivation {
  pname = "asciispace";
  version = "0.0.0-unstable-2026-12-25";

  src = pkgs.fetchFromGitHub {
    owner = "dr6m6";
    repo = "asciispace";
    rev = "6e5b0252e7cde3cdc97221b0481578712fda7c49";
    hash = "sha256-o6cSSkQkTb7Hkk4U9RbNn233lj9asCH5Iwem+QVko7I=";
  };

  nativeBuildInputs = with pkgs; [
    gnumake
    nodejs_22
    pkg-config
    wayland-protocols
    wayland-scanner
  ];
  buildInputs = with pkgs; [ wayland ];

  env.WAYLAND_PROTOCOLS = "${pkgs.wayland-protocols}/share/wayland-protocols";

  buildPhase = ''
    runHook preBuild
    make plugin/asciispace
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 plugin/asciispace $out/bin/asciispace
    runHook postInstall
  '';
}
