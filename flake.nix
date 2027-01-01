{
	description = "Nihil-Lite fork for the Rime NixOS configuration";

	inputs =
	{
		nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

		home-manager =
		{
			url = "github:nix-community/home-manager/release-26.05";
			inputs.nixpkgs.follows = "nixpkgs";
		};

		stylix =
		{
			url = "github:nix-community/stylix/release-26.05";
			inputs.nixpkgs.follows = "nixpkgs";
		};
	};

	outputs = inputs:
	let
		homeModule =
			{
				imports =
				[
					./home/default.nix
				];
			};
	in
	{
		nixosModules =
		{
			default = ./modules/default.nix;
			nihil = ./modules/default.nix;
		};

		homeModules =
		{
			default = homeModule;
			nihil = homeModule;
		};
	};
}
