#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
# Block Design creation for xilinx_vek280_base_dfx (2025.2)
#
# Memory architecture (VEK280 has 3 dual-channel 64-bit LPDDR4-3733 controllers
# totaling 12 GB and ~88.7 GB/s peak / ~80 GB/s usable aggregate bandwidth):
#   - default_mem   (trip1, 4 GB,  1 DDRMC = ~29.6 GB/s peak) -> sptag "LPDDR0"
#       * Dual-channel interleaved (CH0 + CH1, 4K_Bytes)
#       * 4 INI ports (S04..S07_INI -> MC_0..MC_3) to VitisRegion/LPDDRNoC0
#   - additional_mem (trip2+trip3, 8 GB, 2 DDRMCs = ~59.1 GB/s peak) -> sptag "LPDDR12"
#       * 2-controller interleaved (128B) + dual-channel interleaved (256B)
#       * Every 512B stripes across all 4 x 32-bit LPDDR4 channels
#       * 4 INI ports (S04..S07_INI -> MC_0..MC_3 across both MCs) to VitisRegion/LPDDRNoC1
#   - Aggregate across LPDDR0 + LPDDR12: ~88.7 GB/s raw peak (~80 GB/s usable)
#     with 28 S_AXI_NOC ports exposed on LPDDRNoC0 and 28 on LPDDRNoC1.

set_property board_part [get_board_parts xilinx.com:vek280:part0:* -latest_file_version] [current_project]

proc assign_bdc_apertures {rm_bd top_bd bdc_cell} {
  set old_bd [current_bd_design]
  open_bd_design ${rm_bd}
  set aps [dict create]
  foreach x [get_bd_intf_ports] {
    set apertures [get_property -quiet APERTURES ${x}]
    if {[string length ${apertures}] > 0} {
      dict set aps [::bd::utils::get_short_name ${x}] ${apertures}
    }
  }
  open_bd_design ${top_bd}
  foreach {intf apertures} ${aps} {
    set_property APERTURES ${apertures} [get_bd_intf_pins [get_bd_cells ${bdc_cell}]/${intf}]
  }
  current_bd_design ${old_bd}
}

# Instantiate official 2025.2 Versal DFX CED for VEK280 with:
#   - All 3 LPDDR4 controllers enabled (Include_DDR=true + Include_LPDDR=true -> 12 GB, ~80 GB/s)
#   - AIE-ML enabled (Include_AIE=true -> 304 AIE-ML cores, 38 columns)
#   - 63 cascaded interrupts (IRQS=63)
#   - 7 synchronous kernel clocks matching xilinx_vck190_base_dfx (default: clk_out3 = 312.5 MHz)
instantiate_example_design -template xilinx.com:design:versal_dfx_platform:1.0 -design vitis_design -options { \
  Clock_Options.VALUE {clk_out1 104.167 0 false clk_out2 156.250 1 false clk_out3 312.500 2 true clk_out4 78.125 3 false clk_out5 208.330 4 false clk_out6 416.670 5 false clk_out7 625.000 6 false} \
  Include_AIE.VALUE true \
  Include_DDR.VALUE true \
  Include_LPDDR.VALUE true \
  IRQS.VALUE 63 \
}

# ------------------------------------------------------------------------------
# High-Bandwidth (~80 GB/s) LPDDR4 Interleaving & NoC QoS Optimization
# ------------------------------------------------------------------------------
open_bd_design [get_files vitis_design.bd]

# 1. default_mem (Triplet 1, 4 GB, Dual-channel 64-bit LPDDR4-3733 = ~29.6 GB/s peak)
#    Explicitly enable channel interleaving (Vivado axi_noc defaults to false on VEK280)
puts "INFO: (VEK280 DFX) Enabling dual-channel interleaving and high-BW NoC QoS on default_mem (LPDDR0)"
set_property -dict [list \
  CONFIG.MC_CHANNEL_INTERLEAVING {true} \
  CONFIG.MC_CH_INTERLEAVING_SIZE {4K_Bytes} \
] [get_bd_cells /default_mem]

# Keep PS CIPS traffic lightweight (4 x 256 MB/s R+W = 1,024 MB/s) and reserve
# strong QoS headroom for VitisRegion PL/AIE accelerators (4 x 5,000 MB/s R+W = 20 GB/s;
# 21 GB/s total = 71% of 29.57 GB/s single-DDRMC peak, safe for validate_noc).
for {set i 0} {$i < 4} {incr i} {
  set_property -dict [list \
    CONFIG.CONNECTIONS "MC_${i} { read_bw {128} write_bw {128} read_avg_burst {4} write_avg_burst {4} }" \
  ] [get_bd_intf_pins /default_mem/S0${i}_INI]
  set p [expr {$i + 4}]
  set_property -dict [list \
    CONFIG.INI_STRATEGY {load} \
    CONFIG.CONNECTIONS "MC_${i} { read_bw {2500} write_bw {2500} read_avg_burst {16} write_avg_burst {16} }" \
  ] [get_bd_intf_pins /default_mem/S0${p}_INI]
}

# 2. additional_mem (Triplets 2 & 3, 8 GB, 2x Dual-channel 64-bit LPDDR4-3733 = ~59.1 GB/s peak)
#    Enable BOTH 2-controller interleaving (128B across trip2/trip3) AND dual-channel
#    interleaving (256B across CH0/CH1) so every 512B stripes across all 4 x 32-bit channels.
puts "INFO: (VEK280 DFX) Enabling 4-way (2-MC x 2-CH) interleaving and high-BW NoC QoS on additional_mem (LPDDR12)"
set_property -dict [list \
  CONFIG.MC_INTERLEAVE_SIZE {128} \
  CONFIG.MC_CHANNEL_INTERLEAVING {true} \
  CONFIG.MC_CH_INTERLEAVING_SIZE {256_Bytes} \
] [get_bd_cells /additional_mem]

# Keep PS CIPS traffic lightweight (1,024 MB/s total) and reserve 4 x 10,000 MB/s R+W = 40 GB/s
# for VitisRegion PL/AIE accelerators (41 GB/s total = 69% of 59.14 GB/s dual-DDRMC peak).
for {set i 0} {$i < 4} {incr i} {
  set_property -dict [list \
    CONFIG.CONNECTIONS "MC_${i} { read_bw {128} write_bw {128} read_avg_burst {4} write_avg_burst {4} }" \
  ] [get_bd_intf_pins /additional_mem/S0${i}_INI]
  set p [expr {$i + 4}]
  set_property -dict [list \
    CONFIG.INI_STRATEGY {load} \
    CONFIG.CONNECTIONS "MC_${i} { read_bw {5000} write_bw {5000} read_avg_burst {16} write_avg_burst {16} }" \
  ] [get_bd_intf_pins /additional_mem/S0${p}_INI]
}

# 3. Update VitisRegion PFM_NAME and fix LPDDR0 DDR_LOW1 aperture (AR76830:
#    for 4 GB LPDDR4, DDR_LOW1 must map at 0x8_8000_0000..0x8_FFFF_FFFF so
#    bit 31 = 1 and does not alias DDR_LOW0 at 0x0..0x7FFF_FFFF).
open_bd_design [get_files VitisRegion.bd]
for {set i 0} {$i < 4} {incr i} {
  set_property APERTURES {{0x0 2G} {0x8_8000_0000 2G}} [get_bd_intf_ports LPDDR0_${i}]
}
if {[info exists PLATFORM_NAME] && $PLATFORM_NAME ne "" && [info exists VER] && $VER ne ""} {
  set_property PFM_NAME "xilinx.com:xd:${PLATFORM_NAME}:${VER}" [get_files VitisRegion.bd]
}
validate_bd_design
save_bd_design

# 4. Sync BDC apertures and validate top-level BD
open_bd_design [get_files vitis_design.bd]
assign_bdc_apertures [get_files VitisRegion.bd] [get_files vitis_design.bd] VitisRegion
upgrade_bd_cells [get_bd_cells VitisRegion]

validate_bd_design
save_bd_design

# 5. Replace CED-imported pblock_vek280.xdc with our expanded Maximum-coverage
#    pblock_vek280.xdc (adds CLOCKREGION_X0Y4:X1Y4 and X1Y2:X1Y3 -> 96.61% LUTs/FFs,
#    100% BRAM/URAM/DSP58/AIE-ML, 19/21 PL NOC_NMU512/NOC_NSU512; static PL in X1Y1).
set custom_pblock [file normalize "[file dirname [info script]]/../data/pblock_vek280.xdc"]
if {[file exists $custom_pblock]} {
  set old_pblocks [get_files -quiet -of_objects [get_filesets constrs_1] *pblock*.xdc]
  if {[llength $old_pblocks] > 0} {
    remove_files -fileset constrs_1 $old_pblocks
  }
  import_files -fileset constrs_1 -force -norecurse $custom_pblock
  puts "INFO: (VEK280 DFX) Installed expanded pblock constraint: $custom_pblock"
} else {
  error "ERROR: Custom pblock constraint file not found: $custom_pblock"
}

update_compile_order -fileset sim_1
update_compile_order -fileset sources_1
