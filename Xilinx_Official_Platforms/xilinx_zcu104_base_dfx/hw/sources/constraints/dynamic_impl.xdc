#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************

# Floorplanning (dynamic region implementation constraints)
# ------------------------------------------------------------------------------
# Note: Static region clkwiz_sysclks MMCM placement is locked into the static
# shell checkpoint by static_pblock_early.tcl during platform build.

# placeholder
# set_false_path -to [get_pins -hierarchical -filter {NAME =~ pfm_top_i/static_region/axi_intc_0/U0/INTC_CORE_I/*/D}]
