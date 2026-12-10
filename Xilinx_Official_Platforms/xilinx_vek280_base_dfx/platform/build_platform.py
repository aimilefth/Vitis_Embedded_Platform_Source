#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
import vitis
import argparse

print("Platform build (VEK280 Base DFX - 2025.2)")
parser = argparse.ArgumentParser()
parser.add_argument("--platform_name", type=str, required=True, dest="platform_name")
parser.add_argument("--platform_out", type=str, required=True, dest="platform_out")
parser.add_argument("--boot_image", type=str, required=True, dest="boot_image")

args = parser.parse_args()
print("args:", args)

client = vitis.create_client()
try:
    client.update_workspace(path=args.platform_out)
    platform = client.get_component(name=args.platform_name)

    domain = platform.get_domain(name="xrt")
    domain.update_hw_boot_bin(args.boot_image)

    platform.build()
finally:
    vitis.dispose()
