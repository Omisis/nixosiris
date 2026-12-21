{ self, ... }: {
  flake.nixosModules.feature-vr = { pkgs, ... }: {
    boot.kernelModules = [ "uinput" ];

    environment.systemPackages = with pkgs; [
      wayvr
    ];

    # ALVR: native Linux VR streamer, used together with SteamVR (ALVR runs as
    # a SteamVR driver/overlay, streaming to a standalone headset).
    programs.alvr = {
      enable = true;
      openFirewall = true;
    };

    services.wivrn = {
      enable = true;
      openFirewall = true;
      autoStart = true;

      # The nixpkgs build disables NVENC unless cudaSupport is enabled.
      # Build WiVRn with NVENC support so the RTX 4060 can use hardware encoding.
      package = pkgs.wivrn.override { cudaSupport = true; };

      highPriority = true;

      steam.importOXRRuntimes = true;
      steam.package = pkgs.steam;

      config.enable = true;
      config.json = {
        application = [ pkgs.wayvr ];
      };
    };

    # WiVRn relies on mDNS/Avahi (port 5353/UDP) for the headset to discover
    # the PC over WiFi. The module only opens 9757, so open 5353 as well.
    networking.firewall.allowedUDPPorts = [ 5353 ];
  };
}
