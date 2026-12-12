`timescale 1ns / 1ps

module ascon_permutation_tb;

    reg clk;
    reg reset;
    reg start;
    reg [319:0] state_in;

    wire [319:0] state_out;
    wire busy;
    wire done;

    // Instantiate the permutation
    ascon_permutation #(
        .ROUNDS(12)
    ) dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .state_in(state_in),
        .state_out(state_out),
        .busy(busy),
        .done(done)
    );

    // Generate a 10 ns clock
    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        start = 0;

        state_in = {
            64'h0123456789ABCDEF,
            64'hFEDCBA9876543210,
            64'hAAAAAAAAAAAAAAAA,
            64'h5555555555555555,
            64'h0000000000000001
        };

        // Reset controller
        #20;
        reset = 0;

        // Start permutation
        #10;
        start = 1;
        #10;
        start = 0;

        // Wait for completion
        wait(done);

        #1;
        $display("ASCON p12 Permutation Complete");
        $display("Output State: %080h", state_out);
        $display("Busy: %b", busy);
        $display("Done: %b", done);

        $finish;
    end

    // Prevent simulation from running indefinitely
    initial begin
        #1000;
        $display("ERROR: Simulation timed out.");
        $finish;
    end

endmodule
