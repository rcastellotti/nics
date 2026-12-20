{
  config,
  hyprscreenshot,
  lib,
  pkgs,
  ...
}:
let
  cursorName = "Bibata-Original-Classic";
  cursorTheme =
    pkgs.runCommand "bibata-original-classic-hyprcursor"
      {
        nativeBuildInputs = [
          pkgs.hyprcursor
          pkgs.xcur2png
        ];
      }
      ''
        source_dir=${pkgs.bibata-cursors}/share/icons/${cursorName}
        theme_dir="$out/share/icons/${cursorName}"
        mkdir -p extracted compiled "$theme_dir"
        hyprcursor-util --extract "$source_dir" --resize nearest --output extracted
        hyprcursor-util --create extracted/* --output compiled
        cp -a "$source_dir"/{cursors,index.theme} "$theme_dir/"
        sed -i 's/Extracted Theme/${cursorName}/' compiled/*/manifest.hl
        cp -a compiled/*/. "$theme_dir/"
        test -s "$theme_dir/hyprcursors/left_ptr.hlc"
      '';

  toolkitTheme =
    {
      background,
      base,
      text,
      selected,
      border,
    }:
    ''
      background = rgb(${background})
      base = rgb(${base})
      text = rgb(${text})
      alternate_base = rgb(${selected})
      bright_text = rgb(${text})
      accent = rgb(${text})
      accent_secondary = rgb(${border})
      font_family = JetBrainsMono Nerd Font
      font_size = 10
      icon_theme = Adwaita
      rounding_large = 0
      rounding_small = 0
    '';

  desktopSchemaDir = pkgs.glib.getSchemaPath pkgs.gsettings-desktop-schemas;

  apply-theme = pkgs.writeShellScriptBin "apply-theme" ''
    set -eu
    export GSETTINGS_SCHEMA_DIR=${desktopSchemaDir}

    scheme=$(${pkgs.glib}/bin/gsettings get org.gnome.desktop.interface color-scheme)
    if [ "$scheme" = "'prefer-dark'" ]; then
      waybar_colors=${./waybar-dark.css}
      mako_config=${./mako-dark}
      toolkit_theme=toolkit-dark.conf
    else
      waybar_colors=${./waybar-light.css}
      mako_config=${./mako-light}
      toolkit_theme=toolkit-light.conf
    fi

    config_dir="''${XDG_CONFIG_HOME:-$HOME/.config}"
    mkdir -p "$config_dir/hypr" "$config_dir/mako" "$config_dir/waybar"
    ln -sfn "$toolkit_theme" "$config_dir/hypr/hyprtoolkit.conf"
    ln -sfn "$mako_config" "$config_dir/mako/config"
    ln -sfn "$waybar_colors" "$config_dir/waybar/colors.css"
    systemctl --user reload-or-restart mako.service || true
    systemctl --user try-restart hyprlauncher.service || true
    ${pkgs.procps}/bin/pkill -SIGUSR2 -x waybar \
      || ${pkgs.procps}/bin/pkill -SIGUSR2 -x .waybar-wrapped \
      || true
  '';

  toggle-theme = pkgs.writeShellScriptBin "toggle-theme" ''
    set -eu
    export GSETTINGS_SCHEMA_DIR=${desktopSchemaDir}

    interface=org.gnome.desktop.interface
    current=$(${pkgs.glib}/bin/gsettings get "$interface" color-scheme)

    if [ "$current" = "'prefer-dark'" ]; then
      ${pkgs.glib}/bin/gsettings set "$interface" color-scheme 'default'
      ${pkgs.glib}/bin/gsettings set "$interface" gtk-theme 'Adwaita'
    else
      ${pkgs.glib}/bin/gsettings set "$interface" color-scheme 'prefer-dark'
      ${pkgs.glib}/bin/gsettings set "$interface" gtk-theme 'Adwaita-dark'
    fi

    ${apply-theme}/bin/apply-theme
  '';

in
{
  imports = [
    ./core.nix
  ];

  services.mako.enable = true;

  home.pointerCursor = {
    enable = true;
    name = cursorName;
    package = cursorTheme;
    size = 24;
    gtk.enable = true;
    hyprcursor.enable = true;
  };

  home.packages =
    (with pkgs; [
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
      mpc
      hyprlauncher
    ])
    ++ [
      hyprscreenshot
      apply-theme
      toggle-theme
    ];

  services.mpd = {
    enable = true;
    musicDirectory = "/home/rc/muma";
    extraConfig = ''
      audio_output {
        type "pulse"
        name "PipeWire"
      }
    '';
  };

  programs.rmpc.enable = true;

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

  xdg.configFile =
    let
      wlogoutLayout =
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
    in
    {
      "uwsm/env-hyprland".text = ''
        export SSH_AUTH_SOCK="''${SSH_AUTH_SOCK:-$XDG_RUNTIME_DIR/ssh-agent}"
        export HYPRCURSOR_THEME=${lib.escapeShellArg config.home.pointerCursor.name}
        export HYPRCURSOR_SIZE=${toString config.home.pointerCursor.hyprcursor.size}
      '';
      "hypr/hyprland.lua".source = ./hyprland.lua;
      "hypr/hyprlauncher.conf".text = ''
        general {
          show_apps_on_open = true
        }

        ui {
          window_size = 560 300
        }

        finders {
          desktop_launch_prefix = uwsm app --
          desktop_terminal = ghostty -e
        }
      '';
      "hypr/toolkit-dark.conf".text = toolkitTheme {
        background = "000000";
        base = "0a0a0a";
        text = "ffffff";
        selected = "222222";
        border = "30363d";
      };
      "hypr/toolkit-light.conf".text = toolkitTheme {
        background = "ffffff";
        base = "f5f5f5";
        text = "000000";
        selected = "e8e8e8";
        border = "d0d0d0";
      };
      "wlogout/layout".text = wlogoutLayout;
      "waybar/style.css" = {
        source = ./waybar.css;
        force = true;
      };
    };

  systemd.user.services.hyprlauncher = {
    Unit = {
      Description = "Hyprland application launcher";
      PartOf = [ "graphical-session.target" ];
    };
    Service.ExecStart = "${lib.getExe pkgs.hyprlauncher} -d";
  };

  programs.waybar.enable = true;
  programs.waybar.settings.main = {
    modules-left = [
      "custom/power"
      "hyprland/workspaces"
      "hyprland/submap"
    ];
    "hyprland/workspaces".show-special = true;
    height = 26;
    tray.icon-size = 14;
    modules-center = [ "clock" ];
    modules-right = [
      "tray"
      "cpu"
      "memory"
      "disk"
      "wireplumber"
      "bluetooth"
      "network"
      "battery"
    ];
    "custom/power" = {
      format = "󰐥";
      tooltip = false;
      on-click = "exec wlogout";
    };
    clock = {
      format = "{:%a %m/%d/%y %H:%M} ";
      "format-alt" = "{:%A, %B %d, %Y (%R)} ";
      "tooltip-format" = "<tt><small>{calendar}</small></tt>";
      calendar = {
        mode = "year";
        "mode-mon-col" = 3;
        "weeks-pos" = "right";
        "first-day-of-week" = 1;
        "on-scroll" = 1;
        "on-click-right" = "mode";
        format = {
          months = "<span color='#01a0e4'><b>{}</b></span>";
          days = "<span color='#01a252'><b>{}</b></span>";
          weeks = "<span color='#cdab53'><b>W{}</b></span>";
          weekdays = "<span color='#a16a94'><b>{}</b></span>";
          today = "<span color='#db2d20'><b><u>{}</u></b></span>";
        };
      };
      actions = {
        "on-click-right" = "mode";
        "on-click-forward" = "tz_up";
        "on-click-backward" = "tz_down";
        "on-scroll-up" = "shift_up";
        "on-scroll-down" = "shift_down";
      };
    };
    network = {
      "on-click" = "ghostty --gtk-single-instance=false -e impala";
      "on-click-right" = "ghostty --gtk-single-instance=false -e impala";
      format-wifi = "  ({ipaddr})";
      "format-alt" = "  {essid} ({ipaddr})";
      "format-alt-click" = 1;
      format-ethernet = "󰈀 {ifname} ({ipaddr})";
      format-disconnected = "󰖪 Disconnected";
      tooltip-format-wifi = "{essid}\n{ipaddr}\nSignal: {signalStrength}%";
      tooltip-format-ethernet = "Wired: {ifname}\n{ipaddr}";
      tooltip-format-disconnected = "Disconnected";
    };
    bluetooth = {
      "on-click" = "ghostty --gtk-single-instance=false -e bluetui";
      "on-click-right" = "ghostty --gtk-single-instance=false -e bluetui";
      format = " {status}";
      format-disabled = "";
      format-connected = " {num_connections} connected";
      tooltip-format = "{controller_alias}\t({controller_address})";
      tooltip-format-connected = "{controller_alias}\t({controller_address})\nConnected: {num_connections}\n\n{device_enumerate}";
      tooltip-format-enumerate-connected = "{device_alias}\t{device_address}";
    };
    battery = {
      interval = 60;
      states = {
        warning = 90;
        critical = 20;
      };
      events = {
        on-discharging-warning = "hyprctl notify 0 5000 0 'Low Battery'";
        on-discharging-critical = "hyprctl notify 3 10000 0 'Very Low Battery'";
        on-charging-100 = "hyprctl notify 5 5000 0 'Battery Full!'";
        on-discharging = "hyprctl notify 1 5000 0 'Power Switch: Discharging'";
        on-charging = "hyprctl notify 1 5000 0 'Power Switch: Charging'";
      };
      format = "{capacity}% {icon}";
      format-charging = "󰂄 {capacity}%";
      format-plugged = "󰚥 {capacity}%";
      format-full = "󰁹 {capacity}%";
      format-icons = [
        ""
        ""
        ""
        ""
        ""
      ];
      tooltip-format-charging = "{capacity}% Charging ({time})";
      tooltip-format-discharging = "{capacity}% Discharging ({time})";
      tooltip-format-plugged = "{capacity}% Plugged in";
      tooltip-format-full = "{capacity}% Full";
      max-length = 25;
    };
    wireplumber = {
      format = "{volume}% {icon}";
      format-bluetooth = "{volume}% {icon}";
      format-muted = "";
      format-icons = [
        ""
        ""
      ];
      scroll-step = 1;
      on-click = "pwvucontrol";
    };
    cpu = {
      interval = 1;
      format = "{icon0}{icon1}{icon2}{icon3} {usage:>2}% ";
      format-icons = [
        "▁"
        "▂"
        "▃"
        "▄"
        "▅"
        "▆"
        "▇"
        "█"
      ];
    };
    disk = {
      interval = 30;
      format = "{percentage_free}% free on {path}";
    };
    memory = {
      interval = 30;
      format = "{used:0.1f}G/{total:0.1f}G ";
    };
  };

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
        "files.autoSave" = "afterDelay";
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
      "lua"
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
      disable_ai = true;
      tab_size = 2;
      ui_font_family = "Iosevka Nerd Font Mono";
      buffer_font_family = "Iosevka Nerd Font Mono";
      ui_font_size = 13;
      buffer_font_size = 13;
      autosave = "on_focus_change";
    };
  };
}
