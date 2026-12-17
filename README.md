# Traffic Light Controller (Verilog)

A finite-state-machine traffic light controller for a four-way intersection, written in Verilog HDL. The design manages the red, yellow and green timing sequences for two opposing pairs of approaches and adds a pedestrian request input. It is written to be synthesizable, so it can be taken to an FPGA, and it comes with a self-checking testbench for waveform simulation.

This project is part of my VLSI / digital design portfolio at https://sourissahu.me.

## Features

- Two-phase control: north-south and east-west approaches are never given a green or yellow at the same time.
- Six-state Moore FSM: NS green, NS yellow, all red, EW green, EW yellow, all red.
- Parameterised timing: green, yellow and all-red durations and the clock frequency are module parameters.
- Pedestrian request input that is latched and served in the next all-red interval.
- Active-low asynchronous reset.
- Self-checking testbench with a conflict monitor and VCD output.

## Repository layout

    rtl/traffic_light_controller.v        design source
    tb/tb_traffic_light_controller.v      self-checking testbench
    docs/design_notes.md                  state table, ports, timing and FPGA notes

## Module interface

    module traffic_light_controller #(
        parameter CLKS_PER_SEC = 100_000_000,
        parameter GREEN_SEC    = 10,
        parameter YELLOW_SEC   = 3,
        parameter ALL_RED_SEC  = 2
    ) (
        input  wire       clk,
        input  wire       rst_n,
        input  wire       ped_req,
        output reg  [2:0] ns_light,   // {red, yellow, green}
        output reg  [2:0] ew_light,   // {red, yellow, green}
        output reg        ped_walk
    );

## Signal sequence

The controller repeats the following sequence. The default durations are shown in brackets.

    NS green (10 s) -> NS yellow (3 s) -> all red (2 s) -> EW green (10 s) -> EW yellow (3 s) -> all red (2 s)

A pedestrian request raises ped_walk during the next all-red interval. See docs/design_notes.md for the full state table.

## Simulation

The testbench overrides the timing parameters with small values so that a complete signal cycle runs quickly. With Icarus Verilog:

    iverilog -o tlc_sim rtl/traffic_light_controller.v tb/tb_traffic_light_controller.v
    vvp tlc_sim

The testbench prints a final PASSED or FAILED message and writes tb_traffic_light_controller.vcd for viewing in GTKWave or another waveform viewer. The same files can also be used in a ModelSim, Questa or Vivado simulation project.

## FPGA use

1. Add the design file to your FPGA project and set CLKS_PER_SEC to your board clock frequency in Hz.
2. Map the ports to your board pins in your own constraints file.
3. Debounce the pedestrian button, and invert the reset input if your reset button is active-high.

More detail is in docs/design_notes.md.

## Tools

Verilog HDL, Icarus Verilog or ModelSim / Questa for simulation, GTKWave for waveforms, and Vivado or Quartus for FPGA synthesis.

## License

No license has been chosen yet.
