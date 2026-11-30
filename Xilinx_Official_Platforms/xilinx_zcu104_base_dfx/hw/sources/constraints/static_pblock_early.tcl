#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
# Verified DFX floorplanning for ZCU104 (xczu7ev-ffvc1156-2-e)
#
# Device clock region grid (4x6 = 24 CRs, X0Y0..X3Y5):
#   Row Y5:  [X0Y5: DYN, MMCM_X0Y5]  [X1Y5: DYN]  [X2Y5: DYN, MMCM_X1Y5]  [X3Y5: DYN]
#   Row Y4:  [X0Y4: STAT, MMCM_X0Y4] [X1Y4: DYN]  [X2Y4: DYN, MMCM_X1Y4]  [X3Y4: DYN]
#   Row Y3:  [X0Y3: PS8 (STAT)]      [X1Y3: STAT] [X2Y3: DYN, MMCM_X1Y3]  [X3Y3: DYN]
#   Row Y2:  [X0Y2: PS8 (STAT)]      [X1Y2: STAT] [X2Y2: STAT (CONFIG)]   [X3Y2: DYN]
#   Row Y1:  [X0Y1: PS8 (STAT)]      [X1Y1: STAT] [X2Y1: DYN, MMCM_X1Y1]  [X3Y1: DYN]
#   Row Y0:  [X0Y0: VCU (STAT)]      [X1Y0: STAT] [X2Y0: DYN, MMCM_X1Y0]  [X3Y0: DYN]
#
# Static region reserves X0Y0..X0Y4 (VCU, PS8, MMCM_X0Y4), X1Y0..X1Y3 (static
# interconnects & PR isolation adjacent to PS8), and CONFIG_SITE_X0Y0's CR
# (X2Y2, required by static debug_bridge_xvc BSCANE2).
# Dynamic region receives 14 contiguous PL clock regions (~70% of PL fabric).

if {[llength [get_pblocks -quiet pblock_dynamic_region]] == 0} {
  create_pblock pblock_dynamic_region
}
add_cells_to_pblock [get_pblocks pblock_dynamic_region] [get_cells -quiet [list pfm_top_i/dynamic_region]]

resize_pblock [get_pblocks pblock_dynamic_region] -add {CLOCKREGION_X2Y0:CLOCKREGION_X3Y5 CLOCKREGION_X1Y4:CLOCKREGION_X1Y5 CLOCKREGION_X0Y5:CLOCKREGION_X0Y5}

# Exclude CONFIG_SITE_X0Y0's clock region (CLOCKREGION_X2Y2) so static debug_bridge_xvc BSCANE2 can be placed
set cfg_sites [get_sites -quiet CONFIG_SITE_X0Y0]
if {[llength $cfg_sites] > 0} {
  set cfg_crs [get_clock_regions -quiet -of_objects $cfg_sites]
  set cfg_cr_names [list]
  foreach cr $cfg_crs {
    set nm [get_property NAME $cr]
    if {[string match "CLOCKREGION_*" $nm]} {
      lappend cfg_cr_names $nm
    } else {
      lappend cfg_cr_names "CLOCKREGION_${nm}"
    }
  }
  if {[llength $cfg_cr_names] > 0} {
    puts "INFO: (ZCU104 DFX) Excluding CONFIG_SITE_X0Y0 clock region(s) from pblock_dynamic_region: $cfg_cr_names"
    resize_pblock [get_pblocks pblock_dynamic_region] -remove $cfg_cr_names
  }
}

set_property SNAPPING_MODE ON [get_pblocks pblock_dynamic_region]

# Lock static base_clocking MMCM to MMCM_X0Y4 (inside static CLOCKREGION_X0Y4)
set mmcm_cell [get_cells -quiet pfm_top_i/static_region/base_clocking/clkwiz_sysclks/inst/mmcme4_adv_inst]
if {[llength $mmcm_cell] > 0} {
  puts "INFO: (ZCU104 DFX) Locking static clkwiz_sysclks MMCM to MMCM_X0Y4 (CLOCKREGION_X0Y4)"
  set_property BEL MMCM $mmcm_cell
  set_property LOC MMCM_X0Y4 $mmcm_cell
}
