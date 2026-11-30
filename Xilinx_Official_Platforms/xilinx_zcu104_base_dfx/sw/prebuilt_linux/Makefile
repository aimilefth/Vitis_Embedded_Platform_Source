#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************

CWD = $(shell readlink -f .)
TOP_DIR = $(CWD)/../../
include $(TOP_DIR)/platform.mk

SYSTEM_USER_DTSI = $(CWD)/user_dts/system-user.dtsi
#SYSTEM_CONF_DTS  = $(CWD)/user_dts/system-conf.dtsi

.PHONY: check-vitis check-prebuilt all sw_comp clean

$(XSA):
	$(MAKE) -C $(TOP_DIR) xsa

sw_comp: $(SW_FILES)

$(SW_FILES): check-vitis check-prebuilt $(XSA)
	$(info "Staging prebuilt Linux software components...")
	@mkdir -p $(BOOT_DIR) $(IMAGE_DIR)
	cp -f $(PREBUILT_LINUX_PATH)/boot.scr $(IMAGE_DIR)/boot.scr
	$(foreach BOOT_FILE,$(BOOT_FILES),cp -f $(PREBUILT_LINUX_PATH)/$(BOOT_FILE) $(BOOT_DIR) ;)

all: check-vitis check-prebuilt $(SW_FILES) $(BIT_FILE)

$(BIT_FILE): $(XSA)
	$(info "Extracting bitstream from XSA...")
	@mkdir -p $(SW_DIR)
	cp -f $(XSA) $(SW_DIR)/system.xsa
	cd $(SW_DIR) && ($(XSDB) -eval "hsi open_hw_design $(SW_DIR)/system.xsa" || unzip -o -j $(SW_DIR)/system.xsa "*.bit" -d $(SW_DIR))
	@if [ ! -f $(BIT_FILE) ]; then \
		FOUND_BIT=$$(find $(SW_DIR) -maxdepth 2 -name "*.bit" | head -n 1); \
		if [ -z "$$FOUND_BIT" ]; then echo "ERROR: Failed to extract .bit file from $(XSA)"; exit 1; fi; \
		cp -vf "$$FOUND_BIT" $(BIT_FILE); \
	fi

clean:
	${RM} -r $(SW_DIR)
	${RM} -r $(PLATFORM_DIR)
