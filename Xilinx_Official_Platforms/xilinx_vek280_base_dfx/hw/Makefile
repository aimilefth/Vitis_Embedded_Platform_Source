#******************************************************************************
# Copyright (C) 2020-2022 Xilinx, Inc. All rights reserved.
# Copyright (C) 2022-2025 Advanced Micro Devices, Inc. All rights reserved.
# SPDX-License-Identifier: MIT
#******************************************************************************

include ../platform.mk

TCL_SOURCE=xsa_scripts/xsa.tcl

.PHONY: all xsa clean

all xsa: $(STATIC_XSA)

$(STATIC_XSA): $(TCL_SOURCE) xsa_scripts/project.tcl xsa_scripts/bd.tcl data/pblock_vek280.xdc
	$(VIVADO) -mode batch -notrace -source $(TCL_SOURCE) -tclargs $(PLATFORM_NAME) $(VER) $(PRE_SYNTH)

clean:
	$(RM) -r vivado* build .Xil *dynamic* *.log *.jou *.xpe
	$(RM) -r $(PLATFORM_DIR)
