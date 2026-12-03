{
  config,
  hyprscreenshot,
  lib,
  pkgs,
  ...
}:

let
  cursorName = "Bibata-Original-Classic";
  cursorTheme = pkgs.runCommand "bibata-original-classic-hyprcursor"
    {
      nativeBuildInputs = [ pkgs.hyprcursor pkgs.xcur2png ];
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

  scratchpad = pkgs.writeShellApplication {
    name = "scratchpad-term";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.ghostty
      pkgs.jq
      pkgs.util-linux
    ];
    text = ''
      name=$1
      case "$name" in
        wifi|bluetooth) ;;
        *) exit 2 ;;
      esac
      shift
      [ "$#" -gt 0 ] || exit 2

      app="com.example.scratch-$name"
      exec 9>"$XDG_RUNTIME_DIR/scratch-$HYPRLAND_INSTANCE_SIGNATURE-$name.lock"
      flock -n 9 || exit 0

      has_window() {
        hyprctl -j clients | jq -e --arg app "$app" --arg workspace "special:$name" \
          'any(.[]; .initialClass == $app and .workspace.name == $workspace)' >/dev/null
      }

      if ! has_window; then
        ghostty --class="$app" --gtk-single-instance=false -e "$@" 9>&- &
        for _ in {1..50}; do
          if has_window; then
            break
          fi
          sleep 0.1
        done
        has_window || exit 1
      fi

      hyprctl dispatch "hl.dsp.workspace.toggle_special(\"$name\")"
    '';
  };
in
{
  services.mako.enable = true;

  home.pointerCursor = {
    enable = true;
    name = cursorName;
    package = cursorTheme;
    size = 24;
    gtk.enable = true;
    hyprcursor.enable = true;
  };

  home.packages = [
    pkgs.hyprlauncher
    hyprscreenshot
    scratchpad
    apply-theme
    toggle-theme
  ];

  xdg.configFile = {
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
  };

  systemd.user.services.hyprlauncher = {
    Unit = {
      Description = "Hyprland application launcher";
      PartOf = [ "graphical-session.target" ];
    };
    Service.ExecStart = "${lib.getExe pkgs.hyprlauncher} -d";
  };
}
