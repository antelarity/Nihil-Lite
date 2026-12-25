# wallpaper.nix by poligle

{ config, osConfig, pkgs, lib, ... }:
let
	nihil = osConfig.nihil;
	ascii = nihil.ascii;
	hyprctl = "${osConfig.programs.hyprland.package}/bin/hyprctl";
	systemctl = "${pkgs.systemd}/bin/systemctl";
	asciiDir = "${config.xdg.stateHome}/nihil/ascii";
	sceneLines = builtins.toJSON ascii.sceneLines;

	nihil-wallpaper = pkgs.writeShellScriptBin "nihil-wallpaper" ''
		set -euo pipefail
		export PATH="${lib.makeBinPath [ pkgs.awww pkgs.jq pkgs.coreutils pkgs.diffutils pkgs.procps ]}:${config.home.profileDirectory}/bin:$PATH"

		# Through Home Manager's link, always this generation's: a link left in the state straight
		# into the store would outlive it, and a collection would empty it.
		dir="${config.xdg.dataHome}/nihil/wallpapers"
		state="${config.xdg.stateHome}/nihil/wallpaper"
		asciiDir="${asciiDir}"
		names=( ${lib.escapeShellArgs nihil.wallpapers.names} )

		current() {
			if [ -r "$state" ] && [ -d "$dir/$(cat "$state")" ]; then
				cat "$state"
			else
				echo "${nihil.wallpaper}"
			fi
		}

		apply() {
			local name="$1" output file scene=""
			[ -d "$dir/$name" ] || { echo "nihil-wallpaper: unknown wallpaper '$name'" >&2; exit 1; }
			if [ "''${name#ascii-}" != "$name" ]; then
				scene="$(printf '%s\n' '${sceneLines}' | jq -r --arg name "''${name#ascii-}" '.[$name]')"
				if [ -z "$scene" ] || [ "$scene" = null ]; then
					echo "nihil-wallpaper: unknown ascii scene '$name'" >&2
					exit 1
				fi
			fi
			install -d -m 700 "$(dirname "$state")"
			echo "$name" > "$state"
			ln -sfn "$dir/$name" "$state-current"
			# Copies for the login screen, which can't read the home: the primary's, and each
			# screen's own for the screen it's on.
			if [ -w /var/lib/nihil/greeter ]; then
				share "$dir/$name/${nihil.primaryOutput}.png" /var/lib/nihil/greeter/wallpaper.png
				mkdir -p /var/lib/nihil/greeter/wallpapers 2> /dev/null || true
				for output in ${lib.escapeShellArgs (lib.attrNames nihil.outputs)}; do
					if [ -r "$dir/$name/$output.png" ]; then
						share "$dir/$name/$output.png" "/var/lib/nihil/greeter/wallpapers/$output.png"
					fi
				done
			fi
			# Started with the daemon, the socket may not be there yet; and one screen awww doesn't
			# know yet is no reason to leave the others bare.
			for _ in $(seq 50); do
				awww query > /dev/null 2>&1 && break
				sleep 0.1
			done
			if [ "''${name#ascii-}" != "$name" ]; then
				install -d -m 700 "$asciiDir"
				printf '%s\n' "$scene" > "$asciiDir/scene.tmp"
				mv -f "$asciiDir/scene.tmp" "$asciiDir/scene"
				awww clear 000000ff > /dev/null 2>&1 || true
				if ! ${systemctl} --user start nihil-ascii; then
					echo "nihil-wallpaper: failed to start nihil-ascii" >&2
					exit 1
				fi
			else
				${systemctl} --user stop nihil-ascii > /dev/null 2>&1 || true
				for output in $(${hyprctl} -j monitors | jq -r '.[].name'); do
					file="$dir/$name/$output.gif"
					[ -r "$file" ] || file="$dir/$name/$output.png"
					[ -r "$file" ] || file="$dir/$name/${nihil.primaryOutput}.png"
					awww img --outputs "$output" "$file" || echo "nihil-wallpaper: $output: awww img failed" >&2
				done
			fi
			if command -v nihil-lock-plain > /dev/null; then
				nihil-lock-plain > /dev/null 2>&1 &
			fi
		}

		share() {
			if [ -L "$2" ] || ! cmp -s "$1" "$2"; then
				cp -f "$1" "$2.tmp" && mv -f "$2.tmp" "$2"
			fi
		}

		step() {
			local now i count=''${#names[@]}
			now="$(current)"
			for i in "''${!names[@]}"; do
				if [ "''${names[$i]}" = "$now" ]; then
					apply "''${names[$(( (i + $1 + count) % count ))]}"
					return
				fi
			done
			apply "''${names[0]}"
		}

		case "''${1:-restore}" in
			restore) apply "$(current)" ;;
			next)    step 1 ;;
			prev)    step -1 ;;
			set)     apply "''${2:?Usage: nihil-wallpaper set <name>}" ;;
			list)    printf '%s\n' "''${names[@]}" ;;
			current) current ;;
			*)       echo "Usage: nihil-wallpaper [restore|next|prev|set <name>|list|current]" >&2; exit 2 ;;
		esac
	'';

	nihil-ascii = pkgs.writeShellScriptBin "nihil-ascii" ''
		set -euo pipefail
		export PATH="${lib.makeBinPath [ nihil-wallpaper pkgs.coreutils pkgs.gnugrep pkgs.gnused ]}"

		scenes() {
			nihil-wallpaper list | grep '^ascii-' | sed 's/^ascii-//' || true
		}

		case "''${1:-list}" in
			list) scenes ;;
			current)
				now="$(nihil-wallpaper current)"
				case "$now" in
					ascii-*) echo "''${now#ascii-}" ;;
					*) exit 1 ;;
				esac
				;;
			set)
				[ -n "''${2:-}" ] || { echo "Usage: nihil-ascii set <scene>" >&2; exit 2; }
				nihil-wallpaper set "ascii-''${2#ascii-}"
				;;
			next | prev)
				mapfile -t list < <(scenes)
				[ "''${#list[@]}" -gt 0 ] || exit 1
				now="$(nihil-wallpaper current)"
				index=-1
				for i in "''${!list[@]}"; do
					if [ "ascii-''${list[$i]}" = "$now" ]; then
						index="$i"
					fi
				done
				if [ "$index" -lt 0 ]; then
					index=0
				else
					step=1
					[ "$1" = prev ] && step=-1
					index=$(( (index + step + ''${#list[@]}) % ''${#list[@]} ))
				fi
				nihil-wallpaper set "ascii-''${list[$index]}"
				;;
			*) echo "Usage: nihil-ascii [list|current|next|prev|set <scene>]" >&2; exit 2 ;;
		esac
	'';
in
{
	home.packages = [ nihil-wallpaper ] ++ lib.optionals ascii.enable [ nihil-ascii ascii.package ];

	xdg.dataFile."nihil/wallpapers".source = nihil.wallpapers;

	systemd.user.services.awww-daemon =
	{
		Unit =
		{
			Description = "Wayland Wallpaper Daemon";
			After = [ "graphical-session.target" ];
			PartOf = [ "graphical-session.target" ];
		};

		Service =
		{
			ExecStart = "${pkgs.awww}/bin/awww-daemon";
			# A failure here would take the daemon down with it.
			ExecStartPost = "-${nihil-wallpaper}/bin/nihil-wallpaper restore";
			Restart = "on-failure";
		};

		Install =
		{
			WantedBy = [ "graphical-session.target" ];
		};
	};

	systemd.user.services.nihil-ascii = lib.mkIf ascii.enable
	{
		Unit =
		{
			Description = "NIHIL ASCII wallpaper (asciispace)";
			After = [ "graphical-session.target" ];
			PartOf = [ "graphical-session.target" ];
		};

		Service =
		{
			ExecStart = "${ascii.package}/bin/asciispace ${asciiDir}";
			Restart = "on-failure";
			RestartSec = 1;
		};
	};
}
