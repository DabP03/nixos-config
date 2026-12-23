# Standalone disko config for the laptop (used with the disko CLI when
# building with an alternate store, e.g. a USB):
#   sudo nix --store /mnt/usb/nix-store run github:nix-community/disko/latest \
#     -- --mode destroy,format,mount ./disko.nix
# (The NixOS config uses the same layout via disko.nixosModules.disko.)
{
  disko.devices = {
    disk = {
      main = {
        device = "/dev/nvme0n1";
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              type = "EF00";
              size = "500M";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              end = "-16G";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
            swap = {
              size = "16G";
              content = {
                type = "swap";
              };
            };
          };
        };
      };
    };
  };
}
