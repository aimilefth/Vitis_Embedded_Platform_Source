#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************

.EXPORT_ALL_VARIABLES:

# tools
VIVADO  = $(XILINX_VIVADO)/bin/vivado
VITIS   = $(XILINX_VITIS)/bin/vitis
DTC     = $(XILINX_VITIS)/bin/dtc
BOOTGEN = $(XILINX_VITIS)/bin/bootgen
XSCT    = $(XILINX_VITIS)/bin/xsct
XSDB    = $(XILINX_VITIS)/bin/xsdb

# platform specific
PLATFORM = xilinx_vek280_base_dfx
CPU_ARCH = a72
BOARD    = versal-vek280-revb
CORE     = psv_cortexa72_0

# versioning
VERSION          ?= 202520_1
VER              ?= 202520.1

# common
TOP_DIR         ?= $(shell readlink -f .)

# hw related
XSA_DIR         ?= $(TOP_DIR)/hw/build
STATIC_XSA      ?= $(XSA_DIR)/static.xsa
RP_XSA          ?= $(XSA_DIR)/rp/rp.xsa
HW_EMU_XSA      ?= $(XSA_DIR)/hw_emu/hw_emu.xsa
PRE_SYNTH       ?= FALSE

# sw related
SW_DIR           = $(TOP_DIR)/sw/build
BOOT_DIR         = $(SW_DIR)/platform/boot
IMAGE_DIR        = $(SW_DIR)/platform/image
DTB_FILE         = $(BOOT_DIR)/system.dtb
BOOT_IMAGE       = $(BOOT_DIR)/BOOT.BIN
PDI_FILE         = $(SW_DIR)/static.pdi
SW_FILES         = $(IMAGE_DIR)/boot.scr $(BOOT_DIR)/u-boot.elf $(BOOT_DIR)/bl31.elf
BOOT_FILES       = u-boot.elf bl31.elf
USER_DTSI        = $(TOP_DIR)/sw/prebuilt_linux/user_dts/system-user.dtsi

# platform related
PLATFORM_NAME    = $(PLATFORM)_$(VERSION)
PLATFORM_SW_SRC  = $(TOP_DIR)/platform
PLATFORM_DIR     = $(TOP_DIR)/platform_repo

# flow related
PREBUILT_LINUX_PATH ?= /opt/xilinx/platform/xilinx-versal-common-v2025.2
ifneq ($(wildcard $(TOP_DIR)/xilinx-versal-common-v2025.2),)
PREBUILT_LINUX_PATH ?= $(TOP_DIR)/xilinx-versal-common-v2025.2
endif

# Resolve absolute paths when inputs already exist
ifneq ("$(wildcard $(STATIC_XSA))","")
  override STATIC_XSA := $(realpath $(STATIC_XSA))
endif
ifneq ("$(wildcard $(RP_XSA))","")
  override RP_XSA := $(realpath $(RP_XSA))
endif
ifneq ("$(wildcard $(HW_EMU_XSA))","")
  override HW_EMU_XSA := $(realpath $(HW_EMU_XSA))
endif
ifneq ("$(wildcard $(PREBUILT_LINUX_PATH))","")
  override PREBUILT_LINUX_PATH := $(realpath $(PREBUILT_LINUX_PATH))
endif

# common targets
check-vitis:
ifeq ($(XILINX_VITIS),)
	$(error ERROR: 'XILINX_VITIS' variable not set, please set correctly and rerun)
endif

check-prebuilt:
ifeq (,$(wildcard $(PREBUILT_LINUX_PATH)))
	$(info )
	$(info PREBUILT common images cannot be found at $(PREBUILT_LINUX_PATH))
	$(info If PREBUILT common images are present in another directory, please specify the path to images as follows:)
	$(info   make all PREBUILT_LINUX_PATH=/path/to/xilinx-versal-common-v2025.2)
	$(info else)
	$(info Please download PREBUILT common images from https://www.xilinx.com/support/download/index.html/content/xilinx/en/downloadNav/embedded-platforms.html and extract them to /opt/xilinx/platform)
	$(error )
else
	$(info Found Platform Images at $(PREBUILT_LINUX_PATH))
endif
ifeq ($(PREBUILT_LINUX_PATH),)
	$(error ERROR: 'PREBUILT_LINUX_PATH' is not accessible, please set this flag to path containing common software)
endif
