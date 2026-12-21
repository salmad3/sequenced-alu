// Observe one rising edge. Yosys exposes the internal phase as an output
// without disconnecting it from the current register or the address decoder.
module transition(
    input clk, reset, enable, auto_mode, extended,
    input [3:0] code,
    input [7:0] a, b,
    output [3:0] position, issued,
    output [7:0] data,
    output borrow, valid, legal, correct
);
    sequenced_alu dut(
        .clk(clk), .reset(reset), .enable(enable), .auto_mode(auto_mode),
        .extended(extended), .code(code), .a(a), .b(b),
        .issued(issued), .data(data), .borrow(borrow), .valid(valid),
        .position(position)
    );

    // After zero, alternate upward from 1 and downward from 8.
    wire [3:0] scheduled = position == 0 ? 0 :
                           position[0] ? 1 + (position >> 1) : 9 - (position >> 1);
    wire [3:0] op = auto_mode ? scheduled : code;
    wire [3:0] next_phase = auto_mode ? (position + 1) % 9 : position;

    // Binary opcode specification. The ninth bit of the widened difference
    // records unsigned underflow for every pair of byte operands.
    wire [8:0] difference = {1'b0, a} - {1'b0, b};
    wire flag = !extended && op == 1 && difference[8];
    wire supported = op < 8 || (!extended && op == 8);
    reg [7:0] value;
    always @* begin
        case ({extended, op})
            5'h00: value = a + b;
            5'h01: value = difference[7:0];
            5'h02: value = ~a;
            5'h03: value = ~a | ~b;
            5'h04: value = ~a & ~b;
            5'h05: value = a & b;
            5'h06: value = a | b;
            5'h07: value = a ^ b;
            5'h08: value = ~(a ^ b);
            5'h10: value = {2'b00, a[7:2]};
            5'h11: value = difference[7:0] + 4;
            5'h12: value = difference[8] ? b : a;
            5'h13: value = (b << 4) | (a & 8'h0f);
            5'h14: value = a + 1;
            5'h15: value = a & b;
            5'h16: value = {~a[7:4], a[3:0]};
            5'h17: value = {b[4:0], b[7:5]};
            default: value = 0;
        endcase
    end

    reg [17:0] expected;
    always @(posedge clk) begin
        if (reset)
            expected <= 0;
        else if (!enable)
            expected <= {position, issued, data, 2'b00};
        else
            expected <= {next_phase, op, value, flag, supported};
    end

    assign legal = position <= 8;
    assign correct = legal && {position, issued, data, borrow, valid} == expected;
endmodule
