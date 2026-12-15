TOP      = top
PCF_FILE = iceBlinkPico.pcf
PROG    ?= programs/build/rv32i_test
EXPECT  ?=

RTL_SRCS = \
	rtl/rv32i_pkg.sv \
	rtl/memory.sv \
	rtl/alu.sv \
	rtl/mdu.sv \
	rtl/regfile.sv \
	rtl/imm_gen.sv \
	rtl/branch_cmp.sv \
	rtl/control.sv \
	rtl/cpu.sv \
	rtl/top.sv

.PHONY: sim_alu sim_mdu sim build prog clean

sim_alu:
	iverilog -g2012 -o alu_tb.vvp rtl/rv32i_pkg.sv rtl/alu.sv tb/alu_tb.sv
	vvp alu_tb.vvp

sim_mdu:
	iverilog -g2012 -o mdu_tb.vvp rtl/mdu.sv tb/mdu_tb.sv
	vvp mdu_tb.vvp

sim:
	iverilog -g2012 -o cpu_tb.vvp -P cpu_tb.PROG=\"$(PROG)\" $(RTL_SRCS) tb/cpu_tb.sv
	vvp cpu_tb.vvp $(if $(EXPECT),+EXPECT=$(EXPECT))

build:
	yosys -q -p "synth_ice40 -top $(TOP) -json $(TOP).json" $(RTL_SRCS)
	nextpnr-ice40 --up5k --package sg48 --json $(TOP).json --pcf $(PCF_FILE) --asc $(TOP).asc
	icepack $(TOP).asc $(TOP).bin

prog:
	dfu-util --device 1d50:6146 --alt 0 -D $(TOP).bin -R

clean:
	rm -f $(TOP).blif $(TOP).asc $(TOP).json $(TOP).bin *.vvp *.vcd a.out
