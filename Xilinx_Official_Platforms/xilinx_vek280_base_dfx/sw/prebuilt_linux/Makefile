#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************
CWD = $(shell readlink -f .)
TOP_DIR = $(CWD)/../..
include $(TOP_DIR)/platform.mk

.PHONY: check-vitis check-prebuilt all sw_comp pdi clean

$(STATIC_XSA):
	$(MAKE) -C $(TOP_DIR) xsa

sw_comp: $(IMAGE_DIR)/boot.scr

$(IMAGE_DIR)/boot.scr: check-prebuilt
	@echo "INFO: Staging prebuilt Versal Linux software components from $(PREBUILT_LINUX_PATH)"
	mkdir -p $(BOOT_DIR) $(IMAGE_DIR)
	cp -f $(PREBUILT_LINUX_PATH)/boot.scr $(IMAGE_DIR)/boot.scr
	$(foreach BOOT_FILE,$(BOOT_FILES),cp -f $(PREBUILT_LINUX_PATH)/$(BOOT_FILE) $(BOOT_DIR)/ ;)

$(BOOT_DIR)/u-boot.elf $(BOOT_DIR)/bl31.elf: $(IMAGE_DIR)/boot.scr

pdi: $(PDI_FILE)

$(PDI_FILE): check-vitis $(STATIC_XSA)
	@echo "INFO: Extracting static PDI from $(STATIC_XSA)"
	mkdir -p $(SW_DIR)
	cp -f $(STATIC_XSA) $(SW_DIR)/system.xsa
	cd $(SW_DIR) && ($(XSDB) -eval "hsi open_hw_design $(SW_DIR)/system.xsa" || unzip -o -j $(SW_DIR)/system.xsa "*.pdi" -d $(SW_DIR))
	@if [ ! -f "$(PDI_FILE)" ]; then \
		FOUND_PDI=$$(find $(SW_DIR) -maxdepth 1 -type f -name "*.pdi" | head -n 1); \
		if [ -z "$$FOUND_PDI" ]; then echo "ERROR: No PDI found in $(STATIC_XSA)"; exit 1; fi; \
		cp -vf "$$FOUND_PDI" "$(PDI_FILE)"; \
	fi

all: check-vitis check-prebuilt $(SW_FILES) $(PDI_FILE)

clean:
	$(RM) -r $(SW_DIR)
	$(RM) -r $(PLATFORM_DIR)
