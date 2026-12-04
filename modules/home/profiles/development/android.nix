{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.my.home.profiles.development.android;

  # The SDK is unfree and needs its license accepted, which the shared
  # nixpkgs instance does not do.
  androidPkgs = import pkgs.path {
    inherit (pkgs.stdenv.hostPlatform) system;
    config = {
      allowUnfree = true;
      android_sdk.accept_license = true;
    };
  };

  androidSdk =
    (androidPkgs.androidenv.composeAndroidPackages {
      platformVersions = ["36"];
      buildToolsVersions = ["36.0.0"];
      # An x86_64 image so the emulator runs under KVM.
      includeEmulator = true;
      includeSystemImages = true;
      systemImageTypes = ["default"];
      abiVersions = ["x86_64"];
    })
    .androidsdk;

  # Nix names the command-line tools by version (`cmdline-tools/23.0`).
  # Tools such as T3 Code look for `cmdline-tools/latest`, as Android Studio
  # installs them, so this SDK links both names.
  sdk = pkgs.runCommand "android-sdk-home" {} ''
    root=${androidSdk}/libexec/android-sdk
    mkdir -p $out/cmdline-tools
    for entry in $root/*; do
      [ "$(basename "$entry")" = cmdline-tools ] || ln -s "$entry" $out/
    done
    for tools in $root/cmdline-tools/*; do
      ln -s "$tools" $out/cmdline-tools/
    done
    ln -s "$(ls -d $root/cmdline-tools/* | sort -V | tail -1)" $out/cmdline-tools/latest
  '';
  variables = {
    ANDROID_HOME = "${sdk}";
    ANDROID_SDK_ROOT = "${sdk}";
  };
in {
  options.my.home.profiles.development.android.enable = lib.mkEnableOption "android development";

  config = lib.mkIf cfg.enable {
    home.packages = [
      # adb, emulator, avdmanager and sdkmanager.
      androidSdk
      # T3 Code streams the emulator's screen as H.264 (libx264).
      pkgs.ffmpeg-headless
    ];
    home.sessionVariables = variables;
    # Services such as T3 Code do not source Home Manager's shell variables.
    systemd.user.sessionVariables = variables;

    my.home.profiles.development.enable = true;
  };
}
