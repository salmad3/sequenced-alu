GHDL ?= ghdl
YOSYS ?= yosys
NVC ?= nvc
STD ?= 19
ifneq ($(STD),08)
ifneq ($(STD),19)
$(error STD must be 08 or 19)
endif
endif

FLAGS := --std=$(STD)
ANALYZE := $(GHDL) -a $(FLAGS) -Wall -Werror
PACKAGE := ../../rtl/datapath.vhd
TOP := ../../rtl/sequenced_alu.vhd
BENCHES := ../../sim/oracle.vhd ../../sim/trace_tb.vhd ../../sim/interface_tb.vhd
RUN := $(GHDL) --elab-run $(FLAGS)
CHECKS := --assert-level=error
# The generated netlist can produce IEEE warnings before its first delta cycle.
NET_CHECKS := $(CHECKS) --ieee-asserts=disable-at-0

.PHONY: check test trace synth netlist legacy clean
check: legacy test synth

test: trace
	cd build/rtl && $(ANALYZE) ../../sim/exhaustive_tb.vhd
	cd build/rtl && $(RUN) exhaustive_tb $(CHECKS)
	cd build/rtl && sh ../../scripts/expect.sh matrix $(RUN) interface_tb $(CHECKS)
	cd build/rtl && sh ../../scripts/expect.sh sweep $(RUN) interface_tb -gsweep=true $(CHECKS)

trace:
	mkdir -p build/rtl
	cd build/rtl && $(ANALYZE) $(PACKAGE) $(TOP) $(BENCHES)
	cd build/rtl && $(RUN) trace_tb $(CHECKS) --vcd=../trace.vcd
	cmp results/trace.csv build/rtl/trace.csv

netlist:
	mkdir -p build/generate
	cd build/generate && $(GHDL) synth $(FLAGS) $(PACKAGE) $(TOP) -e sequenced_alu > ../netlist.vhd

synth: netlist
	mkdir -p build/synth
	cd build/synth && $(GHDL) -a $(FLAGS) $(PACKAGE) ../netlist.vhd $(BENCHES)
	cd build/synth && $(RUN) trace_tb $(NET_CHECKS)
	cmp results/trace.csv build/synth/trace.csv
	cd build/synth && sh ../../scripts/expect.sh matrix $(RUN) interface_tb $(NET_CHECKS)
	cd build/synth && sh ../../scripts/expect.sh sweep $(RUN) interface_tb -gsweep=true $(NET_CHECKS)

legacy:
	mkdir -p build/legacy
	cd build/legacy && $(ANALYZE) $(PACKAGE) ../../legacy/*.vhd ../../sim/legacy_tb.vhd ../../sim/compatibility_tb.vhd
	cd build/legacy && $(RUN) legacy_tb $(CHECKS)
	cd build/legacy && $(RUN) compatibility_tb $(CHECKS)

clean:
	rm -rf build

.PHONY: formal sensitivity
formal:
	GHDL="$(GHDL)" YOSYS="$(YOSYS)" STD="$(STD)" sh formal/check.sh --mutations

sensitivity: formal
	GHDL="$(GHDL)" STD="$(STD)" sh scripts/sensitivity.sh

.PHONY: crosscheck verify
crosscheck: netlist
	NVC="$(NVC)" STD="$(STD)" sh scripts/crosscheck.sh

verify: check crosscheck sensitivity figure

.PHONY: figure
figure:
	mkdir -p build
	python3 scripts/trace.py > build/trace.svg
	cmp results/trace.svg build/trace.svg
