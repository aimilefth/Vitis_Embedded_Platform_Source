#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2024 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************

# Safe defaults for 16 GB RAM hosts (~3.5 GB peak with -jobs 1).
# Override on larger machines, e.g.: VIVADO_JOBS=8 VIVADO_MAX_THREADS=8 make all
set synth_jobs 1
if {[info exists ::env(VIVADO_JOBS)] && $::env(VIVADO_JOBS) ne ""} {
  set synth_jobs $::env(VIVADO_JOBS)
}
set max_threads 2
if {[info exists ::env(VIVADO_MAX_THREADS)] && $::env(VIVADO_MAX_THREADS) ne ""} {
  set max_threads $::env(VIVADO_MAX_THREADS)
}
set_param general.maxThreads $max_threads

update_compile_order -fileset sources_1
update_compile_order -fileset sim_1
generate_target all [get_files pfm_top.bd]
launch_runs synth_1 -jobs $synth_jobs
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] ne "100%"} {
  error "ERROR: synth_1 failed"
}
set proj_pr_flow [get_property PR_FLOW [current_project]]
if {$proj_pr_flow == 1} {
  setup_pr_configuration -v
}
