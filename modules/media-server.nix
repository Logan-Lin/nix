# Jellyfin media server, with Sonarr and Radarr fetching TV shows and movies, Navidrome streaming music, and Audiobookshelf fetching podcasts.

{ config, lib, ... }:

with lib;

let
  cfg = config.services.media-server;

  arrSettings = {
    auth.method = "Forms";
    auth.required = "Enabled";
  };
in

{
  options.services.media-server = {
    enable = mkEnableOption "Jellyfin, Sonarr, Radarr, Navidrome, and Audiobookshelf media services";

    musicDir = mkOption {
      type = types.str;
      description = "Directory of the music library served by Navidrome";
    };

    gpuDevice = mkOption {
      type = types.nullOr types.str;
      default = "/dev/dri/renderD128";
      description = "Render node of an Intel GPU for Quick Sync transcoding in Jellyfin, null to transcode on the CPU";
    };
  };

  config = mkIf cfg.enable {
    services.jellyfin = {
      enable = true;
      user = "yanlin";
      group = "users";

      hardwareAcceleration = mkIf (cfg.gpuDevice != null) {
        enable = true;
        type = "qsv";
        device = cfg.gpuDevice;
      };

      forceEncodingConfig = true;

      transcoding = mkIf (cfg.gpuDevice != null) {
        enableHardwareEncoding = true;
        enableIntelLowPowerEncoding = true;
        hardwareEncodingCodecs.hevc = true;
        hardwareDecodingCodecs = {
          h264 = true;
          hevc = true;
          hevc10bit = true;
          hevcRExt10bit = true;
          hevcRExt12bit = true;
          mpeg2 = true;
          vc1 = true;
          vp8 = true;
          vp9 = true;
          av1 = true;
        };
      };
    };

    services.sonarr = {
      enable = true;
      user = "yanlin";
      group = "users";
      settings = arrSettings;
    };

    services.radarr = {
      enable = true;
      user = "yanlin";
      group = "users";
      settings = arrSettings;
    };

    services.navidrome = {
      enable = true;
      user = "yanlin";
      group = "users";
      settings = {
        Address = "0.0.0.0";
        MusicFolder = cfg.musicDir;
        EnableExternalServices = false;
        Plugins.Enabled = false;
      };
    };

    # Podcast libraries and their folders are set up in the web interface.
    services.audiobookshelf = {
      enable = true;
      user = "yanlin";
      group = "users";
      host = "0.0.0.0";
    };

    # The upstream units hide /home, where the download folder and the library live.
    systemd.services.sonarr.serviceConfig.ProtectHome = mkForce false;
    systemd.services.radarr.serviceConfig.ProtectHome = mkForce false;
    systemd.services.navidrome.serviceConfig.ProtectHome = mkForce "tmpfs";
  };
}
