`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08/11/2026 09:33:47 PM
// Design Name: 
// Module Name: fsm
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module fsm(
input wire clk,
input wire rst,
input wire  load,
input wire  in_valid,
input wire [7:0] in_data,
output reg [7:0] out_data,
output reg out_valid
);
  
  
reg [71:0] A_buffer;
reg [71:0] B_buffer;
reg [6:0] byte_number; 

reg [179:0] tx_shift_reg; 


reg [3:0] compute_cycle;

reg [59:0] C_row0;
reg [59:0] C_row1;
reg [59:0] C_row2;


reg [23:0] tile_a_in;
wire [23:0] tile_a_out;
wire [59:0] tile_d_out;


tile systolic_array(
    .clk(clk),
    .rst(rst),
    .d_in(60'd0),
    .a_in(tile_a_in),
    .a_out(tile_a_out),
    .d_out(tile_d_out),
    .b_in(B_buffer)
);


localparam IDLE=3'b000;
localparam START=3'b001;
localparam LOAD_WEIGHT=3'b010;
localparam COMPUTE=3'b011;
localparam STORE_RESULT=3'b100;
localparam DONE=3'b101;

reg [2:0] current_state;



always @(posedge clk or negedge rst) begin
    if (!rst) begin
        current_state<=IDLE;
        byte_number<=7'd0;
        A_buffer<=72'd0;
        B_buffer<=72'd0;
        out_valid<=1'b0; 
        compute_cycle<=4'd0;
        tx_shift_reg<=180'd0; 
    end else begin
        out_valid<=1'b0;
        
        case(current_state)
            IDLE: begin
                byte_number<=7'd0;
                if (in_valid) begin
                    if (load == 1'b1)
                        current_state<=LOAD_WEIGHT;
                    else
                        current_state<=START;                       
                end
            end
            
            LOAD_WEIGHT: begin
                if (in_valid) begin
                    B_buffer[byte_number+:8]<=in_data;
                    byte_number<=byte_number+7'd8;                  
                    if (byte_number==7'd64) begin
                        current_state<=IDLE;
                    end               
                end
            end
            
           START : begin
                if (in_valid) begin
                    A_buffer[byte_number+:8]<=in_data;
                    byte_number<=byte_number+7'd8;                  
                    if (byte_number==7'd64) begin
                        current_state<=COMPUTE;
                        byte_number<=7'd0;
                    end               
                end
            end 
            
            
            COMPUTE: begin
                
                compute_cycle<=compute_cycle+4'd1;
                
                if (compute_cycle == 4'd0) 
                    tile_a_in<=A_buffer[23:0];
                else if (compute_cycle==4'd1)
                    tile_a_in<=A_buffer[47:24];
                else if (compute_cycle == 4'd2)
                    tile_a_in <= A_buffer[71:48];  
                else
                    tile_a_in<=24'd0;
                    
                if (compute_cycle==4'd4) begin
                    current_state<=STORE_RESULT;
                    compute_cycle<=4'd0;
                end
            end
            
            STORE_RESULT: begin
                compute_cycle<=compute_cycle+4'd1;
                
                if (compute_cycle == 4'd0) 
                    C_row0<=tile_d_out;
                else if (compute_cycle==4'd1)
                    C_row1<=tile_d_out;
                else if (compute_cycle==4'd2) begin
                    C_row2<=tile_d_out;
                    
                    tx_shift_reg<={tile_d_out,C_row1,C_row0};
                    current_state<=DONE;
                    byte_number<=7'd0;

                    compute_cycle <= 4'd0;
                end
            end
            
            DONE: begin
                out_data<=tx_shift_reg[7:0];
                tx_shift_reg<=tx_shift_reg>>8;
                out_valid<=1'b1;
                byte_number <= byte_number + 7'd1;
                
                if (byte_number == 7'd22)
                    current_state<=IDLE;
            end
            
            default:
                current_state<=IDLE;
        
        
        
        endcase
    
    
    end


end
           

    
   
endmodule
