# Immich photo library, run natively with a local PostgreSQL, Redis, and machine-learning service.
# Media lives under `/var/lib/immich`, and the storage template sorts originals into its `library/` folder.

# NOTE: Create the admin account in the web UI on first visit.

{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.services.immich-custom;
in

{
  options.services.immich-custom = {
    enable = mkEnableOption "Immich photo management service";

    port = mkOption {
      type = types.port;
      default = 2283;
      description = "Port for the Immich web UI and API";
    };

    externalDomain = mkOption {
      type = types.str;
      default = "";
      description = "Public-facing URL for Immich, used in shared links";
    };

    gpuDevice = mkOption {
      type = types.nullOr types.str;
      default = "/dev/dri/renderD128";
      description = "Render node for VAAPI video transcoding, null to transcode on the CPU";
    };
  };

  config = mkIf cfg.enable {
    services.immich = {
      enable = true;
      port = cfg.port;
      # Listen on all interfaces and leave the port closed in the firewall, so only the trusted Tailscale interface reaches it.
      host = "0.0.0.0";
      accelerationDevices = if cfg.gpuDevice != null then [ cfg.gpuDevice ] else [ ];

      # The reverse proxy reaches Immich over Tailscale, whose addresses Immich does not trust by default.
      # Trusting them lets Immich read the real client IP from X-Forwarded-For.
      environment.IMMICH_TRUSTED_PROXIES = "100.64.0.0/10";

      # Only values that differ from Immich's defaults are set here, and the rest fall back to those defaults.
      # A config file also locks these settings in the web UI.
      settings = {
        server.externalDomain = cfg.externalDomain;

        # Borg dumps the database instead.
        backup.database.enabled = false;

        ffmpeg = {
          accel = if cfg.gpuDevice != null then "vaapi" else "disabled";
          transcode = "bitrate";
          targetVideoCodec = "hevc";
          crf = 28;
          acceptedVideoCodecs = [ "h264" "hevc" ];
          acceptedAudioCodecs = [ "aac" "mp3" "opus" "pcm_s16le" ];
        };

        image = {
          extractEmbedded = true;
          preview.size = 1080;
        };

        job = {
          backgroundTask.concurrency = 3;
          faceDetection.concurrency = 1;
          smartSearch.concurrency = 1;
        };

        library = {
          scan.cronExpression = "0 19 * * *";
          watch.enabled = true;
        };

        machineLearning = {
          clip.modelName = "immich-app/ViT-B-16-SigLIP2__webli";
          duplicateDetection.enabled = false;
        };

        nightlyTasks.generateMemories = false;

        storageTemplate.enabled = true;

        # Hide the sidebar's "Not backed up" backup promotion and the "Buy Immich" button.
        theme.customCss = ''
          a[href="/admin/backups"],
          .license-status {
            display: none !important;
          }
        '';
      };
    };

    # Pin the PostgreSQL major version instead of taking the stateVersion default, since changing it later needs a manual data migration.
    services.postgresql.package = pkgs.postgresql_18;

    users.users.immich.extraGroups = mkIf (cfg.gpuDevice != null) [ "video" "render" ];
  };
}
