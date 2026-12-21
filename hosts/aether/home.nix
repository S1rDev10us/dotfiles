{pkgs, ...}: {
  # nixpkgs.overlays = [
  #   (final: prev: {
  #     blender = prev.blender.override {
  #       config.cudaSupport = true;
  #       config.rocmSupport = false;
  #     };
  #   })
  # ];
  # unfreePackages = [pkgs.blender (pkg: pkg ? "meta" && pkg.meta ? "license" && lib.lists.all (license: license.shortName == "CUDA EULA") (lib.lists.toList pkg.meta.license))];
  programs.niri.extraRules = [
    # Why does the same monitor show up as different sometimes??
    (let
      display-settings = "{
          mode \"3840x1080@59.940\"
          layout {
            default-column-width { proportion 0.33333; }
            preset-column-widths {
              proportion 0.25
              proportion 0.33333
              proportion 0.5
            }
          }
        }";
    in ''
      output "Samsung Electric Company CJG9S H1AK500000" ${display-settings}
      output "Samsung Electric Company C49RG9x H4ZN101463" ${display-settings}
    '')

    ''
      output "eDP-1" {
        scale 1.0
      }

      spawn-at-startup "obsidian"
      spawn-at-startup "super-productivity"
    ''

    ''
      workspace "obsidian"
      window-rule {
        match app-id="md.obsidian.Obsidian"

        open-on-workspace "obsidian"
      }

      workspace "web"
      window-rule {
        match app-id="^firefox$"

        open-on-workspace "web"
      }
    ''
  ];
}
