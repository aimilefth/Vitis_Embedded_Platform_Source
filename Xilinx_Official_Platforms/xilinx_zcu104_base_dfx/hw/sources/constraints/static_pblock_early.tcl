#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2024 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
# Device-aware DFX floorplanning for ZCU104 (xczu7ev-ffvc1156-2-e)
#
# Queries the live xczu7ev clock region grid during implementation to:
#   1. Reserve the bottom-left corner around PS8 (including at least one static
#      MMCM site for static_region/base_clocking/clkwiz_sysclks).
#   2. Exclude PS8 and VCU hard-block clock regions from pblock_dynamic_region.
#   3. Assign the remaining contiguous fabric clock regions to
#      pblock_dynamic_region with SNAPPING_MODE ON.
#   4. Lock the static clkwiz_sysclks MMCM to a valid static MMCM site.

# Create and bind dynamic region pblock
if {[llength [get_pblocks -quiet pblock_dynamic_region]] == 0} {
  create_pblock pblock_dynamic_region
}
add_cells_to_pblock [get_pblocks pblock_dynamic_region] [get_cells -quiet [list pfm_top_i/dynamic_region]]

# Discover device clock region grid dimensions
set all_crs [get_clock_regions]
set max_col 0
set max_row 0
foreach cr $all_crs {
  set c [get_property COLUMN_INDEX $cr]
  set r [get_property ROW_INDEX $cr]
  if {$c > $max_col} { set max_col $c }
  if {$r > $max_row} { set max_row $r }
}

# Locate PS8 and VCU hard-block clock regions
set ps_sites  [get_sites -quiet -filter {SITE_TYPE =~ PS8*}]
if {[llength $ps_sites] > 0} {
  set ps_crs [get_clock_regions -quiet -of_objects $ps_sites]
} else {
  set ps_crs [list]
}

set vcu_sites [get_sites -quiet -filter {SITE_TYPE =~ VCU*}]
if {[llength $vcu_sites] > 0} {
  set vcu_crs [get_clock_regions -quiet -of_objects $vcu_sites]
} else {
  set vcu_crs [list]
}

set ps_max_col 0
set ps_max_row 2
if {[llength $ps_crs] > 0} {
  set ps_max_row 0
  foreach cr $ps_crs {
    set c [get_property COLUMN_INDEX $cr]
    set r [get_property ROW_INDEX $cr]
    if {$c > $ps_max_col} { set ps_max_col $c }
    if {$r > $ps_max_row} { set ps_max_row $r }
  }
}

# Reserve bottom-left corner around PS8 for static shell + PR isolation + MMCM
set static_c_end [expr {$ps_max_col + 1}]
if {$static_c_end >= $max_col} {
  set static_c_end [expr {$max_col - 1}]
}
set static_r_end $ps_max_row
if {$static_r_end >= $max_row} {
  set static_r_end [expr {$max_row - 1}]
}

# Ensure reserved static corner contains at least one MMCM site
set static_crs [list]
set static_mmcms [list]
while {1} {
  set static_crs [list]
  foreach cr $all_crs {
    set c [get_property COLUMN_INDEX $cr]
    set r [get_property ROW_INDEX $cr]
    if {$c <= $static_c_end && $r <= $static_r_end} {
      lappend static_crs $cr
    }
  }
  set static_mmcms [get_sites -quiet -of_objects $static_crs -filter {SITE_TYPE =~ *MMCM*}]
  if {[llength $static_mmcms] > 0} {
    break
  }
  if {$static_c_end < [expr {$max_col - 1}]} {
    incr static_c_end
  } elseif {$static_r_end < [expr {$max_row - 1}]} {
    incr static_r_end
  } else {
    break
  }
}

# Build dynamic clock region list: all CRs outside static corner, PS8, and VCU
set ps_names [list]
foreach cr $ps_crs { lappend ps_names [get_property NAME $cr] }
set vcu_names [list]
foreach cr $vcu_crs { lappend vcu_names [get_property NAME $cr] }

set dyn_cr_names [list]
foreach cr $all_crs {
  set name [get_property NAME $cr]
  set c [get_property COLUMN_INDEX $cr]
  set r [get_property ROW_INDEX $cr]
  if {$c <= $static_c_end && $r <= $static_r_end} { continue }
  if {[lsearch -exact $ps_names $name] >= 0}  { continue }
  if {[lsearch -exact $vcu_names $name] >= 0} { continue }
  if {[string match "CLOCKREGION_*" $name]} {
    lappend dyn_cr_names $name
  } else {
    lappend dyn_cr_names "CLOCKREGION_${name}"
  }
}

puts "INFO: (ZCU104 DFX) Device clock region grid: X0Y0..X${max_col}Y${max_row}"
puts "INFO: (ZCU104 DFX) Static region reserved corner: X0Y0..X${static_c_end}Y${static_r_end}"
puts "INFO: (ZCU104 DFX) Excluded VCU clock regions: $vcu_names"
puts "INFO: (ZCU104 DFX) Assigning pblock_dynamic_region clock regions: $dyn_cr_names"

if {[llength $dyn_cr_names] > 0} {
  resize_pblock [get_pblocks pblock_dynamic_region] -add $dyn_cr_names
}
set_property SNAPPING_MODE ON [get_pblocks pblock_dynamic_region]

# Lock static base_clocking MMCM inside the static region (prefer highest-Y site near boundary)
set mmcm_cell [get_cells -quiet pfm_top_i/static_region/base_clocking/clkwiz_sysclks/inst/mmcme4_adv_inst]
if {[llength $mmcm_cell] > 0 && [llength $static_mmcms] > 0} {
  set mmcm_site_names [list]
  foreach s $static_mmcms { lappend mmcm_site_names [get_property NAME $s] }
  set sorted_mmcms [lsort -dictionary $mmcm_site_names]
  set chosen_mmcm [lindex $sorted_mmcms end]
  puts "INFO: (ZCU104 DFX) Locking static clkwiz_sysclks MMCM to $chosen_mmcm"
  set_property BEL MMCM $mmcm_cell
  set_property LOC $chosen_mmcm $mmcm_cell
}
