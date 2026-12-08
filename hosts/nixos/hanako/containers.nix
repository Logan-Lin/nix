{ config, pkgs, lib, ... }:

let
  commonUID = "1000";
  commonGID = "100";
  systemTZ = config.time.timeZone;
in
{
  virtualisation.oci-containers.containers = {

    oc-scheduler = {
      image = "localhost/oc-scheduler:v1";

      extraOptions = [
        "--network=podman"
        "--security-opt=no-new-privileges:true"
      ];
      
      autoStart = true;
    };

  };

}
