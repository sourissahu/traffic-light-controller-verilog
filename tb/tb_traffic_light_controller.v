// tb_traffic_light_controller.v
// Self-checking testbench for traffic_light_controller.
//
// The DUT is instantiated with a very small CLKS_PER_SEC so that a full
// signal cycle simulates in a few hundred nanoseconds. The bench:
//   1. releases reset and checks two complete signal cycles phase by phase,
//   2. presses the pedestrian button during the third cycle and checks that
//      ped_walk is raised only in the following all-red interval,
//   3. watches continuously that north-south and east-west are never
//      allowed to move at the same time.
// A summary line is printed at the end, and a VCD file is written so the
// waveforms can be opened in any viewer.

`timescale 1ns/1ps

module tb_traffic_light_controller;

    localparam CLKS_PER_SEC = 4;
    localparam GREEN_SEC    = 5;
    localparam YELLOW_SEC   = 2;
    localparam ALL_RED_SEC  = 1;

    localparam CLK_PERIOD = 10;
    localparam SEC_NS     = CLKS_PER_SEC * CLK_PERIOD;

    localparam [2:0] RED = 3'b100;
    localparam [2:0] YEL = 3'b010;
    localparam [2:0] GRN = 3'b001;

    reg        clk;
    reg        rst_n;
    reg        ped_req;
    wire [2:0] ns_light;
    wire [2:0] ew_light;
    wire       ped_walk;

    integer errors;
    integer cycle;
    event   start_ped;

    traffic_light_controller #(
        .CLKS_PER_SEC(CLKS_PER_SEC),
        .GREEN_SEC(GREEN_SEC),
        .YELLOW_SEC(YELLOW_SEC),
        .ALL_RED_SEC(ALL_RED_SEC)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .ped_req(ped_req),
        .ns_light(ns_light),
        .ew_light(ew_light),
        .ped_walk(ped_walk)
    );

    // Clock
    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    // Safety monitor: both directions must never be non-red together
    always @(posedge clk) begin
        if (rst_n && ns_light != RED && ew_light != RED) begin
            errors = errors + 1;
            $display("%0t ERROR: conflicting lights ns=%b ew=%b", $time, ns_light, ew_light);
        end
    end

    // Pedestrian button pulse, triggered from the main sequence
    initial begin
        ped_req = 1'b0;
        forever begin
            @(start_ped);
            ped_req = 1'b1;
            #(CLK_PERIOD);
            ped_req = 1'b0;
        end
    end

    // Wait for one phase and check the outputs in the middle of it
    task check_phase;
        input [2:0] exp_ns;
        input [2:0] exp_ew;
        input       exp_walk;
        input integer secs;
        begin
            #(SEC_NS * secs / 2);
            if (ns_light !== exp_ns || ew_light !== exp_ew || ped_walk !== exp_walk) begin
                errors = errors + 1;
                $display("%0t ERROR: cycle %0d expected ns=%b ew=%b walk=%b, got ns=%b ew=%b walk=%b",
                         $time, cycle, exp_ns, exp_ew, exp_walk, ns_light, ew_light, ped_walk);
            end
            #(SEC_NS * secs - SEC_NS * secs / 2);
        end
    endtask

    task run_cycle;
        input walk_in_first_all_red;
        begin
            check_phase(GRN, RED, 1'b0, GREEN_SEC);
            check_phase(YEL, RED, 1'b0, YELLOW_SEC);
            check_phase(RED, RED, walk_in_first_all_red, ALL_RED_SEC);
            check_phase(RED, GRN, 1'b0, GREEN_SEC);
            check_phase(RED, YEL, 1'b0, YELLOW_SEC);
            check_phase(RED, RED, 1'b0, ALL_RED_SEC);
        end
    endtask

    initial begin
        $dumpfile("tb_traffic_light_controller.vcd");
        $dumpvars(0, tb_traffic_light_controller);

        errors = 0;
        cycle  = 0;
        rst_n  = 1'b0;
        repeat (3) @(negedge clk);
        rst_n = 1'b1;

        // Two plain cycles with no pedestrian request
        cycle = 1; run_cycle(1'b0);
        cycle = 2; run_cycle(1'b0);

        // Third cycle: button pressed at the start of the north-south green
        cycle = 3;
        -> start_ped;
        run_cycle(1'b1);

        // Fourth cycle: the request has been served, no walk signal again
        cycle = 4; run_cycle(1'b0);

        if (errors == 0)
            $display("TEST PASSED: all phase checks matched.");
        else
            $display("TEST FAILED: %0d error(s).", errors);

        $finish;
    end

endmodule
