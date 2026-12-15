{
  pkgs,
  lib,
  ...
}: {
  programs.helix = {
    enable = true;
    defaultEditor = true;
    settings = lib.importTOML ../../../resources/helix/config.toml;
    languages = lib.importTOML ../../../resources/helix/languages.toml;
    ignores = [
      "target"
      "node_modules"
    ];
    extraPackages = with pkgs; [
      alejandra
      csharpier
      lldb
      nil
      omnisharp-roslyn
      prettier
      ripgrep
      taplo
    ];
  };
}
