# wallpaper.nix by antelarity

{ config, osConfig, pkgs, lib, ... }:
let
	nihil = osConfig.nihil;
	ascii = nihil.ascii;
	hyprctl = "${osConfig.programs.hyprland.package}/bin/hyprctl";
	systemctl = "${pkgs.systemd}/bin/systemctl";
	stateDir = "${config.xdg.stateHome}/nihil";
	asciiDir = "${stateDir}/ascii";
	customDir = "${config.home.homeDirectory}/Images/Wallpapers";
	cacheDir = "${config.xdg.cacheHome}/nihil/wallpapers/custom";
	sceneLines = builtins.toJSON ascii.sceneLines;
	python = pkgs.python3.withPackages (ps: [ ps.numpy ps.pillow ]);
	dotmatrix = pkgs.writeText "nihil-dotmatrix.py" (builtins.readFile ../theme/dotmatrix.py);
	renderer = pkgs.writeShellApplication
	{
		name = "nihil-wallpaper-render";
		text = ''
			export NIHIL_ASCII=${lib.escapeShellArg "${ascii.package}/bin/asciispace"}
			export NIHIL_DOTMATRIX=${lib.escapeShellArg "${dotmatrix}"}
			export NIHIL_IMAGE_SCENE=${lib.escapeShellArg ascii.imageScene}
			exec ${python}/bin/python3 ${./wallpaper-render.py} "$@"
		'';
	};
	outputs = lib.attrNames nihil.outputs;
	specs = lib.mapAttrsToList (output: o: "${output}:${toString o.width}x${toString o.height}:${toString o.pitch}") nihil.outputs;
	sceneNames = if ascii.enable then ascii.scenes else [ ];

	nihil-wallpaper = pkgs.writeShellScriptBin "nihil-wallpaper" ''
		set -euo pipefail
		export PATH="${lib.makeBinPath [ pkgs.awww pkgs.jq pkgs.coreutils pkgs.findutils pkgs.diffutils pkgs.procps pkgs.util-linux ]}:${config.home.profileDirectory}/bin:$PATH"

		renderer="${renderer}/bin/nihil-wallpaper-render"
		store="${nihil.wallpapers}"
		stateDir="${stateDir}"
		stateName="$stateDir/wallpaper"
		stateSource="$stateDir/wallpaper-source"
		stateMode="$stateDir/wallpaper-mode"
		currentLink="$stateDir/wallpaper-current"
		asciiDir="${asciiDir}"
		customDir="${customDir}"
		cacheDir="${cacheDir}"
		primary="${nihil.primaryOutput}"
		defaultSource="${nihil.wallpaperSource}"
		defaultMode="${nihil.wallpaperMode}"
		defaultWallpaper="${nihil.wallpaper}"
		imageScene=${lib.escapeShellArg ascii.imageScene}
		scenes=( ${lib.escapeShellArgs sceneNames} )
		outputs=( ${lib.escapeShellArgs outputs} )
		specs=( ${lib.escapeShellArgs specs} )

		valid_source() {
			case "$1" in
				asciispace|custom) return 0 ;;
				*) return 1 ;;
			esac
		}

		valid_mode() {
			case "$1" in
				dots|ascii|image) return 0 ;;
				*) return 1 ;;
			esac
		}

		put() {
			local file="$1" value="$2"
			printf '%s\n' "$value" > "$file.tmp"
			mv -f "$file.tmp" "$file"
		}

		install_state() {
			install -d -m 700 "$stateDir"
		}

		custom_list() {
			[ -d "$customDir" ] || return 0
			find "$customDir" -mindepth 1 -maxdepth 1 -type f ! -name '.*' \
				\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.gif' -o -iname '*.webp' \) \
				-printf '%f\n' | LC_ALL=C sort
		}

		is_scene() {
			local wanted="$1" scene
			for scene in "''${scenes[@]}"; do
				[ "$scene" = "$wanted" ] && return 0
			done
			return 1
		}

		has_custom() {
			local wanted="$1" file
			while IFS= read -r file; do
				[ "$file" = "$wanted" ] && return 0
			done < <(custom_list)
			return 1
		}

		current_source() {
			local source raw
			source="$(cat "$stateSource" 2> /dev/null || true)"
			if valid_source "$source"; then
				printf '%s\n' "$source"
				return
			fi
			if [ ! -e "$stateSource" ]; then
				raw="$(cat "$stateName" 2> /dev/null || true)"
				case "$raw" in
					ascii-*) printf 'asciispace\n'; return ;;
				esac
			fi
			printf '%s\n' "$defaultSource"
		}

		current_mode() {
			local mode
			mode="$(cat "$stateMode" 2> /dev/null || true)"
			if valid_mode "$mode"; then
				printf '%s\n' "$mode"
			else
				printf '%s\n' "$defaultMode"
			fi
		}

		current_name() {
			local source="''${1:-$(current_source)}" raw wanted first
			raw="$(cat "$stateName" 2> /dev/null || true)"
			if [ "$source" = asciispace ]; then
				raw="''${raw#ascii-}"
				if is_scene "$raw"; then
					printf '%s\n' "$raw"
					return
				fi
				wanted="''${defaultWallpaper#ascii-}"
				if is_scene "$wanted"; then
					printf '%s\n' "$wanted"
					return
				fi
				if [ "''${#scenes[@]}" -gt 0 ]; then
					printf '%s\n' "''${scenes[0]}"
				fi
			else
				if [ -n "$raw" ] && has_custom "$raw"; then
					printf '%s\n' "$raw"
					return
				fi
				first="$(custom_list | head -n 1)"
				if [ -n "$first" ]; then
					printf '%s\n' "$first"
				fi
			fi
		}

		share() {
			if [ -L "$2" ] || ! cmp -s "$1" "$2" 2> /dev/null; then
				cp -f "$1" "$2.tmp" && mv -f "$2.tmp" "$2"
			fi
		}

		copy_greeter() {
			local dir="$1" output
			if [ -w /var/lib/nihil/greeter ] && [ -r "$dir/$primary.png" ]; then
				share "$dir/$primary.png" /var/lib/nihil/greeter/wallpaper.png
				mkdir -p /var/lib/nihil/greeter/wallpapers 2> /dev/null || true
				for output in "''${outputs[@]}"; do
					if [ -r "$dir/$output.png" ]; then
						share "$dir/$output.png" "/var/lib/nihil/greeter/wallpapers/$output.png"
					fi
				done
			fi
		}

		copy_greeter_ascii() {
			local mode="$1"
			[ -w /var/lib/nihil/greeter ] || return 0
			rm -rf /var/lib/nihil/greeter/ascii
			if [ "$mode" = scene ] || [ "$mode" = ascii ]; then
				[ -r "$asciiDir/scene" ] || return 0
				install -d -m 755 /var/lib/nihil/greeter/ascii
				install -m 644 "$asciiDir/scene" /var/lib/nihil/greeter/ascii/scene
				if [ "$mode" = ascii ] && [ -r "$asciiDir/image.gray" ]; then
					install -m 644 "$asciiDir/image.gray" /var/lib/nihil/greeter/ascii/image.gray
				fi
			fi
		}

		wait_awww() {
			local i
			for i in $(seq 50); do
				awww query > /dev/null 2>&1 && break
				sleep 0.1
			done
		}

		render_all() {
			local source="$1" mode="$2" out="$3" spec args=()
			for spec in "''${specs[@]}"; do
				args+=(--output "$spec")
			done
			"$renderer" render "$source" "$mode" "$out" "''${args[@]}"
		}

		ensure_cache() {
			local name="$1" mode="$2" source dir lock tmp output fresh
			source="$customDir/$name"
			dir="$cacheDir/$mode/$name"
			lock="$cacheDir/$mode/.''${name}.lock"
			mkdir -p "$cacheDir/$mode"
			(
				flock 9
				fresh=1
				for output in "''${outputs[@]}"; do
					if [ ! -f "$dir/$output.png" ] || [ "$dir/$output.png" -ot "$source" ]; then
						fresh=0
						break
					fi
				done
				if [ "$fresh" -ne 1 ]; then
					tmp="$dir.tmp.$$"
					rm -rf "$tmp"
					render_all "$source" "$mode" "$tmp"
					rm -rf "$dir"
					mv "$tmp" "$dir"
				fi
			) 9> "$lock"
		}

		apply_scene() {
			local name="$1" scene
			scene="$(printf '%s\n' '${sceneLines}' | jq -r --arg name "$name" '.[$name]')"
			if [ -z "$scene" ] || [ "$scene" = null ]; then
				echo "nihil-wallpaper: unknown ascii scene '$name'" >&2
				return 1
			fi
			ln -sfn "$store/$name" "$currentLink"
			wait_awww
			install -d -m 700 "$asciiDir"
			printf '%s\n' "$scene" > "$asciiDir/scene.tmp"
			mv -f "$asciiDir/scene.tmp" "$asciiDir/scene"
			copy_greeter "$store/$name"
			copy_greeter_ascii scene
			awww clear 000000ff > /dev/null 2>&1 || true
			if ! ${systemctl} --user restart nihil-ascii; then
				echo "nihil-wallpaper: failed to restart nihil-ascii" >&2
				return 1
			fi
		}

		apply_custom() {
			local name="$1" mode="$2" rendered source output file
			if [ -z "$name" ]; then
				${systemctl} --user stop nihil-ascii > /dev/null 2>&1 || true
				rm -rf "$asciiDir"
				ln -sfn "$store/fallback" "$currentLink"
				copy_greeter "$store/fallback"
				copy_greeter_ascii static
				wait_awww
				awww clear 000000ff > /dev/null 2>&1 || true
				return 0
			fi
			has_custom "$name" || { echo "nihil-wallpaper: unknown custom wallpaper '$name'" >&2; return 1; }
			ensure_cache "$name" "$mode"
			rendered="$cacheDir/$mode/$name"
			source="$customDir/$name"
			ln -sfn "$rendered" "$currentLink"
			copy_greeter "$rendered"
			wait_awww
			if [ "$mode" = ascii ]; then
				${systemctl} --user stop nihil-ascii > /dev/null 2>&1 || true
				install -d -m 700 "$asciiDir"
				"$renderer" gray "$source" "$asciiDir"
				printf '%s\n' "$imageScene" > "$asciiDir/scene.tmp"
				mv -f "$asciiDir/scene.tmp" "$asciiDir/scene"
				copy_greeter_ascii ascii
				awww clear 000000ff > /dev/null 2>&1 || true
				if ! ${systemctl} --user start nihil-ascii; then
					echo "nihil-wallpaper: failed to start nihil-ascii" >&2
					return 1
				fi
			else
				copy_greeter_ascii static
				${systemctl} --user stop nihil-ascii > /dev/null 2>&1 || true
				rm -rf "$asciiDir"
				for output in $(${hyprctl} -j monitors | jq -r '.[].name'); do
					file="$rendered/$output.png"
					[ -r "$file" ] || file="$rendered/$primary.png"
					awww img --outputs "$output" "$file" || echo "nihil-wallpaper: $output: awww img failed" >&2
				done
			fi
		}

		apply() {
			local source="$1" mode="$2" name="$3"
			valid_source "$source" || { echo "nihil-wallpaper: unknown source '$source'" >&2; return 1; }
			valid_mode "$mode" || { echo "nihil-wallpaper: unknown mode '$mode'" >&2; return 1; }
			if [ "$source" = asciispace ]; then
				is_scene "$name" || { echo "nihil-wallpaper: unknown ascii scene '$name'" >&2; return 1; }
			elif [ -n "$name" ]; then
				has_custom "$name" || { echo "nihil-wallpaper: unknown custom wallpaper '$name'" >&2; return 1; }
			fi
			install_state
			put "$stateSource" "$source"
			put "$stateMode" "$mode"
			put "$stateName" "$name"
			if [ "$source" = asciispace ]; then
				apply_scene "$name" || return 1
			else
				apply_custom "$name" "$mode" || return 1
			fi
			if command -v nihil-lock-plain > /dev/null; then
				nihil-lock-plain > /dev/null 2>&1 &
			fi
		}

		set_source() {
			local next="$1" name
			valid_source "$next" || { echo "nihil-wallpaper: unknown source '$next'" >&2; return 1; }
			name="$(current_name "$next")"
			apply "$next" "$(current_mode)" "$name"
		}

		set_mode() {
			local next="$1" source
			valid_mode "$next" || { echo "nihil-wallpaper: unknown mode '$next'" >&2; return 1; }
			source="$(current_source)"
			if [ "$source" = custom ]; then
				name="$(current_name "$source")"
				apply "$source" "$next" "$name"
			else
				install_state
				put "$stateMode" "$next"
			fi
		}

		set_name() {
			local name="$1" source
			source="$(current_source)"
			if [ "$source" = asciispace ]; then
				name="''${name#ascii-}"
			fi
			apply "$source" "$(current_mode)" "$name"
		}

		set_scene() {
			local name="''${1#ascii-}"
			is_scene "$name" || { echo "nihil-wallpaper: unknown ascii scene '$name'" >&2; return 1; }
			apply asciispace "$(current_mode)" "$name"
		}

		step() {
			local source mode now list=() i index=-1 count
			source="$(current_source)"
			mode="$(current_mode)"
			now="$(current_name "$source")"
			if [ "$source" = asciispace ]; then
				list=( "''${scenes[@]}" )
			else
				mapfile -t list < <(custom_list)
			fi
			count="''${#list[@]}"
			if [ "$count" -eq 0 ]; then
				apply "$source" "$mode" ""
				return
			fi
			for i in "''${!list[@]}"; do
				if [ "''${list[$i]}" = "$now" ]; then
					index="$i"
				fi
			done
			if [ "$index" -lt 0 ]; then
				index=0
			else
				index=$(( (index + $1 + count) % count ))
			fi
			apply "$source" "$mode" "''${list[$index]}"
		}

		case "''${1:-restore}" in
			restore)
				source="$(current_source)"
				mode="$(current_mode)"
				name="$(current_name "$source")"
				apply "$source" "$mode" "$name"
				;;
			next) step 1 ;;
			prev) step -1 ;;
			set) set_name "''${2:?Usage: nihil-wallpaper set <name>}" ;;
			scene) set_scene "''${2:?Usage: nihil-wallpaper scene <name>}" ;;
			source) set_source "''${2:?Usage: nihil-wallpaper source <asciispace|custom>}" ;;
			mode) set_mode "''${2:?Usage: nihil-wallpaper mode <dots|ascii|image>}" ;;
			list)
				source="$(current_source)"
				if [ "$source" = asciispace ]; then
					printf '%s\n' "''${scenes[@]}"
				else
					custom_list
				fi
				;;
			scenes) printf '%s\n' "''${scenes[@]}" ;;
			current)
				source="$(current_source)"
				current_name "$source"
				;;
			status)
				source="$(current_source)"
				mode="$(current_mode)"
				name="$(current_name "$source")"
				jq -n --arg source "$source" --arg mode "$mode" --arg name "$name" \
					'{source: $source, mode: $mode, name: $name}'
				;;
			previews)
				source="$(current_source)"
				if [ "$source" = custom ]; then
					mode="$(current_mode)"
					while IFS= read -r name; do
						[ -n "$name" ] || continue
						ensure_cache "$name" "$mode" || true
					done < <(custom_list)
				fi
				;;
			*) echo "Usage: nihil-wallpaper [restore|next|prev|set <name>|scene <name>|source <asciispace|custom>|mode <dots|ascii|image>|list|scenes|current|status|previews]" >&2; exit 2 ;;
		esac
	'';

	nihil-ascii = pkgs.writeShellScriptBin "nihil-ascii" ''
		set -euo pipefail
		export PATH="${lib.makeBinPath [ nihil-wallpaper pkgs.jq pkgs.coreutils pkgs.gnugrep pkgs.gnused ]}"

		scenes() {
			nihil-wallpaper scenes
		}

		current() {
			local source
			source="$(nihil-wallpaper status | jq -r .source 2> /dev/null || true)"
			if [ "$source" = asciispace ]; then
				nihil-wallpaper current
			else
				exit 1
			fi
		}

		case "''${1:-list}" in
			list) scenes ;;
			current) current ;;
			set)
				[ -n "''${2:-}" ] || { echo "Usage: nihil-ascii set <scene>" >&2; exit 2; }
				nihil-wallpaper scene "''${2#ascii-}"
				;;
			next | prev)
				mapfile -t list < <(scenes)
				[ "''${#list[@]}" -gt 0 ] || exit 1
				now="$(current || true)"
				index=-1
				for i in "''${!list[@]}"; do
					if [ "''${list[$i]}" = "$now" ]; then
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
				nihil-wallpaper scene "''${list[$index]}"
				;;
			*) echo "Usage: nihil-ascii [list|current|next|prev|set <scene>]" >&2; exit 2 ;;
		esac
	'';
in
{
	home.packages = [ nihil-wallpaper renderer ] ++ lib.optionals ascii.enable [ nihil-ascii ascii.package ];

	home.activation.nihilWallpapers = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
		run install -d -m 755 ${lib.escapeShellArg customDir}
	'';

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
			# a failure here would take the daemon down with it.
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
