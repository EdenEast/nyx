{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.home.profiles.development.rust;
  variables = {
    RUSTUP_HOME = "${config.xdg.dataHome}/rustup";
    CARGO_HOME = "${config.xdg.dataHome}/cargo";
  };
in {
  options.my.home.profiles.development.rust.enable = lib.mkEnableOption "rust development";

  config = lib.mkIf cfg.enable {
    home = {
      packages = with pkgs; [
        clang
        rustup
      ];

      sessionVariables = variables;

      sessionPath = [
        "${config.xdg.dataHome}/cargo/bin"
      ];
    };

    # Services such as T3 Code do not source Home Manager's shell variables.
    systemd.user.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isLinux variables;

    my.home.profiles.development.enable = true;
  };
}
