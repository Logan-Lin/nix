{ config, pkgs, lib, ... }@args:

with lib;

let
  cfg = config.programs.librewolf-custom;

  firefox-addons = args.inputs.firefox-addons or null;

  extensions =
    if firefox-addons != null then
      with (firefox-addons.overlays.default pkgs pkgs).firefox-addons; [
        sidebery
        linkding-extension
        darkreader
      ]
    else [];
in

{
  options.programs.librewolf-custom = {
    enable = mkEnableOption "LibreWolf browser configuration";

    package = mkOption {
      type = types.nullOr types.package;
      default = null;
      example = "pkgs.librewolf";
    };
  };

  config = mkIf cfg.enable {
    programs.librewolf = {
      enable = true;
      package = cfg.package;

      profiles.yanlin = {
        id = 0;
        isDefault = true;
        name = "yanlin";

        extensions.packages = extensions;

        bookmarks = {
          force = true;
          settings = [
            {
              name = "Bookmarks Toolbar";
              toolbar = true;
              bookmarks = [
                { name = "Notion"; url = "https://app.notion.com/"; }
                { name = "mailbox.org"; url = "https://app.mailbox.org/"; }
                { name = "Syncthing"; url = "http://127.0.0.1:8384/"; }
                {
                  name = "Private tracker";
                  bookmarks = [
                    { name = "JPopsuki"; url = "https://jpopsuki.eu/index.php"; }
                    { name = "HDSky"; url = "https://hdsky.me/torrents.php"; }
                    { name = "OurBits"; url = "https://ourbits.club/torrents.php"; }
                    { name = "PTerClub"; url = "https://pterclub.net/torrents.php"; }
                    { name = "U2分享園"; url = "https://u2.dmhy.org/torrents.php"; }
                    { name = "梓喵"; url = "https://azusa.wiki/torrents.php"; }
                  ];
                }
              ];
            }
          ];
        };

        userChrome = ''
          :root {
            --toolbox-background-color: #1d2021 !important;
            --toolbox-background-color-inactive: #1d2021 !important;
            --toolbox-background-gradient: none !important;
          }

          #sidebar-container,
          #sidebar-launcher-splitter,
          #sidebar-panel-header {
            display: none !important;
          }

          #sidebar-box:not([sidebar-positionend]) {
            --sidebar-box-start-start-radius: 0 !important;
            --sidebar-box-start-end-radius: 0 !important;
            border-inline-start: none !important;
          }

          #tabbrowser-tabpanels > :not(.split-view-panel) .browserContainer {
            border-start-start-radius: 0 !important;
          }
        '';

        settings = {
          "privacy.sanitize.sanitizeOnShutdown" = false;

          "browser.toolbars.bookmarks.visibility" = "never";
          "sidebar.revamp" = true;
          "sidebar.verticalTabs" = true;
          "sidebar.visibility" = "always-show";
          "sidebar.main.tools" = "";

          "browser.uiCustomization.state" = {
            placements = {
              widget-overflow-fixed-list = [ ];
              unified-extensions-area = [ ];
              nav-bar = [
                "back-button"
                "forward-button"
                "stop-reload-button"
                "_3c078156-979c-498b-8990-85f7987dd929_-browser-action" # Sidebery
                "customizableui-special-spring1"
                "vertical-spacer"
                "urlbar-container"
                "customizableui-special-spring2"
                "downloads-button"
                "fxa-toolbar-menu-button"
                "reset-pbm-toolbar-button"
                "unified-extensions-button"
                "smartwindow-group-tabs-button"
                "ai-window-toggle"
                "ublock0_raymondhill_net-browser-action"
                "addon_darkreader_org-browser-action"
                "_61a05c39-ad45-4086-946f-32adb0a40a9d_-browser-action" # linkding
              ];
              TabsToolbar = [ ];
              vertical-tabs = [ "tabbrowser-tabs" ];
              PersonalToolbar = [ "personal-bookmarks" ];
              toolbar-menubar = [ "menubar-items" ];
            };
            seen = [
              "reset-pbm-toolbar-button"
              "developer-button"
              "screenshot-button"
              "ublock0_raymondhill_net-browser-action"
              "_3c078156-979c-498b-8990-85f7987dd929_-browser-action"
              "_61a05c39-ad45-4086-946f-32adb0a40a9d_-browser-action"
              "addon_darkreader_org-browser-action"
            ];
            dirtyAreaCache = [
              "nav-bar"
              "TabsToolbar"
              "vertical-tabs"
              "unified-extensions-area"
              "PersonalToolbar"
            ];
            currentVersion = 28;
            newElementCount = 8;
          };
          "browser.uiCustomization.horizontalTabstrip" = [
            "tabbrowser-tabs"
            "customizableui-special-spring3"
            "smartwindow-group-tabs-button"
            "ai-window-toggle"
          ];
          "extensions.unifiedExtensions.button.always_visible" = false;

          "browser.search.suggest.enabled" = false;
          "browser.urlbar.autoFill" = false;
          "browser.urlbar.suggest.searches" = false;
          "browser.urlbar.suggest.history" = true;
          "browser.urlbar.suggest.bookmark" = true;
          "browser.urlbar.suggest.openpage" = false;
          "browser.urlbar.suggest.remotetab" = false;
          "browser.urlbar.suggest.topsites" = false;
          "browser.urlbar.suggest.engines" = false;
          "browser.urlbar.suggest.recentsearches" = false;
          "browser.urlbar.suggest.quickactions" = false;
          "browser.urlbar.suggest.clipboard" = false;
          "browser.urlbar.suggest.calculator" = false;
          "browser.urlbar.unitConversion.enabled" = false;
          "browser.urlbar.shortcuts.bookmarks" = false;
          "browser.urlbar.shortcuts.tabs" = false;
          "browser.urlbar.shortcuts.history" = false;

          "browser.download.useDownloadDir" = true;

          "permissions.default.shortcuts" = 0;

          "gfx.webrender.all" = true;
          "media.hardware-video-decoding.force-enabled" = true;

          "full-screen-api.warning.timeout" = 0;
          "browser.fullscreen.exit_on_escape" = false;

          "intl.accept_languages" = "en-US,en,zh-CN,zh-TW,zh-HK,zh";
          "browser.translations.automaticallyPopup" = false;

          "privacy.resistFingerprinting" = false;
          "dom.security.https_only_mode.upgrade_local" = false;

          "signon.management.page.breach-alerts.enabled" = false;

          "network.protocol-handler.external.mailto" = false;
          "network.protocol-handler.external.webcal" = false;
          "network.protocol-handler.external.tel" = false;

          "extensions.autoDisableScopes" = 0;
        };
      };
    };

    # LibreWolf ships NoDefaultBookmarks=true, which blocks Home Manager's declarative bookmarks from importing.
    home.activation.librewolfAllowDefaultBookmarks = mkIf pkgs.stdenv.hostPlatform.isDarwin (
      lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        policyFile=/Applications/LibreWolf.app/Contents/Resources/distribution/policies.json
        if [ -f "$policyFile" ] && ${pkgs.gnugrep}/bin/grep -q '"NoDefaultBookmarks"[[:space:]]*:[[:space:]]*true' "$policyFile"; then
          run ${pkgs.gnused}/bin/sed -i 's/"NoDefaultBookmarks"[[:space:]]*:[[:space:]]*true/"NoDefaultBookmarks": false/' "$policyFile"
        fi
      ''
    );
  };
}
