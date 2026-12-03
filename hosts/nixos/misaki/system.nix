# misaki is a Lenovo ThinkPad P14s laptop that runs headless with the lid closed and is reached over SSH and Tailscale.

{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    ./hardware.nix
    ./disko.nix
    ./containers.nix
    ../system-default.nix
    ../../../modules/docker.nix
    ../../../modules/borg.nix
    ../../../modules/deluge.nix
    ../../../modules/immich.nix
    ../../../modules/samba.nix
    "${inputs.nixos-hardware}/lenovo/thinkpad/p14s"
    "${inputs.nixos-hardware}/common/cpu/intel/tiger-lake"
  ];

  boot.loader = {
    systemd-boot.enable = true;
    systemd-boot.configurationLimit = 10;
    efi.canTouchEfiVariables = true;
    timeout = 3;
  };

  nix.gc = {
    automatic = true;
    dates = "monthly";
    options = "--delete-older-than 30d";
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;

  boot.blacklistedKernelModules = [ "nouveau" "nvidia" "nvidia_drm" "nvidia_modeset" "nvidia_uvm" ];

  services.fwupd.enable = true;

  hardware.graphics.enable = true;

  networking = {
    hostName = "misaki";
    networkmanager = {
      enable = true;
      wifi.powersave = false;
      # NOTE: environment file at: `/etc/eduroam-env` with mode 600, defining `EDUROAM_IDENTITY` and `EDUROAM_PASSWORD`
      # NOTE: CA certificate at: `/etc/eduroam-ca.pem`, taken from the university's profile on cat.eduroam.org
      ensureProfiles = {
        environmentFiles = [ "/etc/eduroam-env" ];
        profiles.eduroam = {
          connection = {
            id = "eduroam";
            type = "wifi";
          };
          wifi = {
            ssid = "eduroam";
            mode = "infrastructure";
          };
          wifi-security.key-mgmt = "wpa-eap";
          "802-1x" = {
            eap = "peap";
            phase2-auth = "mschapv2";
            identity = "$EDUROAM_IDENTITY";
            password = "$EDUROAM_PASSWORD";
            ca-cert = "/etc/eduroam-ca.pem";
            domain-suffix-match = "wifi.aau.dk";
          };
          # Below the wired link's default metric of 100, so eduroam carries the default route and the wired link is the backup.
          ipv4 = {
            method = "auto";
            route-metric = 50;
          };
          ipv6 = {
            method = "auto";
            route-metric = 50;
          };
        };
      };
    };
    firewall = {
      enable = true;
      # 22000 and 21027 for Syncthing.
      allowedTCPPorts = [ 22000 ];
      allowedUDPPorts = [ 21027 22000 ];
    };
  };

  systemd.services.NetworkManager-wait-online.enable = false;

  powerManagement.powertop = {
    enable = true;
    # Auto-tune turns Wi-Fi power saving back on, so turn it off again afterwards.
    postStart = "${pkgs.iw}/bin/iw dev wlp9s0 set power_save off";
  };

  # TLP handles power management, so disable power-profiles-daemon to keep the two from conflicting.
  services.power-profiles-daemon.enable = false;
  services.tlp.settings = {
    CPU_SCALING_GOVERNOR_ON_AC = "powersave";
    CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
    CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
    CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
    CPU_BOOST_ON_AC = 1;
    CPU_BOOST_ON_BAT = 0;
    CPU_HWP_DYN_BOOST_ON_AC = 1;
    CPU_HWP_DYN_BOOST_ON_BAT = 0;
    CPU_MAX_PERF_ON_AC = 100;
    CPU_MAX_PERF_ON_BAT = 100;
    PLATFORM_PROFILE_ON_AC = "balanced";
    PLATFORM_PROFILE_ON_BAT = "balanced";
    INTEL_GPU_MIN_FREQ_ON_AC = 300;
    INTEL_GPU_MIN_FREQ_ON_BAT = 300;
    INTEL_GPU_MAX_FREQ_ON_AC = 1000;
    INTEL_GPU_MAX_FREQ_ON_BAT = 900;
    INTEL_GPU_BOOST_FREQ_ON_AC = 1200;
    INTEL_GPU_BOOST_FREQ_ON_BAT = 1100;
    START_CHARGE_THRESH_BAT0 = 80;
    STOP_CHARGE_THRESH_BAT0 = 100;
    RUNTIME_PM_ON_AC = "auto";
    RUNTIME_PM_ON_BAT = "auto";
    WIFI_PWR_ON_AC = "off";
    WIFI_PWR_ON_BAT = "off";
  };

  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
    HandlePowerKey = "suspend-then-hibernate";
    HandleSuspendKey = "suspend-then-hibernate";
    HandleHibernateKey = "suspend-then-hibernate";
    IdleAction = "ignore";
  };

  systemd.sleep.settings.Sleep.HibernateDelaySec = "1h";

  services.thermald.enable = true;

  services.thinkfan = {
    enable = true;
    levels = [
      [0 0  60]
      [1 55 88]
      [2 85 93]
      [3 91 96]
      [4 94 98]
      [5 96 99]
      [6 98 100]
      [7 99 32767]
    ];
  };

  services.acpid.enable = true;

  services.journald.settings.Journal.SystemMaxUse = "5G";

  services.openssh = {
    settings = {
      PermitRootLogin = "no";
    };
  };

  users.users.yanlin = {
    extraGroups = [ "networkmanager" "wheel" ];
    hashedPassword = "$6$4tNeZ9/B3SSapStU$vX1pco.IuMMu/AcLeGvZoOGxSNNlorVdnRGSVFIWou5ybcpwxrJHAFqvKpJiObejHe2sy7CnJ8fiMACaTwDN5/";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICp2goZiuSfwMA02GsHhYzUZHrQPPBgP5sWSNP9kQR3e yanlin@imac"
    ];
  };

  environment.systemPackages = with pkgs; [
    pciutils
    usbutils
    intel-gpu-tools
    lm_sensors
  ];

  services.deluge-custom = {
    enable = true;
    downloadDir = "/home/yanlin/torrent";
  };

  services.immich-custom = {
    enable = true;
    externalDomain = "https://photo.yanlincs.com";
  };

  services.samba-share = {
    enable = true;
    hostsAllow = [ "100.64.0.0/10" "127." ];
    shares.torrent.path = config.services.deluge-custom.downloadDir;
    shares.nsfw.path = "/home/yanlin/nsfw";
    shares.Documents.path = "/home/yanlin/Documents";
  };

  services.borg-custom = {
    enable = true;
    repositoryUrl = "ssh://oomuroke/./misaki";
    backupPaths = [
      "/home/yanlin/Documents"
      # Thumbnails and transcoded videos are left out, since Immich can regenerate them.
      "${config.services.immich.mediaLocation}/library"
      "${config.services.immich.mediaLocation}/upload"
      "${config.services.immich.mediaLocation}/profile"
    ];
    dumpPostgres = true;
    backupFrequency = "*-*-* 01:00:00";
    checkFrequency = "Sun *-*-* 13:00:00";
  };
}
