{
  config,
  lib,
  ...
}: {
  options.my.nixos.services.avahi.enable = lib.mkEnableOption "avahi networking";

  config = lib.mkIf config.my.nixos.services.avahi.enable {
    services.avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;

      settings.publish = {
        disable-publishing = false;
        disable-user-service-publishing = false;
        publish-addresses = true;
        publish-workstation = true;
      };
    };
  };
}
