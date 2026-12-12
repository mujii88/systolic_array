SIM ?= icarus
TOPLEVEL_LANG ?= verilog

VERILOG_SOURCES += $(PWD)/pe.v $(PWD)/column.v $(PWD)/tile.v $(PWD)/fsm.v

TOPLEVEL = fsm
MODULE = test_fsm

include $(shell cocotb-config --makefiles)/Makefile.sim
