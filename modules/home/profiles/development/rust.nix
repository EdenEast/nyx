{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.home.profiles.development.rust;
  variables =
    {
      RUSTUP_HOME = "${config.xdg.dataHome}/rustup";
      CARGO_HOME = "${config.xdg.dataHome}/cargo";
    }
    // lib.optionalAttrs cfg.sccache.enable {
      RUSTC_WRAPPER = lib.getExe pkgs.sccache;
      SCCACHE_CACHE_SIZE = cfg.sccache.cacheSize;
    };
in {
  options.my.home.profiles.development.rust = {
    enable = lib.mkEnableOption "rust development";

    sccache = {
      # Share compiled crates between git worktrees, each with its own target/.
      enable = lib.mkEnableOption "sccache as the rustc wrapper";

      cacheSize = lib.mkOption {
        description = "Maximum size of the local sccache cache (SCCACHE_CACHE_SIZE)";
        type = lib.types.str;
        default = "40G";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    home = {
      packages = with pkgs;
        [
          clang
          rustup
        ]
        ++ lib.optional cfg.sccache.enable sccache;

      sessionVariables = variables;

      sessionPath = [
        "${config.xdg.dataHome}/cargo/bin"
      ];
    };

    # Services such as T3 Code do not source Home Manager's shell variables.
    systemd.user.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isLinux variables;

    # Persist the cache limit so sccache uses it even without SCCACHE_CACHE_SIZE.
    xdg.configFile."sccache/config" = lib.mkIf cfg.sccache.enable {
      text = ''
        [cache.disk]
        size = "${cfg.sccache.cacheSize}"
      '';
    };

    my.home.profiles.development.enable = true;
  };
}
