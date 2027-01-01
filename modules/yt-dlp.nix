# NOTE: Cookie file at `~/.config/yt-dlp/cookies-youtube.txt`

{ config, pkgs, lib, ... }:

with lib;

let
  cfg = config.programs.yt-dlp-custom;
in

{
  options.programs.yt-dlp-custom = {
    enable = mkEnableOption "yt-dlp YouTube video downloader configuration";

    downloadDir = mkOption {
      type = types.str;
      default = "~/Downloads";
      description = "Base directory for downloaded videos";
    };
  };

  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      yt-dlp
      deno
      ffmpeg
      python314Packages.bgutil-ytdlp-pot-provider
    ];

    home.file.".config/yt-dlp/config".text = ''
      # Quality settings
      --format "bestvideo[ext=mp4][height<=1080]+bestaudio[ext=m4a]/best[ext=mp4][height<=1080]/best"
      --merge-output-format mp4

      # Download options
      --no-playlist
      --embed-thumbnail
      --no-embed-chapters

      # Error handling
      --ignore-errors
      --no-abort-on-error

      # Performance
      --concurrent-fragments 4
      --retries 10
      --fragment-retries 10

      # SponsorBlock for YouTube
      --sponsorblock-mark all

      # Remote components for JavaScript challenge solving (required for YouTube)
      --remote-components ejs:npm

      # Extractor arguments for format handling
      --extractor-args "youtube:formats=missing_pot"

      # User agent
      --user-agent "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
    '';

    programs.zsh.initContent = ''
      DOWNLOAD_DIR="${cfg.downloadDir}"
      DOWNLOAD_DIR="''${DOWNLOAD_DIR/#\~/$HOME}"

      dlv() {
        if [[ $# -ne 1 ]]; then
          echo "Usage: dlv <url>"
          return 1
        fi

        local url="$1"
        local cookies_file="$HOME/.config/yt-dlp/cookies-youtube.txt"
        local output_template="$DOWNLOAD_DIR/youtube/%(uploader|Unknown)s/%(title)s.%(ext)s"

        mkdir -p "$DOWNLOAD_DIR/youtube"

        local -a cookie_args
        if [[ -f "$cookies_file" ]]; then
          cookie_args=(--cookies "$cookies_file")
        else
          cookie_args=(--no-cookies)
        fi

        yt-dlp "''${cookie_args[@]}" --no-write-playlist-metafiles -o "$output_template" "$url"
      }
    '';
  };
}
