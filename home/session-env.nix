# session-env.nix by poligle

{
	# x through xwayland when a qt brought along has no wayland plugin.
	QT_QPA_PLATFORM = "wayland;xcb";
	QT_QPA_PLATFORMTHEME = "qt6ct";
	_JAVA_AWT_WM_NONREPARENTING = "1";
}
