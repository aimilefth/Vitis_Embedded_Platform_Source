#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
import argparse
import vitis

print("Platform final build (ZCU104 Base DFX - 2025.2)")
parser = argparse.ArgumentParser()
parser.add_argument("--platform_name", type=str, required=True, dest="platform_name")
parser.add_argument("--platform_out", type=str, required=True, dest="platform_out")
parser.add_argument("--boot_image", type=str, required=True, dest="boot_image")

args = parser.parse_args()
platform_name = args.platform_name
platform_out = args.platform_out
boot_image = args.boot_image
print("args", args)

client = vitis.create_client()
client.update_workspace(path=platform_out)

platform = client.get_component(name=platform_name)

# Update xrt Linux domain with assembled BOOT.BIN and rebuild/export platform
domain = platform.get_domain(name="xrt")
domain.update_hw_boot_bin(boot_image)

platform.build()

try:
    vitis.dispose()
except Exception:
    pass
