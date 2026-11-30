#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************

set impl_threads 1
if {[info exists ::env(VIVADO_IMPL_THREADS)] && $::env(VIVADO_IMPL_THREADS) ne ""} {
  set impl_threads $::env(VIVADO_IMPL_THREADS)
}
set_param general.maxThreads $impl_threads

launch_runs impl_1 -to_step write_bitstream -jobs 1
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] ne "100%"} {
  error "ERROR: impl_1 failed"
}
set child_impl_runs [get_runs -quiet child_*]
foreach { impl_run } $child_impl_runs {
  set_property GEN_FULL_BITSTREAM 1 [get_runs $impl_run]
  launch_runs $impl_run -to_step write_bitstream -jobs 1
  wait_on_run $impl_run
  if {[get_property PROGRESS [get_runs $impl_run]] ne "100%"} {
    error "ERROR: $impl_run failed"
  }
}
