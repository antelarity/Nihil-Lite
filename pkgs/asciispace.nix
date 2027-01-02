{ pkgs }:
pkgs.stdenv.mkDerivation {
  pname = "asciispace";
  version = "0.0.0-unstable-2026-12-27";

  src = pkgs.fetchFromGitHub {
    owner = "dr6m6";
    repo = "asciispace";
    rev = "4afa3ce2c70eb05ee836eed51ca64805c54fda3c";
    hash = "sha256-oc+VhZeCRWGiJ8FXWqs0IrE4o6nKpENVGW6fS8BeAHY=";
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
