{
  pkgs,
  lib,
  config,
  self,
  ...
}:

{
  home-manager.extraSpecialArgs.hyprscreenshot =
    self.inputs.hyprscreenshot.packages.${pkgs.stdenv.hostPlatform.system}.default;

  boot = {
    kernelPackages = pkgs.linuxPackages_latest;
    loader = {
      efi.canTouchEfiVariables = true;
      systemd-boot = {
        enable = true;
        configurationLimit = 3;
      };
    };
  };

  networking = {
    firewall.enable = false;
    networkmanager.enable = false;
    wireless.iwd.enable = true;
    wireless.iwd.settings = {
      General = {
        AutoEnable = true;
      };
      Settings = {
        AutoConnect = true;
      };
    };
  };

  services = {
    pulseaudio.enable = false;
    pipewire.enable = true;
    udisks2.enable = true;
    gvfs.enable = true;
    udev.packages = [ pkgs.brightnessctl ];
    tailscale = {
      enable = true;
      extraSetFlags = [ "--ssh" ];
    };
    ratbagd.enable = true;
  };

  security.rtkit.enable = true;
  security.pam.services.hyprlock = { };

  time.timeZone = "Europe/Rome";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  sops.secrets.rc-password.neededForUsers = true;
  sops.secrets.rc-password = { };

  users.users."rc" = {
    isNormalUser = true;
    description = "rc";
    hashedPasswordFile = config.sops.secrets.rc-password.path;
    extraGroups = [
      "networkmanager"
      "video"
      "wheel"
    ];
  };

  hardware = {
    bluetooth.enable = true;
    bluetooth.powerOnBoot = true;
  };

  programs.ssh.startAgent = true;

  programs.nix-index-database.comma.enable = true;

  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  programs.bash.loginShellInit = ''
    if [[ $- == *i* && $USER == rc ]] && uwsm check may-start -q; then
      exec uwsm start -e -D Hyprland hyprland.desktop
    fi
  '';

  environment.systemPackages = with pkgs; [
    bluetui
    wlogout
    iwd
    impala
    brightnessctl
    pwvucontrol
    libnotify
    wdisplays
    wl-clipboard
    nautilus
    piper
    pi-coding-agent
  ];

  xdg.mime.defaultApplications = {
    "x-scheme-handler/http" = "firefox.desktop";
    "x-scheme-handler/https" = "firefox.desktop";
    "inode/directory" = "org.gnome.Nautilus.desktop";
  };

  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.common.default = lib.mkDefault [ "gtk" ];
    config.hyprland = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
      "org.freedesktop.impl.portal.Screenshot" = [ "hyprland" ];
    };
  };

}
