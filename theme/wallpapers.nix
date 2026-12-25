# wallpapers.nix by antelarity

{ pkgs, lib, outputs, ascii ? null }:
let
	python = pkgs.python3.withPackages (ps: [ ps.numpy ps.pillow ]);

	asciiRender = name: line: output: size: pkgs.runCommand "nihil-wallpaper-${name}-${output}"
		{ nativeBuildInputs = [ python ]; }
		''
			echo "nihil: rendering ascii scene ${name} for ${output}"
			mkdir -p scene
			printf '%s\n' ${lib.escapeShellArg line} > scene/scene
			python3 ${./ascii-render.py} ${ascii.package}/bin/asciispace scene ${toString size.width} ${toString size.height} $out
		'';

	fallbackRender = output: size: pkgs.runCommand "nihil-wallpaper-fallback-${output}"
		{ nativeBuildInputs = [ python ]; }
		''
			python3 -c 'import sys; from PIL import Image; Image.new("RGB", (int(sys.argv[1]), int(sys.argv[2])), (2, 3, 8)).save(sys.argv[3], format="PNG")' \
				${toString size.width} ${toString size.height} $out
		'';

	asciiLink = name: line: ''
		mkdir -p $out/${name}
		${lib.concatStrings (lib.mapAttrsToList (output: size: ''
			ln -s ${asciiRender name line output size} $out/${name}/${output}.png
		'') outputs)}
	'';

	fallbackLink = output: size: ''
		ln -s ${fallbackRender output size} $out/fallback/${output}.png
	'';
in
pkgs.runCommand "nihil-wallpapers"
{
	passthru.names = if ascii == null then [ ] else ascii.sceneNames;
}
''
	mkdir -p $out/fallback
	${lib.concatStrings (lib.mapAttrsToList fallbackLink outputs)}
	${lib.concatStrings (lib.mapAttrsToList (name: line: asciiLink name line) (if ascii == null then { } else ascii.sceneLines))}
''
