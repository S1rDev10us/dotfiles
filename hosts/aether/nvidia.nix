{
  config,
  lib,
  ...
}: {
  unfreePackages = [
    config.boot.kernelPackages.nvidia_x11
    "nvidia-settings"
    # CUDA support (below)
    (pkg: pkg ? "meta" && pkg.meta ? "license" && lib.lists.all (license: license.shortName == "CUDA EULA") (lib.lists.toList pkg.meta.license))
    "cudnn"
  ];
  nixpkgs.overlays = [
    (final: prev: {
      btop = prev.btop.override {cudaSupport = true;};
    })
  ];
}
