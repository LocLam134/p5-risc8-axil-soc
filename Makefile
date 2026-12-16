CXX      ?= g++
CXXFLAGS ?= -std=c++17 -O2 -Wall -Wextra
FLOW     ?= librelane --dockerized

.PHONY: sim exp synth sta lec gls flow flow200 summary clean

sim:
	bash scripts/run_sim.sh

exp:
	bash scripts/run_experiments.sh

synth:
	bash scripts/run_synth.sh

sta:
	bash scripts/run_sta.sh

lec:
	bash scripts/run_lec.sh

gls:
	bash scripts/run_gls.sh

flow:
	$(FLOW) --run-tag run_100mhz config.json

flow200:
	$(FLOW) --run-tag run_200mhz config_200mhz.json

scripts/signoff_summary: scripts/signoff_summary.cpp
	$(CXX) $(CXXFLAGS) -o $@ $<

summary: scripts/signoff_summary
	./scripts/signoff_summary

clean:
	rm -rf sim results reports scripts/signoff_summary

wave:
	@test -f sim/tb_soc.vcd || $(MAKE) sim
	gtkwave sim/tb_soc.vcd scripts/presentation.gtkw &
