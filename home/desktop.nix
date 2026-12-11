{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./core.nix
    modules/hyprland.nix
    modules/waybar.nix
  ];

  home.packages = with pkgs; [
    nerd-fonts.jetbrains-mono
    nerd-fonts.iosevka
    nil
    nixd
    yt-dlp
    telegram-desktop
    signal-desktop
    vlc
    caddy
    obsidian
    wireguard-tools
    discord
  ];

  programs.hyprlock = {
    enable = true;
    settings = {
      background.color = "rgb(000000)";
      input-field = {
        size = "240, 48";
        fade_on_empty = false;
      };
    };
  };

  xdg.configFile."wlogout/layout".text =
    lib.concatMapStringsSep "\n" builtins.toJSON [
      {
        label = "lock";
        text = "Lock";
        keybind = "l";
        action = "hyprlock";
      }
      {
        label = "logout";
        text = "Log Out";
        keybind = "e";
        action = "uwsm stop";
      }
      {
        label = "suspend";
        text = "Suspend";
        keybind = "u";
        action = "systemctl suspend";
      }
      {
        label = "reboot";
        text = "Restart";
        keybind = "r";
        action = "systemctl reboot";
      }
      {
        label = "shutdown";
        text = "Shut Down";
        keybind = "s";
        action = "systemctl poweroff";
      }
    ]
    + "\n";

  gtk = {
    enable = true;
    theme = {
      name = "Adwaita";
      package = pkgs.gnome-themes-extra;
    };
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
    font = {
      name = "Sans";
      size = 10;
    };
  };

  home.sessionVariables.QT_QPA_PLATFORMTHEME = "gtk3";

  accounts.email.accounts."me@rcastellotti.dev" = {
    primary = true;
    realName = "Roberto Castellotti";
    address = "me@rcastellotti.dev";
    thunderbird.enable = true;
  };

  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      monospace = [ "JetBrainsMono Nerd Font" ];
      sansSerif = [ "DejaVu Sans" ];
      serif = [ "DejaVu Serif" ];
      emoji = [ "Noto Color Emoji" ];
    };
  };

  programs.zathura.enable = true;

  programs.vscode = {
    enable = true;
    package = pkgs.vscode;
    profiles.default = {
      extensions = [ pkgs.vscode-extensions.ms-vscode-remote.remote-ssh ];
      userSettings = {
        "chat.disableAIFeatures" = true;
        "editor.fontFamily" = "'Iosevka Nerd Font Mono', monospace";
        "editor.fontSize" = 13;
        "terminal.integrated.defaultProfile.linux" = "fish";
        "terminal.integrated.fontFamily" = "Iosevka Nerd Font Mono";
        "terminal.integrated.fontSize" = 13;
        "terminal.integrated.profiles.linux".fish.path = lib.getExe pkgs.fish;
        "workbench.startupEditor" = "none";
      };
    };
  };

  programs.thunderbird = {
    enable = true;
    profiles.Default.isDefault = true;
  };

  programs.keepassxc = {
    enable = true;
    settings = {
      GUI = {
        ApplicationTheme = "dark";
        HidePasswords = true;
      };
      Browser = {
        Enabled = true;
      };
      SSHAgent = {
        Enabled = true;
      };
    };
  };

  programs.firefox = {
    enable = true;
    languagePacks = [ "en-US" ];
    profiles.default.search = {
      force = true;
      engines = {
        "nix-packages" = {
          name = "Nix Packages";
          urls = [
            {
              template = "https://search.nixos.org/packages";
              params = [
                {
                  name = "channel";
                  value = "26.11";
                }
                {
                  name = "type";
                  value = "packages";
                }
                {
                  name = "query";
                  value = "{searchTerms}";
                }
              ];
            }
          ];
          icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
          definedAliases = [ "@n" ];
        };
        "home-manager-options" = {
          name = "Home Manager Options";
          urls = [
            {
              template = "https://home-manager-options.extranix.com/";
              params = [
                {
                  name = "release";
                  value = "master";
                }
                {
                  name = "query";
                  value = "{searchTerms}";
                }
              ];
            }
          ];
          icon = "https://home-manager-options.extranix.com/images/favicon.png";
          definedAliases = [ "@hm" ];
        };
      };
    };
    policies = {
      DontCheckDefaultBrowser = true;
      PasswordManagerEnabled = false;
      OfferToSaveLogins = false;
      DisableFirefoxAccounts = true;
      DisplayBookmarksToolbar = "never";
      Preferences = {
        "dom.security.credentialmanagement.identity.enabled" = false;
      };
      FirefoxHome = {
        TopSites = false;
        Weather = false;
        SponsoredTopSites = false;
      };
      ExtensionSettings =
        let
          moz = short: "https://addons.mozilla.org/firefox/downloads/latest/${short}/latest.xpi";
        in
        {
          "uBlock0@raymondhill.net" = {
            install_url = moz "ublock-origin";
            installation_mode = "force_installed";
            updates_disabled = true;
          };
          "keepassxc-browser@keepassxc.org" = {
            install_url = moz "keepassxc-browser";
            installation_mode = "force_installed";
            updates_disabled = true;
          };
        };
    };
  };

  programs.ghostty = {
    enable = true;
    package = pkgs.ghostty;
    enableFishIntegration = true;
    settings = {
      font-size = 10;
      font-family = "Iosevka Nerd Font Mono";
      theme = "light:3024 Day,dark:3024 Night";
      command = "${pkgs.fish}/bin/fish --login --interactive";
      "confirm-close-surface" = false;
    };
  };

  programs.zed-editor = {
    enable = true;
    extensions = [
      "nix"
      "sql"
      "terraform"
      "typst"
      "github-theme"
    ];
    userSettings = {
      format_on_save = "on";
      preferred_line_length = 120;
      allow_rewrap = "anywhere";
      wrap_guides = [ 120 ];
      theme = {
        mode = "system";
        light = "GitHub Light High Contrast";
        dark = "GitHub Dark High Contrast";
      };
      auto_update = false;
      terminal = {
        font_family = "Iosevka Nerd Font Mono";
        font_size = 13;
        shell.program = "fish";
        working_directory = "current_project_directory";
      };
      vim_mode = false;
      load_direnv = "shell_hook";
      disable_ai = false;
      tab_size = 2;
      ui_font_family = "Iosevka Nerd Font Mono";
      buffer_font_family = "Iosevka Nerd Font Mono";
      ui_font_size = 13;
      buffer_font_size = 13;
      autosave = "on_focus_change";
    };
  };
}
