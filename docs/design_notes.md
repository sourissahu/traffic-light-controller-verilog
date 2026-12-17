# Design Notes

## Intersection model

The four approaches of the junction are grouped into two phases. North and south are driven together as the north-south (NS) phase, and east and west are driven together as the east-west (EW) phase. Each phase has one set of red / yellow / green outputs, so the controller only needs two 3-bit light buses plus one pedestrian output.

## State machine

The controller is a Moore machine with six states. Outputs depend only on the current state.

| State | NS light | EW light | Pedestrian walk | Default length |
|-------|----------|----------|-----------------|----------------|
| S_NS_GREEN  | green  | red    | off                  | 10 s |
| S_NS_YELLOW | yellow | red    | off                  | 3 s  |
| S_ALL_RED_A | red    | red    | on if request latched | 2 s  |
| S_EW_GREEN  | red    | green  | off                  | 10 s |
| S_EW_YELLOW | red    | yellow | off                  | 3 s  |
| S_ALL_RED_B | red    | red    | on if request latched | 2 s  |

The states advance in the order listed and wrap around from S_ALL_RED_B to S_NS_GREEN. The all-red states give the intersection time to clear before the opposing direction is released, and they are also the only states in which the pedestrian walk signal can be raised. Any unused state encoding falls back into the sequence through S_ALL_RED_A.

## Timing

A divider counts CLKS_PER_SEC clock cycles to make a one-second tick. A second counter counts ticks inside the current state and moves the FSM on when the state's length has elapsed. The four parameters CLKS_PER_SEC, GREEN_SEC, YELLOW_SEC and ALL_RED_SEC can be overridden when the module is instantiated, so the same source is used for simulation (tiny CLKS_PER_SEC) and for hardware (real clock frequency).

## Ports

| Port | Direction | Description |
|------|-----------|-------------|
| clk       | in  | System clock, frequency must match CLKS_PER_SEC |
| rst_n     | in  | Active-low asynchronous reset, restarts at NS green |
| ped_req   | in  | Pedestrian request, latched until an all-red interval is served |
| ns_light  | out | North-south lights, bit 2 = red, bit 1 = yellow, bit 0 = green |
| ew_light  | out | East-west lights, same bit order |
| ped_walk  | out | High during an all-red state when a request is pending |

## Pedestrian request

The request input is latched, so a short button press is enough. The latch is cleared at the end of the next all-red state. If the button is pressed while an all-red state is already running, the walk signal starts at that moment and ends with that state.

## Using the design on an FPGA

1. Add rtl/traffic_light_controller.v to the project and set CLKS_PER_SEC to the board clock frequency in Hz.
2. Map clk, rst_n, ped_req, ns_light, ew_light and ped_walk to the pins of your board in your own constraints file. The pin names are specific to each board, so no constraints file is included here.
3. Push buttons are normally active-high and noisy. Add a debouncer on ped_req, and invert the reset button signal if it is wired as active-high.
4. The module uses only registers, counters, comparators and case statements, so it is synthesizable with standard FPGA tools.

## Simulation

With Icarus Verilog installed, from the repository root:

    iverilog -o tlc_sim rtl/traffic_light_controller.v tb/tb_traffic_light_controller.v
    vvp tlc_sim

The testbench prints a final PASSED or FAILED line and writes tb_traffic_light_controller.vcd, which can be opened in GTKWave or any other waveform viewer. The same two files can be added to a ModelSim, Questa or Vivado simulation project.
