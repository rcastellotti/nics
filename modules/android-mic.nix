{ pkgs, ... }:
{
  environment.systemPackages = [
    pkgs.android-mic
    pkgs.android-tools
  ];

  # Load the virtual cable from the AndroidMic setup guide via PipeWire's PulseAudio server.
  services.pipewire.pulse.enable = true;
  # Route AndroidMic's native PipeWire playback into the virtual cable.
  services.pipewire.extraConfig.client."60-android-mic"."stream.rules" = [
    {
      matches = [
        {
          "node.name" = ".android-mic-wrapped";
          "media.class" = "Stream/Output/Audio";
        }
      ];
      actions.update-props = {
        "target.object" = "virtual_mic";
        "node.dont-fallback" = true;
      };
    }
  ];

  services.pipewire.extraConfig.pipewire-pulse."60-android-mic" = {
    "pulse.cmd" = [
      {
        cmd = "load-module";
        args = "module-null-sink sink_name=virtual_mic";
      }
      {
        cmd = "load-module";
        args = "module-remap-source master=virtual_mic.monitor source_name=virtual_mic_source";
      }
    ];
  };
}
