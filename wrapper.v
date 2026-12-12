`timescale 1ns / 1ps

module npu_axi_wrapper (
    // Clock and Reset
    input wire clk,
    input wire aresetn, // Active-low AXI reset

    // ==========================================
    // AXI4-Lite Slave Interface (Control Panel)
    // ==========================================
    input wire [31:0] s_axi_awaddr,
    input wire        s_axi_awvalid,
    output wire       s_axi_awready,
    input wire [31:0] s_axi_wdata,
    input wire        s_axi_wvalid,
    output wire       s_axi_wready,
    output wire [1:0] s_axi_bresp,
    output wire       s_axi_bvalid,
    input wire        s_axi_bready,
    input wire [31:0] s_axi_araddr,
    input wire        s_axi_arvalid,
    output wire       s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0] s_axi_rresp,
    output wire       s_axi_rvalid,
    input wire        s_axi_rready,

    // ==========================================
    // AXI4-Stream Slave Interface (Data IN)
    // ==========================================
    input wire [7:0]  s_axis_tdata,
    input wire        s_axis_tvalid,
    output wire       s_axis_tready,

    // ==========================================
    // AXI4-Stream Master Interface (Data OUT)
    // ==========================================
    output wire [7:0] m_axis_tdata,
    output wire       m_axis_tvalid,
    input wire        m_axis_tready // Note: Your FSM doesn't stall, so we assume master is always ready
);

    // ------------------------------------------
    // AXI4-Lite Register Logic (Simplified)
    // ------------------------------------------
    reg [31:0] control_reg; // Address 0x00: Bit 0 = load mode
    
    // Write logic for AXI-Lite
    assign s_axi_awready = 1'b1;
    assign s_axi_wready  = 1'b1;
    assign s_axi_bresp   = 2'b00; // OKAY
    assign s_axi_bvalid  = s_axi_awvalid && s_axi_wvalid;
    
    always @(posedge clk or negedge aresetn) begin
        if (!aresetn) begin
            control_reg <= 32'd0;
        end else if (s_axi_awvalid && s_axi_wvalid && (s_axi_awaddr[7:0] == 8'h00)) begin
            control_reg <= s_axi_wdata;
        end
    end

    // Read logic for AXI-Lite (Always returns control_reg for simplicity)
    assign s_axi_arready = 1'b1;
    assign s_axi_rvalid  = s_axi_arvalid;
    assign s_axi_rresp   = 2'b00;
    assign s_axi_rdata   = control_reg;

    // ------------------------------------------
    // Connect to your existing FSM
    // ------------------------------------------
    wire load_signal = control_reg[0]; // Bit 0 controls your 'load' pin
    
    // AXI-Stream handshaking connections
    // We assert tready so the DMA knows it can send data
    assign s_axis_tready = 1'b1; 
    
    // Connect M_AXIS directly to your FSM outputs
    // M_AXIS_TVALID goes high exactly when your out_valid goes high
    assign m_axis_tdata = fsm_out_data;
    assign m_axis_tvalid = fsm_out_valid;

    wire [7:0] fsm_out_data;
    wire fsm_out_valid;

    // Instantiate YOUR exact FSM
    fsm my_systolic_fsm (
        .clk(clk),
        .rst(aresetn),             // Using AXI reset
        .load(load_signal),        // Controlled via AXI-Lite memory address 0x00
        .in_valid(s_axis_tvalid),  // Data is valid when AXI-Stream says so
        .in_data(s_axis_tdata),    // 8-bit stream from DMA
        .out_data(fsm_out_data),   // 8-bit output 
        .out_valid(fsm_out_valid)  // Output valid flag
    );

endmodule