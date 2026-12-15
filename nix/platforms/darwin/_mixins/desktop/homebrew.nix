# Homebrew Default Configuration
# Applies to all Darwin systems

{ config, lib, host, customLib, ... }:

{
  config = customLib.mkIfPlatform "darwin"
    {
      homebrew = {
        enable = true;

        casks = [
          "ghostty"
          "mattermost"
          "raycast"
          "notion"
          "spotify"
        ];

        onActivation = {
          cleanup = "zap";
          autoUpdate = true;
          upgrade = true;
        };
      };
    }
    host;
}
