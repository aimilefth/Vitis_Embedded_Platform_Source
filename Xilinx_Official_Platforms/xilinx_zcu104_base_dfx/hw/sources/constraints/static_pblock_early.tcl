#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2024 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
# High-utilization DFX floorplanning for ZCU104 (xczu7ev-ffvc1156-2-e)
#
# Device clock region grid (4x6 = 24 CRs, X0Y0..X3Y5):
#   Row Y5:  [X0Y5: DYN (full)]          [X1Y5: DYN (full)]               [X2Y5: DYN (full)] [X3Y5: DYN (full)]
#   Row Y4:  [X0Y4: MMCM_X0Y4 | DYN PL]  [X1Y4: DYN (full)]               [X2Y4: DYN (full)] [X3Y4: DYN (full)]
#   Row Y3:  [X0Y3: PS8 (STAT)]          [X1Y3: SLICE_X48..51 | DYN+URAM] [X2Y3: DYN (full)] [X3Y3: DYN (full)]
#   Row Y2:  [X0Y2: PS8 (STAT)]          [X1Y2: SLICE_X48..51 | DYN+URAM] [X2Y2: DYN (full)] [X3Y2: DYN | CFG | DYN]
#   Row Y1:  [X0Y1: PS8 (STAT)]          [X1Y1: SLICE_X48..51 | DYN+URAM] [X2Y1: DYN (full)] [X3Y1: DYN (full)]
#   Row Y0:  [X0Y0: VCU (STAT)]          [X1Y0: DYN (full, +16 URAM)]     [X2Y0: DYN (full)] [X3Y0: DYN (full)]
#
# Static region (~2.5k LUTs / ~5k FFs / 0 BRAM / 0 DSP / 0 URAM) only reserves:
#   - X0Y0..X0Y3 (VCU + PS8 hard blocks)
#   - MMCM_X0Y4 + CMT/BUFGCE left edge of X0Y4 (base_clocking)
#   - SLICE_X48..X51 across Y60..Y239 (720 slices = 5,760 LUTs, 11,520 FFs)
#     immediately adjacent to PS8_X0Y0 for static interconnects & PR isolation
#   - Narrow CONFIG_SITE_X0Y0 strip in X3Y2 for static debug_bridge_xvc BSCANE2
#
# Dynamic region receives ~96% of LUTs/FFs, ~96% of BRAMs (300/312), ~96% of
# DSPs (1656/1728), and 100% of URAMs (96/96).

if {[llength [get_pblocks -quiet pblock_dynamic_region]] == 0} {
  create_pblock pblock_dynamic_region
}
add_cells_to_pblock [get_pblocks pblock_dynamic_region] [get_cells -quiet [list pfm_top_i/dynamic_region]]

# 1. Full PL clock regions
resize_pblock [get_pblocks pblock_dynamic_region] -add { \
  CLOCKREGION_X0Y5:CLOCKREGION_X0Y5 \
  CLOCKREGION_X1Y0:CLOCKREGION_X1Y0 \
  CLOCKREGION_X1Y4:CLOCKREGION_X1Y5 \
  CLOCKREGION_X2Y0:CLOCKREGION_X2Y5 \
  CLOCKREGION_X3Y0:CLOCKREGION_X3Y1 \
  CLOCKREGION_X3Y3:CLOCKREGION_X3Y5 \
}

# 2. Sub-CR X0Y4: all PL fabric & unused HDIO column right of static MMCM_X0Y4
resize_pblock [get_pblocks pblock_dynamic_region] -add { \
  SLICE_X1Y240:SLICE_X41Y299 \
  RAMB36_X0Y48:RAMB36_X0Y59 \
  RAMB18_X0Y96:RAMB18_X0Y119 \
  DSP48E2_X0Y96:DSP48E2_X1Y119 \
  IOB_X1Y208:IOB_X1Y245 \
  HDIO_VREF_X0Y0:HDIO_VREF_X0Y0 \
  HDIOLOGIC_S_X0Y0:HDIOLOGIC_S_X0Y11 \
  HDIOLOGIC_M_X0Y0:HDIOLOGIC_M_X0Y11 \
  HDIOBDIFFINBUF_X0Y0:HDIOBDIFFINBUF_X0Y11 \
  HDIO_BIAS_X0Y0:HDIO_BIAS_X0Y0 \
  BUFGCE_HDIO_X0Y0:BUFGCE_HDIO_X1Y1 \
}

# 3. Sub-CR X1Y1..X1Y3: everything right of static SLICE_X48..X51 strip (recovers all 48 URAMs, 36 BRAMs, 216 DSPs, 20k LUTs)
resize_pblock [get_pblocks pblock_dynamic_region] -add { \
  SLICE_X52Y60:SLICE_X65Y239 \
  RAMB36_X1Y12:RAMB36_X1Y47 \
  RAMB18_X1Y24:RAMB18_X1Y95 \
  DSP48E2_X4Y24:DSP48E2_X6Y95 \
  URAM288_X0Y16:URAM288_X0Y63 \
}

# 4. Sub-CR X3Y2: split cleanly around CONFIG_SITE_X0Y0 (required by static debug_bridge_xvc BSCANE2)
resize_pblock [get_pblocks pblock_dynamic_region] -add { \
  SLICE_X89Y120:SLICE_X97Y179 \
  SLICE_X103Y120:SLICE_X111Y179 \
  RAMB36_X4Y24:RAMB36_X4Y35 \
  RAMB18_X4Y48:RAMB18_X4Y71 \
  DSP48E2_X12Y48:DSP48E2_X13Y71 \
  GTHE4_COMMON_X0Y2:GTHE4_COMMON_X0Y2 \
  GTHE4_CHANNEL_X0Y8:GTHE4_CHANNEL_X0Y11 \
  BUFG_GT_X0Y48:BUFG_GT_X0Y71 \
  BUFG_GT_SYNC_X0Y30:BUFG_GT_SYNC_X0Y44 \
}

set_property SNAPPING_MODE ON [get_pblocks pblock_dynamic_region]

# Prevent static cells from straying into narrow snapped edges/islands (timing & routability)
set_property PROHIBIT 1 [get_sites -range SLICE_X0Y240:SLICE_X0Y299]
set_property PROHIBIT 1 [get_sites -range SLICE_X98Y120:SLICE_X102Y179]

# Lock static base_clocking MMCM to MMCM_X0Y4 (left CMT edge of CLOCKREGION_X0Y4)
set mmcm_cell [get_cells -quiet pfm_top_i/static_region/base_clocking/clkwiz_sysclks/inst/mmcme4_adv_inst]
if {[llength $mmcm_cell] > 0} {
  puts "INFO: (ZCU104 DFX) Locking static clkwiz_sysclks MMCM to MMCM_X0Y4 (CLOCKREGION_X0Y4)"
  set_property BEL MMCM $mmcm_cell
  set_property LOC MMCM_X0Y4 $mmcm_cell
}
