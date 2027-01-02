{
  config,
  lib,
  pkgs,
  ...
}: {
  options.my.home.profiles.development.node.enable = lib.mkEnableOption "node development";

  config = lib.mkIf config.my.home.profiles.development.node.enable {
    home = {
      # Pinned so nixpkgs updates cannot change the major version. The npm-managed
      # agent CLIs run on this; agent-tools-update uses the same version.
      packages = with pkgs; [
        nodejs_24
      ];
    };

    my.home.profiles.development.enable = true;
  };
}
