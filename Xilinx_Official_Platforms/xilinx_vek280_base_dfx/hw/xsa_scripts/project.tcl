#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
# Project setup for xilinx_vek280_base_dfx (Versal AI Edge VEK280, xcve2802)

set list_projs [get_projects -quiet]
if { $list_projs eq "" } {
  # Locate XilinxBoardStore & XilinxCEDStore across both 2025.2 unified and legacy layouts
  set board_repos [list]
  foreach cand [list \
    "$::env(XILINX_VIVADO)/data/xhub/boards/XilinxBoardStore/boards/Xilinx" \
    [file normalize "$::env(XILINX_VIVADO)/../data/xhub/boards/XilinxBoardStore/boards/Xilinx"] \
  ] {
    if {[file isdirectory $cand] && [lsearch -exact $board_repos $cand] == -1} {
      lappend board_repos $cand
    }
  }
  if {[llength $board_repos] > 0} {
    set_param board.repoPaths $board_repos
  }

  set ced_repos [list]
  foreach cand [list \
    "$::env(XILINX_VIVADO)/data/xhub/ced/XilinxCEDStore" \
    [file normalize "$::env(XILINX_VIVADO)/../data/xhub/ced/XilinxCEDStore"] \
  ] {
    if {[file isdirectory $cand] && [lsearch -exact $ced_repos $cand] == -1} {
      lappend ced_repos $cand
    }
  }
  if {[llength $ced_repos] > 0} {
    set_param ced.repoPaths $ced_repos
  }

  set projName "my_project"
  set my_board [get_board_parts xilinx.com:vek280:part0:* -latest_file_version]
  if {$my_board eq ""} {
    error "ERROR: VEK280 board part (xilinx.com:vek280:part0:*) not found in board.repoPaths=$board_repos. Verify Versal AI Edge device support is installed."
  }
  puts "INFO: (VEK280 DFX) Using board part: $my_board"
  create_project $projName ./$projName -part [get_property PART_NAME [get_board_parts $my_board]]
  set_property board_part $my_board [current_project]
}

# Get Platform Name and Version
set PLATFORM_NAME [lindex $argv 0]
set VER [lindex $argv 1]

# Top-level BD design name
variable design_name
set design_name vitis_design
create_bd_design $design_name

# Use SystemC TLM models for Versal CIPS, NoC, and AIE-ML in hw_emu
set_property PREFERRED_SIM_MODEL "tlm" [current_project]
