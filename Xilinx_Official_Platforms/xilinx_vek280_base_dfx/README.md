# Vitis Base DFX Platform for the VEK280 Board

***Version: 2025.2***

This platform provides a Dynamic Function eXchange (DFX) extensible embedded platform for the AMD Versal™ AI Edge VEK280 evaluation kit (`xcve2802-vsvh1760-2MP-e-S`), combining the 2025.2 `versal_dfx_platform:1.0` CED flow with high-bandwidth 3× LPDDR4 memory configuration (~80 GB/s usable / ~88.7 GB/s theoretical peak) and AIE-ML support.

## Platform Specification

### General Information

| Type | Value |
| :--- | :--- |
| Release Version | `xilinx_vek280_base_dfx_202520_1` |
| Vitis / Vivado Version | 2025.2 |
| Target Board | VEK280 (`xilinx.com:vek280:part0:1.2`, `xcve2802-vsvh1760-2MP-e-S`) |
| Board DTSI | `versal-vek280-revb` |

### Memory & 80 GB/s Bandwidth Architecture

VEK280 has **three** independent dual-channel 64-bit (`2 × 32-bit`) LPDDR4-3733 controllers totaling **12 GB** and **~88.7 GB/s theoretical peak (~80 GB/s usable)**:

| Bank (`sptag`) | Hardware Triplets | Capacity | Address Map | Interleaving | Theoretical Peak | NoC Ports |
| :--- | :--- | ---: | :--- | :--- | ---: | :--- |
| **`LPDDR0`** (`default_mem`) | Triplet 1 (`DDRMC_X0Y0`) | 4 GB | `0x0` (2 GB OS) + `0x8_8000_0000` (2 GB `no-map`) | Dual-channel (`4K_Bytes`) | **29.57 GB/s** | 28 `S_AXI_NOC` via 4 INI (`MC_0..MC_3`) |
| **`LPDDR12`** (`additional_mem`) | Triplets 2 & 3 (`DDRMC_X1Y0`, `DDRMC_X2Y0`) | 8 GB | `0x500_0000_0000` (8 GB `no-map`) | 2-MC (`128 B`) × Dual-channel (`256 B`) = 4-way | **59.14 GB/s** | 28 `S_AXI_NOC` via 4 INI (`MC_0..MC_3` × 2 MCs) |
| **Total** | **3 × Dual-Ch LPDDR4** | **12 GB** | | | **88.71 GB/s (~80 GB/s usable)** | **56 `S_AXI_NOC` ports** (19 PL `NOC_NMU512` sites) |

#### Achieving ~80 GB/s in Vitis Kernel Linking (`v++ -l`)
Because Versal `axi_noc` only supports power-of-2 controller interleaving (`1`, `2`, or `4` MCs), VEK280's 3 DDRMCs are organized as **1 MC (`LPDDR0`) + 2 interleaved MCs (`LPDDR12`)**. To saturate the full ~80 GB/s aggregate bandwidth:
1. Map ~2/3 of your kernel's wide (`512-bit`) `m_axi` bundles to **`LPDDR12`** (e.g., 4+ `512-bit @ 312.5 MHz` ports → ~53–59 GB/s across `trip2` + `trip3`).
2. Map ~1/3 of your kernel's wide (`512-bit`) `m_axi` bundles to **`LPDDR0`** (e.g., 2+ `512-bit @ 312.5 MHz` ports → ~26–29 GB/s on `trip1`).
3. Example `[connectivity]` snippet:
   ```ini
   [connectivity]
   sp=gemm_1.A:LPDDR12
   sp=gemm_1.B:LPDDR12
   sp=gemm_1.C:LPDDR0
   ```
   *(If you use multiple parallel `m_axi` ports per operand—e.g. 4 ports on `LPDDR12` and 2 ports on `LPDDR0`—`v++` distributes them across all 4 MC ports of each NoC instance and up to 19 PL `NOC_NMU512` sites.)*

### Reconfigurable Partition (`pblock_VitisRegion`)
`hw/data/pblock_vek280.xdc` expands the stock CED pblock into `CLOCKREGION_X0Y4:X1Y4` and `CLOCKREGION_X1Y2:X1Y3` (keeping static CIPS in `X0Y1..X0Y2`, static PL control/IRQ/decoupler in `X1Y1`, and all 3 DDRMCs in `Y0`):
- **LUTs / FFs**: 503,040 LUTs / 1,006,080 FFs (**96.61%** of `xcve2802`)
- **BRAM36 / URAM288 / DSP58**: 600 / 264 / 1,312 (**100%** of `xcve2802`)
- **AIE-ML**: 304 cores / 76 mem tiles / 38 columns (**100%**)
- **PL NoC**: 19/21 `NOC_NMU512` & `NOC_NSU512` (**90.48%**, 11 free PL NMUs beyond the 8 base INI ports)

### Clocks, Interrupts, and AIE-ML

| Configuration | Values |
| :--- | :--- |
| Kernel Clocks (`clk_wizard_0`) | `id=0`: 104.167 MHz, `id=1`: 156.25 MHz, **`id=2`: 312.5 MHz (default)**, `id=3`: 78.125 MHz, `id=4`: 208.33 MHz, `id=5`: 416.67 MHz, `id=6`: 625.0 MHz |
| Interrupts | 63 cascaded PL-to-PS interrupts |
| AI Engine-ML | Enabled (38 columns, 304 AIE-ML cores, 2 mem-tile rows, `S_AXI_AIE` exposed) |

## Build Instructions

Requires Vitis/Vivado 2025.2 with Versal AI Edge (`xcve2802`) device support and the extracted `xilinx-versal-common-v2025.2` image:

```bash
source <Vitis_2025.2>/settings64.sh
make all PREBUILT_LINUX_PATH=/path/to/xilinx-versal-common-v2025.2
```

To throttle Vivado synthesis/implementation job counts on lower-RAM machines:
```bash
VIVADO_SYNTH_JOBS=4 VIVADO_IMPL_JOBS=2 make all PREBUILT_LINUX_PATH=/path/to/xilinx-versal-common-v2025.2
```

Output platform:
`platform_repo/xilinx_vek280_base_dfx_202520_1/export/xilinx_vek280_base_dfx_202520_1/xilinx_vek280_base_dfx_202520_1.xpfm`
