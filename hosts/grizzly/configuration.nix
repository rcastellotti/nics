{
  config,
  lib,
  pkgs,
  self,
  ...
}:
{
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  sops.defaultSopsFile = "${self}/secrets/secrets.yaml";
  sops.age.sshKeyPaths = [ "/tmp/grizzly-ssh-key" ];

  imports = [
    ./hardware-configuration.nix
    ../../modules/bocs.nix
  ];

  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.backupFileExtension = "hm-backup";
  home-manager.extraSpecialArgs.hyprscreenshot =
    self.inputs.hyprscreenshot.packages.${pkgs.stdenv.hostPlatform.system}.default;
  home-manager.users.rc = {
    imports = [
      ../../home/desktop.nix
    ];
  };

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
    hostName = "grizzly";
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

  services.pipewire.pulse.enable = true;

  security.rtkit.enable = true;
  security.pam.services.hyprlock = { };

  fonts.fontconfig = {
    hinting.enable = true;
    subpixel = {
      rgba = "rgb";
      lcdfilter = "light";
    };
  };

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

  sops.secrets.cloudflare-api-token = {
    key = "CLOUDFLARE_API_TOKEN";
    owner = "caddy";
    group = "caddy";
    mode = "0400";
  };
  services.caddy = {
    enable = true;
    package = pkgs.caddy.withPlugins {
      plugins = [
        "github.com/caddy-dns/cloudflare@v0.2.4"
      ];
      hash = "sha256-rpvV/CHi6aqTqJbMtoSDuOUIENkhOdXwbOiXtOkJEmw=";
    };
    virtualHosts."https://local.rcastellotti.dev".extraConfig = ''
      reverse_proxy localhost:9172
      tls {
        dns cloudflare {file.${config.sops.secrets.cloudflare-api-token.path}}
        }
    '';
  };

  programs.steam.enable = true;

  system.stateVersion = "26.05";
}
