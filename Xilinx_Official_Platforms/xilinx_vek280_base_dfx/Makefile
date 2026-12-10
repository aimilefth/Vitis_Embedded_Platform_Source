#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************

include platform.mk

############################## Help Section ##############################
.PHONY: help

help::
	@echo 'Makefile Usage:'
	@echo ''
	@echo '  All the make commands install platform to "platform_repo/$(PLATFORM_NAME)/export/$(PLATFORM_NAME)"'
	@echo ''
	@echo '  make all'
	@echo '      Command used to generate platform with pre-built software components.'
	@echo ''
	@echo '  make all PREBUILT_LINUX_PATH=<path/to/xilinx-versal-common-v2025.2>'
	@echo '      Command used to generate platform with pre-built software components. By default, makefile looks for pre-built images in current directory or /opt/xilinx/platform/. Path to pre-built common images present in another dir can be passed manually using this command.'
	@echo ''
	@echo '  make xsa'
	@echo '      Build Vivado DFX hardware design (hw_emu.xsa, static.xsa, rp/rp.xsa).'
	@echo ''
	@echo '  make linux STATIC_XSA=<path/to/static.xsa> PREBUILT_LINUX_PATH=<path/to/xilinx-versal-common-v2025.2>'
	@echo '  make platform STATIC_XSA=<path/to/static.xsa> RP_XSA=<path/to/rp.xsa> HW_EMU_XSA=<path/to/hw_emu.xsa> PREBUILT_LINUX_PATH=<path/to/xilinx-versal-common-v2025.2>'
	@echo '      Run these commands when XSAs are already built.'
	@echo ''
	@echo '  make clean'
	@echo '      Command to remove all the generated files.'
	@echo ''

.PHONY: all xsa linux platform clean

xsa: $(STATIC_XSA)

$(STATIC_XSA):
	$(MAKE) -C hw all

$(RP_XSA): $(STATIC_XSA)

linux: $(PDI_FILE)

$(PDI_FILE): $(STATIC_XSA)
	$(MAKE) -C sw all

$(SW_FILES): $(PDI_FILE)

all platform: $(STATIC_XSA) $(RP_XSA) $(PDI_FILE) $(SW_FILES)
	@echo "INFO: Stage 1 - Creating Platform $(PLATFORM_NAME) and generating DTB"
	${RM} -rf $(PLATFORM_DIR)/$(PLATFORM_NAME)
	$(VITIS) -s $(PLATFORM_SW_SRC)/generate_platform.py \
		--platform_name $(PLATFORM_NAME) \
		--static_xsa_path $(STATIC_XSA) \
		--emu_xsa_path $(HW_EMU_XSA) \
		--boot_dir_path $(BOOT_DIR) \
		--platform_out $(PLATFORM_DIR) \
		--img_dir_path $(IMAGE_DIR) \
		--rp_xsa_path $(RP_XSA) \
		--user_dtsi $(USER_DTSI)

	@echo "INFO: Staging system.dtb and generating static BOOT.BIN for VEK280 DFX platform"
	@DTB_SRC=$$(find $(PLATFORM_DIR)/$(PLATFORM_NAME) -type f -name "system.dtb" | head -n 1); \
	if [ -z "$$DTB_SRC" ]; then echo "ERROR: system.dtb not found under $(PLATFORM_DIR)/$(PLATFORM_NAME)"; exit 1; fi; \
	cp -vf "$$DTB_SRC" $(BOOT_DIR)/system.dtb
	$(BOOTGEN) -arch versal -image $(TOP_DIR)/sw/prebuilt_linux/bootgen.bif -o $(BOOT_IMAGE) -w

	@echo "INFO: Stage 2 - Updating platform with static BOOT.BIN and finalizing export"
	$(VITIS) -s $(PLATFORM_SW_SRC)/build_platform.py \
		--platform_name $(PLATFORM_NAME) \
		--platform_out $(PLATFORM_DIR) \
		--boot_image $(BOOT_IMAGE)

	@if [ -d $(SW_DIR)/platform/filesystem ]; then cp -rf $(SW_DIR)/platform/filesystem $(PLATFORM_DIR)/$(PLATFORM_NAME)/export/$(PLATFORM_NAME)/sw/$(PLATFORM_NAME)/xrt/; fi
	@echo 'Platform build complete'
	@find $(PLATFORM_DIR) -name "*.xpfm"

clean:
	$(MAKE) -C hw clean
	$(MAKE) -C sw clean
	${RM} -r $(PLATFORM_DIR)
