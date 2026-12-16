# Drivers de gráfica. Cada host elige el suyo en hosts/<host>/configuration.nix:
#
#   mono.gpu.driver = "amd";            # Radeon (dedicada o integrada en Ryzen)
#   mono.gpu.driver = "intel";          # Intel integrada (Iris Xe, UHD, Arc)
#   mono.gpu.driver = "nvidia";         # solo NVIDIA (PC de sobremesa)
#   mono.gpu.driver = "amd-nvidia";     # portátil híbrido Ryzen + NVIDIA (PRIME)
#   mono.gpu.driver = "intel-nvidia";   # portátil híbrido Intel + NVIDIA (PRIME)
#   mono.gpu.driver = "auto";           # por defecto: solo Mesa (vale para AMD/Intel/VM)
#
# En los híbridos la integrada mueve el escritorio y la NVIDIA solo se enciende
# para lo que lances con `nvidia-offload` (en Steam: `nvidia-offload %command%`).
# Hay que indicar los Bus ID de las dos gráficas (mira mono.gpu.prime más abajo).
{ config, lib, pkgs, ... }:

let
  cfg = config.mono.gpu;
  d = cfg.driver;

  usaAmd    = d == "amd"   || d == "amd-nvidia";
  usaIntel  = d == "intel" || d == "intel-nvidia";
  usaNvidia = d == "nvidia" || d == "amd-nvidia" || d == "intel-nvidia";
  hibrido   = d == "amd-nvidia" || d == "intel-nvidia";
  tieneIds  = cfg.prime.igpuBusId != "" && cfg.prime.nvidiaBusId != "";
  avisoIds  = "mono.gpu: en un portátil híbrido hay que poner mono.gpu.prime.igpuBusId y mono.gpu.prime.nvidiaBusId. Sácalos con: lspci -D | grep -E 'VGA|3D|Display' y conviértelos de hexadecimal a decimal, p. ej. 0000:65:00.0 -> PCI:101:0:0";
in
{
  options.mono.gpu = {
    driver = lib.mkOption {
      type = lib.types.enum [ "auto" "amd" "intel" "nvidia" "amd-nvidia" "intel-nvidia" ];
      default = "auto";
      description = "Qué gráfica(s) tiene el equipo.";
    };

    nvidiaOpen = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Módulos de kernel abiertos de NVIDIA. Obligatorios en RTX 50 (Blackwell)
        y recomendados desde las RTX 20 (Turing). Pon false solo para GTX 10 o anteriores.
      '';
    };

    prime = {
      igpuBusId = lib.mkOption {
        type = lib.types.str;
        default = "";
        example = "PCI:101:0:0";
        description = "Bus ID de la integrada (AMD o Intel), formato PCI:bus:dispositivo:función en decimal.";
      };
      nvidiaBusId = lib.mkOption {
        type = lib.types.str;
        default = "";
        example = "PCI:1:0:0";
        description = "Bus ID de la NVIDIA, formato PCI:bus:dispositivo:función en decimal.";
      };
    };
  };

  config = lib.mkMerge [
    # Común a todas: Mesa/Vulkan y librerías de 32 bits (Steam y Proton las necesitan)
    {
      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };
      environment.systemPackages = with pkgs; [
        mesa-demos      # glxinfo / eglinfo: ver qué gráfica se está usando
        vulkan-tools    # vulkaninfo
        nvtopPackages.full  # monitor de uso de GPU (AMD, Intel y NVIDIA)
      ];
    }

    (lib.mkIf usaAmd {
      # Cargar amdgpu en el initrd: pantalla a resolución nativa desde el arranque
      hardware.amdgpu.initrd.enable = true;
      environment.systemPackages = [ pkgs.lact ];  # ajustes y curvas de ventilador AMD
    })

    (lib.mkIf usaIntel {
      hardware.graphics.extraPackages = with pkgs; [
        intel-media-driver   # aceleración de vídeo (VA-API) en Intel modernas
        vpl-gpu-rt           # Quick Sync en Intel 11.ª gen y posteriores
      ];
      environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";
    })

    (lib.mkIf usaNvidia {
      # El driver de NVIDIA a veces tarda en soportar el kernel más nuevo (el de
      # modules/common.nix): si tras un `nix flake update` no lo soporta, nixpkgs
      # lo marca como roto y aquí se usa el kernel LTS para que el sistema siga
      # construyendo. Cuando el driver se ponga al día, vuelve solo al nuevo.
      boot.kernelPackages = lib.mkOverride 90 (
        let nv = pkgs.linuxPackages_latest.nvidiaPackages.stable; in
        if (nv.meta.broken or false) || (cfg.nvidiaOpen && (nv.open.meta.broken or false))
        then pkgs.linuxPackages
        else pkgs.linuxPackages_latest);

      # Aunque uses Wayland, esta línea es la que carga el driver propietario
      services.xserver.videoDrivers = [ "nvidia" ];

      hardware.nvidia = {
        package = config.boot.kernelPackages.nvidiaPackages.stable;
        open = cfg.nvidiaOpen;
        modesetting.enable = true;   # necesario para Wayland (niri, Plasma)
        nvidiaSettings = true;
        # Guarda la VRAM al suspender: evita imagen corrupta al volver
        powerManagement.enable = true;
      };

      # Aceleración de vídeo por VA-API (navegador, mpv) en la NVIDIA
      hardware.graphics.extraPackages = [ pkgs.nvidia-vaapi-driver ];
    })

    (lib.mkIf (d == "nvidia") {
      environment.sessionVariables = {
        LIBVA_DRIVER_NAME = "nvidia";
        GBM_BACKEND = "nvidia-drm";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      };
    })

    # Sin los Bus ID la configuración se construye sin PRIME (para poder
    # comprobarla), avisa y no se deja aplicar ni instalar hasta ponerlos.
    (lib.mkIf (hibrido && !tieneIds) {
      warnings = [ avisoIds ];
      system.preSwitchChecks.monoGpuPrime = ''
        echo "${avisoIds}"
        exit 1
      '';
    })

    (lib.mkIf (hibrido && tieneIds) {
      hardware.nvidia = {
        # Apaga la NVIDIA cuando no se usa (más batería y menos calor)
        powerManagement.finegrained = true;
        prime = {
          offload = {
            enable = true;
            enableOffloadCmd = true;   # crea el comando `nvidia-offload`
          };
          nvidiaBusId = cfg.prime.nvidiaBusId;
          amdgpuBusId = lib.mkIf (d == "amd-nvidia") cfg.prime.igpuBusId;
          intelBusId  = lib.mkIf (d == "intel-nvidia") cfg.prime.igpuBusId;
        };
      };
    })
  ];
}
