module testbed_kdma_example_1 #(
    parameter DMA_CHANNEL_COUNT = 1
) (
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
    input  logic dma_resetn_i 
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

    logic        slowclk_gated       ;
    logic        slowclk_ungated     ;

    logic [DMA_CHANNEL_COUNT-1:0]       wrdata_valid_wr;
    logic [DMA_CHANNEL_COUNT-1:0]       wrdata_ready_wr;
    logic [DMA_CHANNEL_COUNT*128 - 1:0] wrdata_data_wr ;

    logic [DMA_CHANNEL_COUNT-1:0]       rddata_valid_rd;
    logic [DMA_CHANNEL_COUNT-1:0]       rddata_ready_rd;
    logic [DMA_CHANNEL_COUNT*128 - 1:0] rddata_data_rd ;

    logic slowdma_rstn;
    sync_rst u_sync_rst_slow (
        .rst_n_i  (dma_resetn_i   ),

        .clk_tgt  (slowclk_ungated),
        .rst_n_o  (slowdma_rstn   )
    );

    logic aurora_clk_rstn;
    sync_rst u_sync_rst_aur (
        .rst_n_i  (dma_resetn_i   ),

        .clk_tgt  (user_clk       ),
        .rst_n_o  (aurora_clk_rstn)
    );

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

    BUFG slowclk_gated_buf (.I(clk_gated_i), .O(slowclk_gated  ));
    BUFG slowclk_buf (.I(clk_ungated_i), .O(slowclk_ungated));

    testbed_multifpga_cont #(
        .INPUT_WIDTH  (DMA_CHANNEL_COUNT + DMA_CHANNEL_COUNT*128 + DMA_CHANNEL_COUNT),
        .OUTPUT_WIDTH (DMA_CHANNEL_COUNT + DMA_CHANNEL_COUNT*128 + DMA_CHANNEL_COUNT),
        .TXRX_WIDTH   (64                                                           )
    ) u_testbed_multifpga_cont (
        .signal_clk_i        (slowclk_ungated      ),
        .signal_rstn_i       (slowdma_rstn         ),

        .signal_clk_enable_o (clken1_o             ),

        .input_i             ({wrdata_valid_wr, wrdata_data_wr, rddata_ready_rd}),
        .output_o            ({rddata_valid_rd, rddata_data_rd, wrdata_ready_wr}),


        .txrx_clk_i          (user_clk             ),
        .txrx_rstn_i         (aurora_clk_rstn      ),

        .aur_tx_valid_o      (tx_valid             ),
        .aur_tx_ready_i      (tx_ready             ),
        .aur_tx_data_o       (tx_data              ),

        .aur_rx_valid_i      (rx_valid             ),
        .aur_rx_data_i       (rx_data              )
    );

    generate
        genvar i;
        
        for (i = 0; i < DMA_CHANNEL_COUNT; i++) begin : file_fifos
            stream_fifo #(
                .DATA_WIDTH (128 ),
                .FIFO_DEPTH (1024)
            ) file_fifo (
                .ACLK    (slowclk_gated                ),
                .ARESETn (slowdma_rstn                 ),

                .data_i  (rddata_data_rd [i*128 +: 128]),
                .valid_i (rddata_valid_rd[i]           ),
                .ready_o (rddata_ready_rd[i]           ),
                .free_o  (),

                .data_o  (wrdata_data_wr [i*128 +: 128]),
                .valid_o (wrdata_valid_wr[i]           ),
                .ready_i (wrdata_ready_wr[i]           ),
                .count_o (                             )
            );
        end
    endgenerate
    
endmodule