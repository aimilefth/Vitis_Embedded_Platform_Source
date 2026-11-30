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
	@echo '  make all PREBUILT_LINUX_PATH=<path/to/common_sw/dir>'
	@echo '      Command used to generate platform with pre-built software components. By default, makefile looks for pre-built images in current directory or /opt/xilinx/platform/. Path to pre-built common images present in another dir can be passed to makefile manually using this command'
	@echo ''
	@echo '  *************************************************************************************************************'
	@echo '  *                                                                                                           *'
	@echo '  *  Please download Prebuilt Image using the following URL :                                                 *'
	@echo '  *                                                                                                           *'
	@echo '  *  https://www.xilinx.com/support/download/index.html/content/xilinx/en/downloadNav/embedded-platforms.html *'
	@echo '  *                                                                                                           *'
	@echo '  *************************************************************************************************************'
	@echo ''
	@echo '  make linux XSA=/home/user/$(PLATFORM_NAME)/hw/build/hw.xsa'
	@echo '  make platform'
	@echo '      Run these commands when XSA is already built in some other folder and no modifications are needed to it.'
	@echo '      XSA should point to hw.xsa file.'
	@echo ''
	@echo '  make clean '
	@echo '      Command to remove all the generated files.'
	@echo ''

.PHONY: all xsa linux platform clean

xsa: $(XSA)

$(XSA):
	$(MAKE) -C hw all

linux: $(SW_FILES) $(BIT_FILE)

$(SW_FILES) $(BIT_FILE): $(XSA)
	$(MAKE) -C sw all

all platform: $(XSA) $(SW_FILES) $(BIT_FILE)
	@echo "INFO: Stage 1 - Creating Platform $(PLATFORM_NAME) and generating DTB, FSBL, and PMUFW"
	${RM} -rf $(PLATFORM_DIR)/$(PLATFORM_NAME)
	$(VITIS) -s $(PLATFORM_SW_SRC)/generate_platform.py \
		--platform_name $(PLATFORM_NAME) \
		--xsa_path $(XSA) \
		--emu_xsa_path $(HW_EMU_XSA) \
		--boot_dir_path $(BOOT_DIR) \
		--platform_out $(PLATFORM_DIR) \
		--img_dir_path $(IMAGE_DIR) \
		--user_dtsi $(USER_DTSI)

	@echo "INFO: Staging system.dtb, fsbl.elf, and pmufw.elf into $(BOOT_DIR)"
	@DTB_SRC=$$(find $(PLATFORM_DIR)/$(PLATFORM_NAME) -type f -name "system.dtb" | head -n 1); \
	if [ -z "$$DTB_SRC" ]; then echo "ERROR: system.dtb not found under $(PLATFORM_DIR)/$(PLATFORM_NAME)"; exit 1; fi; \
	cp -vf "$$DTB_SRC" $(BOOT_DIR)/system.dtb
	@FSBL_ELF=$$(find $(PLATFORM_DIR)/$(PLATFORM_NAME) -type f -not -path "*/qemu/*" \( -name "zynqmp_fsbl.elf" -o -name "fsbl.elf" \) | head -n 1); \
	if [ -z "$$FSBL_ELF" ]; then echo "ERROR: FSBL ELF not found under $(PLATFORM_DIR)/$(PLATFORM_NAME)"; exit 1; fi; \
	cp -vf "$$FSBL_ELF" $(BOOT_DIR)/fsbl.elf
	@PMUFW_ELF=$$(find $(PLATFORM_DIR)/$(PLATFORM_NAME) -type f -not -path "*/qemu/*" -name "pmufw.elf" | head -n 1); \
	if [ -z "$$PMUFW_ELF" ]; then echo "ERROR: PMUFW ELF not found under $(PLATFORM_DIR)/$(PLATFORM_NAME)"; exit 1; fi; \
	cp -vf "$$PMUFW_ELF" $(BOOT_DIR)/pmufw.elf

	@echo "INFO: Generating BOOT.BIN for ZCU104 DFX platform"
	$(BOOTGEN) -arch zynqmp -image $(TOP_DIR)/sw/prebuilt_linux/bootgen.bif -o $(BOOT_IMAGE) -w

	@echo "INFO: Stage 2 - Updating platform with BOOT.BIN and finalizing export"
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
