{ config, ... }:
{
  systemd.services.nix-store-cleanup = {
    description = "Collect garbage and optimise the Nix store";
    path = [ config.nix.package ];
    script = builtins.readFile ./nix-store-cleanup.sh;
    serviceConfig = {
      Type = "oneshot";
      StateDirectory = "nix-store-cleanup";
    };
  };

  systemd.timers.nix-store-cleanup = {
    description = "Check whether Nix store cleanup is due";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 03:00:00";
      Persistent = true;
    };
  };
}
