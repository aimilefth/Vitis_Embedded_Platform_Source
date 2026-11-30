#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
import argparse
import os
import vitis

print("Platform generation (ZCU104 Base DFX - 2025.2)")
parser = argparse.ArgumentParser()
parser.add_argument("--xsa_path", type=str, required=True, dest="xsa_path")
parser.add_argument("--platform_name", type=str, required=True, dest="platform_name")
parser.add_argument("--emu_xsa_path", type=str, default="", dest="emu_xsa_path")
parser.add_argument("--platform_out", type=str, required=True, dest="platform_out")
parser.add_argument("--boot_dir_path", type=str, required=True, dest="boot_dir_path")
parser.add_argument("--img_dir_path", type=str, required=True, dest="img_dir_path")
parser.add_argument("--user_dtsi", type=str, required=True, dest="user_dtsi")

args = parser.parse_args()
xsa_path = args.xsa_path
platform_name = args.platform_name
emu_xsa_path = args.emu_xsa_path
platform_out = args.platform_out
boot_dir_path = args.boot_dir_path
img_dir_path = args.img_dir_path
user_dtsi = args.user_dtsi
print("args", args)

client = vitis.create_client()
client.update_workspace(path=platform_out)

# Note: dt_zocl="0" because system-user.dtsi explicitly defines the DFX
# zyxclmm_drm node (with xlnx,pr-isolation-addr = <0x0 0x80070000>) and
# augments static_region_axi_intc_0 for 2025.2 SDT.
advanced_options = client.create_advanced_options_dict(
    board_dtsi="zcu104-revc",
    user_dtsi=user_dtsi,
    dt_overlay="0",
    dt_zocl="0",
)

# For ZynqMP 1-RP DFX, hw.xsa is a combined extensible DFX XSA (UsesPR=true,
# BB_LOCKED_IMPL_DCP + DR_BD + FULL_BIT). Do not pass Versal split rp_info_args.
create_kwargs = {
    "name": platform_name,
    "hw_design": xsa_path,
    "os": "linux",
    "cpu": "psu_cortexa53",
    "domain_name": "xrt",
    "is_pmufw_req": True,
    "generate_dtb": True,
    "advanced_options": advanced_options,
    "desc": (
        "A basic Dynamic Function eXchange(DFX) platform targeting the ZCU104 "
        "evaluation board, which includes 2GB DDR4, GEM, USB, SDIO interface "
        "and UART of the Processing System. It reserves most of the PL "
        "resources for user to add acceleration kernels dynamically at run time"
    ),
}
if emu_xsa_path and os.path.exists(emu_xsa_path):
    create_kwargs["emu_design"] = emu_xsa_path

# no_boot_bsp defaults to False and is_pmufw_req=True so Vitis generates both
# ZynqMP FSBL (fsbl.elf) and PMU Firmware (pmufw.elf).
platform = client.create_platform_component(**create_kwargs)
platform = client.get_component(name=platform_name)

# Configure Linux (xrt) domain
domain = platform.get_domain(name="xrt")
domain.set_sd_dir(path=img_dir_path)
domain.set_boot_dir(path=boot_dir_path)
domain.generate_bif()

# Build once so Vitis compiles fsbl.elf and pmufw.elf before BOOT.BIN assembly
platform.build()

try:
    vitis.dispose()
except Exception:
    pass
