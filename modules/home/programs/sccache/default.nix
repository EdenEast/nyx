{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.home.programs.sccache;
  configFile = "${config.xdg.configHome}/sccache/config";
  variables = {
    RUSTC_WRAPPER = lib.getExe pkgs.sccache;
    # Point at the config explicitly; sccache's default location differs on macOS.
    SCCACHE_CONF = configFile;
  };
in {
  # Shares compiled crates between git worktrees, each with its own target/.
  options.my.home.programs.sccache = {
    enable = lib.mkEnableOption "sccache as the rustc wrapper";

    cacheSize = lib.mkOption {
      description = "Maximum size of the local sccache disk cache.";
      type = lib.types.str;
      default = "10G";
      example = "40G";
    };

    basedirs = lib.mkOption {
      description = ''
        Absolute path prefixes stripped from cache keys, so the same source
        hits the cache from different checkouts. The longest match wins.
      '';
      type = lib.types.listOf lib.types.str;
      default = [];
      example = ["/home/user/code"];
    };
  };

  config = lib.mkIf cfg.enable {
    home = {
      packages = [pkgs.sccache];
      sessionVariables = variables;
    };

    # Services such as T3 Code do not source Home Manager's shell variables.
    systemd.user.sessionVariables = lib.mkIf pkgs.stdenv.hostPlatform.isLinux variables;

    xdg.configFile."sccache/config".source = (pkgs.formats.toml {}).generate "sccache-config" ({
        cache.disk.size = cfg.cacheSize;
      }
      // lib.optionalAttrs (cfg.basedirs != []) {inherit (cfg) basedirs;});
  };
}
