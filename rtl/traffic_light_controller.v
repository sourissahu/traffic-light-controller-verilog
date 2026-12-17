// traffic_light_controller.v
// Four-way traffic light controller written as a finite state machine.
//
// The intersection is controlled as two phases: the north-south pair of
// approaches and the east-west pair of approaches. Opposite approaches
// share the same signal, so only two sets of lights are needed.
//
// Sequence (repeats forever):
//   NS green -> NS yellow -> all red -> EW green -> EW yellow -> all red
//
// A pedestrian request is latched and served during the next all-red
// interval by raising ped_walk. All timing is counted in seconds, derived
// from the input clock by a divider, so the same code can be simulated
// with a tiny CLKS_PER_SEC and synthesized with the real clock frequency.

module traffic_light_controller #(
    parameter CLKS_PER_SEC = 100_000_000,  // input clock frequency in Hz
    parameter GREEN_SEC    = 10,           // green time per phase
    parameter YELLOW_SEC   = 3,            // yellow time per phase
    parameter ALL_RED_SEC  = 2             // clearance time between phases
) (
    input  wire       clk,
    input  wire       rst_n,      // active-low asynchronous reset
    input  wire       ped_req,    // pedestrian button (level or pulse)
    output reg  [2:0] ns_light,   // {red, yellow, green} for north-south
    output reg  [2:0] ew_light,   // {red, yellow, green} for east-west
    output reg        ped_walk    // walk signal, high during all-red
);

    // Light encodings, bit order is {red, yellow, green}
    localparam [2:0] RED = 3'b100;
    localparam [2:0] YEL = 3'b010;
    localparam [2:0] GRN = 3'b001;

    // FSM states
    localparam [2:0] S_NS_GREEN  = 3'd0;
    localparam [2:0] S_NS_YELLOW = 3'd1;
    localparam [2:0] S_ALL_RED_A = 3'd2;
    localparam [2:0] S_EW_GREEN  = 3'd3;
    localparam [2:0] S_EW_YELLOW = 3'd4;
    localparam [2:0] S_ALL_RED_B = 3'd5;

    reg [2:0]  state, next_state;
    reg [31:0] clk_cnt;       // counts clock cycles inside one second
    reg [5:0]  sec_cnt;       // counts seconds spent in the current state
    reg [5:0]  state_len;     // length of the current state in seconds
    reg        ped_pending;   // latched pedestrian request

    // One-second tick generator
    wire sec_tick = (clk_cnt == CLKS_PER_SEC - 1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            clk_cnt <= 32'd0;
        else if (sec_tick)
            clk_cnt <= 32'd0;
        else
            clk_cnt <= clk_cnt + 1'b1;
    end

    // Duration of each state
    always @(*) begin
        case (state)
            S_NS_GREEN,  S_EW_GREEN:  state_len = GREEN_SEC;
            S_NS_YELLOW, S_EW_YELLOW: state_len = YELLOW_SEC;
            default:                  state_len = ALL_RED_SEC;
        endcase
    end

    wire state_done = sec_tick && (sec_cnt == state_len - 1);

    // Next-state logic
    always @(*) begin
        case (state)
            S_NS_GREEN:  next_state = S_NS_YELLOW;
            S_NS_YELLOW: next_state = S_ALL_RED_A;
            S_ALL_RED_A: next_state = S_EW_GREEN;
            S_EW_GREEN:  next_state = S_EW_YELLOW;
            S_EW_YELLOW: next_state = S_ALL_RED_B;
            S_ALL_RED_B: next_state = S_NS_GREEN;
            default:     next_state = S_ALL_RED_A;  // recover from bad state
        endcase
    end

    // State register and per-state second counter
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state   <= S_NS_GREEN;
            sec_cnt <= 6'd0;
        end else if (state_done) begin
            state   <= next_state;
            sec_cnt <= 6'd0;
        end else if (sec_tick) begin
            sec_cnt <= sec_cnt + 1'b1;
        end
    end

    // Latch a pedestrian request until an all-red interval has been served
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            ped_pending <= 1'b0;
        else if (ped_req)
            ped_pending <= 1'b1;
        else if (state_done && (state == S_ALL_RED_A || state == S_ALL_RED_B))
            ped_pending <= 1'b0;
    end

    // Output decode
    always @(*) begin
        ns_light = RED;
        ew_light = RED;
        ped_walk = 1'b0;
        case (state)
            S_NS_GREEN:  ns_light = GRN;
            S_NS_YELLOW: ns_light = YEL;
            S_EW_GREEN:  ew_light = GRN;
            S_EW_YELLOW: ew_light = YEL;
            S_ALL_RED_A,
            S_ALL_RED_B: ped_walk = ped_pending;
            default: ;
        endcase
    end

endmodule
