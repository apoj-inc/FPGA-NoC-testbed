module testbed_example_1 (
    input  logic clk_100m     ,

    input  logic aurora_clk_p ,
    input  logic aurora_clk_n ,

    input  logic aurora_rx_p  ,
    input  logic aurora_rx_n  ,
    output logic aurora_tx_p  ,
    output logic aurora_tx_n  ,

    input  logic clk_gated_i  ,
    input  logic clk_ungated_i,
    input  logic clken0_i     ,
    output logic clken1_o     ,
    output logic works_o      ,
    input  logic works_i      ,
    input  logic reference_i  
);
    logic        pma_init;
    logic        reset_pb;

    logic        user_clk;
    logic        sys_rst ;

    logic        tx_valid;
    logic        tx_ready;
    logic [63:0] tx_data ;

    logic        rx_valid;
    logic [63:0] rx_data ;

    logic [31:0] counter = '0;

    assign pma_init = counter < 100;
    assign reset_pb = counter < 150;

    assign works_o  = ~(counter < 150);

    always_ff @(posedge clk_100m) begin : blockName
        counter <= (counter == 150) ? counter : counter + 1;
    end

    logic [31:0] slowclk_counter = '0;
    logic        slowclk_gated       ;
    logic        slowclk_ungated     ;

    always_ff @(posedge clk_100m) begin
        slowclk_counter <= slowclk_counter + 1;
    end

    logic [31:0] transfer_counter_send = '0;
    logic [31:0] transfer_counter_recv     ;

    always_ff @(posedge slowclk_gated or negedge works_i) begin
        if (!works_i) begin
            transfer_counter_send <= '0;
        end
        else begin
            transfer_counter_send <= transfer_counter_send + 1;
        end
    end

    kdma_aurora_64b66b_0 u_aurora (
        .pma_init          (pma_init    ),
        .reset_pb          (reset_pb    ),

        .drp_clk_in        (clk_100m    ),
        .init_clk          (clk_100m    ),

        .gt_refclk1_p      (aurora_clk_p),
        .gt_refclk1_n      (aurora_clk_n),

        .rxp               (aurora_rx_p ),
        .rxn               (aurora_rx_n ),
        .txp               (aurora_tx_p ),
        .txn               (aurora_tx_n ),

        .user_clk_out      (user_clk ),
        .sys_reset_out     (sys_rst  ),

        .s_axi_tx_tvalid   (tx_valid ),
        .s_axi_tx_tready   (tx_ready ),
        .s_axi_tx_tdata    (tx_data  ),

        .m_axi_rx_tvalid   (rx_valid ),
        .m_axi_rx_tdata    (rx_data  ),

        .s_axi_awaddr      ('0       ),
        .s_axi_araddr      ('0       ),
        .s_axi_wdata       ('0       ),
        .s_axi_wstrb       ('0       ),
        .s_axi_awvalid     ('0       ),
        .s_axi_rready      ('1       ),
        .s_axi_bready      ('1       ),
        .s_axi_arvalid     ('0       ),
        .s_axi_wvalid      ('0       ),

        .gt_rxcdrovrden_in ('0       ),
        .power_down        ('0       ),
        .loopback          ('0       )
    );

    BUFG slowclk_gated_buf (.I(clk_gated_i  ), .O(slowclk_gated  ));
    BUFG slowclk_buf (.I(clk_ungated_i), .O(slowclk_ungated));

    testbed_multifpga_cont #(
        .INPUT_WIDTH  (32),
        .OUTPUT_WIDTH (32),
        .TXRX_WIDTH   (64)
    ) u_testbed_multifpga_cont (
        .signal_clk_i        (slowclk_ungated      ),
        .signal_rstn_i       (works_i              ),

        .signal_clk_enable_o (clken1_o             ),

        .input_i             (transfer_counter_send[31:1]),
        .output_o            (transfer_counter_recv),


        .txrx_clk_i          (user_clk             ),
        .txrx_rstn_i         (works_i              ),

        .aur_tx_valid_o      (tx_valid             ),
        .aur_tx_ready_i      (tx_ready             ),
        .aur_tx_data_o       (tx_data              ),

        .aur_rx_valid_i      (rx_valid             ),
        .aur_rx_data_i       (rx_data              )
    );

    testbed_ila_0 u_ila_aurora (
        .clk    (user_clk ),

        .probe0 (sys_rst ),
        .probe1 (tx_valid),
        .probe2 (tx_ready),
        .probe3 (tx_data ),
        .probe4 (rx_valid),
        .probe5 (rx_data ),
        .probe6 ('0      ),
        .probe7 ('0      ),

        .trig_out     (  ),
        .trig_out_ack ('1),
        .trig_in      ('0),
        .trig_in_ack  (  )
    );

    logic        clk_gated_i_sync          ;
    logic        clk_ungated_i_sync        ;
    logic [31:0] transfer_counter_send_sync;
    logic [31:0] transfer_counter_recv_sync;
    logic        clken0_i_sync             ;
    logic        clken1_o_sync             ;
    logic        reference_i_sync          ;

    sync_ff #(
        .DATA_WIDTH (64)
    ) (
        .data_i   (
            {
                clk_gated_i          ,
                clk_ungated_i        ,
                transfer_counter_send,
                transfer_counter_recv,
                clken0_i             ,
                clken1_o             ,
                reference_i           
            }
        ),
        .clk_rd   (clk_100m),
        .rst_n_rd ('1      ),
        .data_o   (
            {
                clk_gated_i_sync          ,
                clk_ungated_i_sync        ,
                transfer_counter_send_sync,
                transfer_counter_recv_sync,
                clken0_i_sync             ,
                clken1_o_sync             ,
                reference_i_sync           
            }
        )
    );

    testbed_ila_0 u_ila_sys (
        .clk    (clk_100m                  ),

        .probe0 (clk_gated_i_sync          ),
        .probe1 (clk_ungated_i_sync        ),
        .probe2 (transfer_counter_send_sync),
        .probe3 (transfer_counter_recv_sync),
        .probe4 (clken0_i_sync             ),
        .probe5 (clken1_o_sync             ),
        .probe6 (reference_i_sync          ),
        .probe7 ('0                        ),

        .trig_out     (  ),
        .trig_out_ack ('1),
        .trig_in      ('0),
        .trig_in_ack  (  )
    );
    
endmodule