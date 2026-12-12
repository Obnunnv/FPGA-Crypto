`timescale 1ns / 1ps


module ascon_initialize(
    input wire clk,
    input wire reset,
    input wire start,
    
    input wire [127:0] key,
    input wire [127:0] nonce,
    
    output reg [319:0] state_out,
    output reg busy,
    output reg done
    );
    
    wire [319:0] initial_state;
    
    assign initial_state = {
        64'h00001000808C0001,
        key,
        nonce
     };
     
     reg perm_start;
     
     wire perm_busy;
     wire perm_done;
     wire [319:0] perm_state_out;
     
     ascon_permutation #(
        .ROUNDS(12)
     ) permutation (
        .clk(clk),
        .reset(reset),
        .start(perm_start),
        .state_in(initial_state),
        .state_out(perm_state_out),
        .busy(perm_busy),
        .done(perm_done)
     );
     
     reg [1:0] init_state;
     
     localparam IDLE = 2'd0;
     localparam WAIT_BUSY = 2'd1;
     localparam WAIT_DONE = 2'd2;
     
     always @(posedge clk or posedge reset) begin
        if (reset) begin
            init_state <= IDLE;
            perm_start <= 1'b0;
            state_out <= 320'b0;
            busy <= 1'b0;
            done <= 1'b0;
        end 
        else begin 
            case (init_state)
            
                IDLE: begin
                    perm_start <= 1'b0;
                    
                    if (start) begin
                        perm_start <= 1'b1;
                        busy <= 1'b1;
                        done <= 1'b0;
                        init_state <= WAIT_BUSY;
                     end
                  end
                  
                  
                  WAIT_BUSY: begin
                    perm_start <= 1'b0;
                    
                    if (perm_busy)
                        init_state <= WAIT_DONE;
                    end
                    
                    
                    WAIT_DONE: begin
                        if (perm_done) begin
                            state_out <= {
                                perm_state_out [319:128],
                                perm_state_out [127:64] ^ key [127:64],
                                perm_state_out [63:0] ^ key [63:0]
                             };
                             
                             
                             busy <= 1'b0;
                             done <= 1'b1;
                             init_state <= IDLE;
                          end
                       end
                       
                    endcase
                 end
              end  
                  
                               
                             
                     
         
        
endmodule
