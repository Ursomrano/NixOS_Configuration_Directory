# PC-specific configuration
{ config, lib, pkgs, ... }:

with lib;

{
	options.PC.enable = mkOption {
		type = types.bool;
		default = true;
		description = "Enable PC-specific configuration (GPU, etc.)";
	};

	config = mkIf config.PC.enable {
		networking.hostName = "NixOS-PC";
		environment.sessionVariables.LIBVA_DRIVER_NAME = "nvidia";

		# X server and Nvidia settings
		services.xserver = {
			videoDrivers = [ "nvidia" "modesetting" ];
		};
		hardware = {
			nvidia = {
				# The open module is forced onto the GSP firmware path. The
				# recurring freeze-after-boot cluster is nvidia-drm reporting
				# "Flip event timeout on head 0", so we drop back to the
				# proprietary module (non-GSP path) to test that hypothesis.
				open = false;
				modesetting.enable = true;
				nvidiaSettings = true;
				nvidiaPersistenced = true;
				package = config.boot.kernelPackages.nvidiaPackages.latest;
				videoAcceleration = true;

				# nvidia-drm ships vblank notifications disabled by default.
				# Enable them so the compositor gets proper flip/vblank
				# completion events instead of waiting out the flip timeout.
				moduleParams.nvidia-drm.vblank = 1;

				# No power/heat cost: NVIDIA's README says that on a desktop
				# GPU, DynamicPowerManagement=0x03 (the current default)
				# already disables runtime D3, and nvidia-persistenced with
				# UVM disables it anyway. 0x00 also disables RTD3, so this is
				# purely a behaviour change, not a power regression.
				moduleParams.nvidia.NVreg_DynamicPowerManagement = 0;
			};
			graphics = {
				enable = true;
				enable32Bit = true;
			};
		};

		# The Radeon 610M iGPU (0000:16:00.0) never initializes on this board --
		# amdgpu fails its PSP/SDMA firmware upload on every boot and leaves a
		# kernel WARN in amdgpu_vram_mgr_fini. The display is driven by the RTX
		# 4070, so just don't load the driver at all.
		boot.blacklistedKernelModules = [ "amdgpu" ];

		# 1TB music drive (exFAT "exFAT_Part") for the SUPER+M fooyin keybind. In fstab, not udisksctl:
		# with no auth agent installed udisks2 hangs forever. By UUID, in-kernel exfat (not the old NTFS /dev/sdb1).
		boot.kernelModules = [ "exfat" ];
		fileSystems."/run/media/ursomrano71/exFAT_Part" = {
			device = "/dev/disk/by-uuid/78E6-E813";
			fsType = "exfat";
			options = [
				"uid=1000"
				"gid=100"
				"umask=0022"
				"users"
				"nofail"
				"noatime"
				"x-systemd.device-timeout=10s"
			];
		};

		# PC-only packages
		home-manager.users.ursomrano71 = {
			home.packages = with pkgs; [
				(pkgs.writeShellScriptBin "blender" ''
            				export WAYLAND_DISPLAY=0
            				exec ${pkgs.blender}/bin/blender "$@"
        			'')				
				whipper
			];
		};
		environment.systemPackages = with pkgs; [
  			#stuff		
		];
	};
}
