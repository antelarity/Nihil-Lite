{ pkgs }:
pkgs.stdenv.mkDerivation {
  pname = "asciispace";
  version = "0.0.0-unstable-2026-12-26";

  src = pkgs.fetchFromGitHub {
    owner = "dr6m6";
    repo = "asciispace";
    rev = "d9533fc942c42581a0ffab7b96c17f4be4c8459e";
    hash = "sha256-oYa8iuUvH7oATWcfQAoacsNEVP2eZI5Kpza9ubDxmgo=";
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
