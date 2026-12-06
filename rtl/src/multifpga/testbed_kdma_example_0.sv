module testbed_kdma_example_0 #(
    parameter     BAR_COUNT                             = 4         ,

    parameter     DMA_CHANNEL_COUNT                     = 1         ,
    parameter     PIPELINE_CAPACITY                     = 4         ,

    parameter     DMA_BYTES_WIDTH                       = 22        ,
    parameter     DMA_OFFFSET_WIDTH                     = 22        ,

    parameter int DMA_WORD_BYTES    [DMA_CHANNEL_COUNT] = '{1{64  }},
    parameter int DMA_WQ_DEPTH      [DMA_CHANNEL_COUNT] = '{1{64  }},
    parameter int DMA_RQ_DEPTH      [DMA_CHANNEL_COUNT] = '{1{64  }},
    parameter     DMA_TQ_DEPTH                          = 8         ,

    parameter     MAX_WQ_DEPTH                          = 64        ,
    parameter     MAX_RQ_DEPTH                          = 64        ,

    parameter DMA_WQ_ADDR_WIDTH = $clog2(MAX_WQ_DEPTH),
    parameter DMA_RQ_ADDR_WIDTH = $clog2(MAX_RQ_DEPTH)
) (
    input  logic clk_100m     ,

    input  logic aurora_clk_p ,
    input  logic aurora_clk_n ,

    input  logic aurora_rx_p  ,
    input  logic aurora_rx_n  ,
    output logic aurora_tx_p  ,
    output logic aurora_tx_n  ,

    input  logic pcie_clk_in_p,
    input  logic pcie_clk_in_n,

    input  logic perst_n      ,

    output logic pci_exp_tx0_p,
    output logic pci_exp_tx0_n,
    output logic pci_exp_tx1_p,
    output logic pci_exp_tx1_n,
    output logic pci_exp_tx2_p,
    output logic pci_exp_tx2_n,
    output logic pci_exp_tx3_p,
    output logic pci_exp_tx3_n,

    input  logic pci_exp_rx0_p,
    input  logic pci_exp_rx0_n,
    input  logic pci_exp_rx1_p,
    input  logic pci_exp_rx1_n,
    input  logic pci_exp_rx2_p,
    input  logic pci_exp_rx2_n,
    input  logic pci_exp_rx3_p,
    input  logic pci_exp_rx3_n,

    output logic clk_gated_o  ,
    output logic clk_ungated_o,
    output logic clken0_o     ,
    input  logic clken1_i     ,
    output logic dma_resetn_o 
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

    logic dma_clk;

    logic [31:0] counter = '0;

    logic [31:0] slowclk_counter = '0;
    logic        slowclk_gated       ;
    logic        slowclk_ungated     ;
    logic        slowclk             ;

    assign slowclk = slowclk_counter[4];

    always_ff @(posedge clk_100m) begin
        slowclk_counter <= slowclk_counter + 1;
    end

    assign pma_init = counter < 100;
    assign reset_pb = counter < 150;

    assign works_o  = ~(counter < 150);

    always_ff @(posedge clk_100m) begin : blockName
        counter <= (counter == 150) ? counter : counter + 1;
    end

    logic                       dma_wrdata_valid [DMA_CHANNEL_COUNT];
    logic                       dma_wrdata_ready [DMA_CHANNEL_COUNT];
    logic [DMA_WQ_ADDR_WIDTH:0] dma_wrdata_count [DMA_CHANNEL_COUNT];
    logic [127:0]               dma_wrdata_data  [DMA_CHANNEL_COUNT];

    logic                       dma_rddata_valid [DMA_CHANNEL_COUNT];
    logic                       dma_rddata_ready [DMA_CHANNEL_COUNT];
    logic [DMA_RQ_ADDR_WIDTH:0] dma_rddata_free  [DMA_CHANNEL_COUNT];
    logic [127:0]               dma_rddata_data  [DMA_CHANNEL_COUNT];

    logic [DMA_CHANNEL_COUNT-1:0]       wrdata_valid_wr;
    logic [DMA_CHANNEL_COUNT-1:0]       wrdata_ready_wr;
    logic [DMA_CHANNEL_COUNT*128 - 1:0] wrdata_data_wr ;

    logic [DMA_CHANNEL_COUNT-1:0]       rddata_valid_rd;
    logic [DMA_CHANNEL_COUNT-1:0]       rddata_ready_rd;
    logic [DMA_CHANNEL_COUNT*128 - 1:0] rddata_data_rd ;

    logic slowdma_rstn;
    sync_rst u_sync_rst_slow (
        .rst_n_i  (dma_resetn_o   ),

        .clk_tgt  (slowclk_ungated),
        .rst_n_o  (slowdma_rstn   )
    );

    logic aurora_clk_rstn;
    sync_rst u_sync_rst_aur (
        .rst_n_i  (dma_resetn_o   ),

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

    BUFG slowclk_buf (.I(slowclk), .O(slowclk_ungated));
    BUFGCE slowclk_gated_buf (.I(slowclk), .O(slowclk_gated), .CE(clken0_o & clken1_i));

    testbed_multifpga_cont #(
        .INPUT_WIDTH  (DMA_CHANNEL_COUNT + DMA_CHANNEL_COUNT*128 + DMA_CHANNEL_COUNT),
        .OUTPUT_WIDTH (DMA_CHANNEL_COUNT + DMA_CHANNEL_COUNT*128 + DMA_CHANNEL_COUNT),
        .TXRX_WIDTH   (64                                                           )
    ) u_testbed_multifpga_cont (
        .signal_clk_i        (slowclk_ungated      ),
        .signal_rstn_i       (slowdma_rstn         ),

        .signal_clk_enable_o (clken0_o             ),

        .input_i             ({rddata_valid_rd, rddata_data_rd, wrdata_ready_wr}),
        .output_o            ({wrdata_valid_wr, wrdata_data_wr, rddata_ready_rd}),

        .txrx_clk_i          (user_clk             ),
        .txrx_rstn_i         (aurora_clk_rstn      ),

        .aur_tx_valid_o      (tx_valid             ),
        .aur_tx_ready_i      (tx_ready             ),
        .aur_tx_data_o       (tx_data              ),

        .aur_rx_valid_i      (rx_valid             ),
        .aur_rx_data_i       (rx_data              )
    );

    ODDR #(
        .DDR_CLK_EDGE("SAME_EDGE"),
        .INIT(1'b0),
        .SRTYPE("SYNC")
    ) ungated (
        .Q (clk_ungated_o   ),
        .C (slowclk_ungated ),
        .CE(1'b1            ),
        .D1(1'b0            ),
        .D2(1'b1            ),
        .R (1'b0            ),
        .S (1'b0            ) 
    );

    ODDR #(
        .DDR_CLK_EDGE("SAME_EDGE"),
        .INIT(1'b0),
        .SRTYPE("SYNC")
    ) gated (
        .Q (clk_gated_o   ),
        .C (slowclk_gated ),
        .CE(1'b1          ),
        .D1(1'b1          ),
        .D2(1'b0          ),
        .R (1'b0          ),
        .S (1'b0          ) 
    );

    kdma_toplevel #(
        .BAR_COUNT         (BAR_COUNT        ),

        .DMA_CHANNEL_COUNT (DMA_CHANNEL_COUNT),
        .PIPELINE_CAPACITY (PIPELINE_CAPACITY),

        .DMA_BYTES_WIDTH   (DMA_BYTES_WIDTH  ),
        .DMA_OFFFSET_WIDTH (DMA_OFFFSET_WIDTH),

        .DMA_WORD_BYTES    (DMA_WORD_BYTES   ),
        .DMA_WQ_DEPTH      (DMA_WQ_DEPTH     ),
        .DMA_RQ_DEPTH      (DMA_RQ_DEPTH     ),
        .DMA_TQ_DEPTH      (DMA_TQ_DEPTH     ),

        .MAX_WQ_DEPTH      (MAX_WQ_DEPTH     ),
        .MAX_RQ_DEPTH      (MAX_RQ_DEPTH     )
    ) u_kdma_toplevel (
        .clk_in_p           (pcie_clk_in_p   ),
        .clk_in_n           (pcie_clk_in_n   ),

        .sys_rst_n          (perst_n         ),

        .pci_exp_tx0_p      (pci_exp_tx0_p   ),
        .pci_exp_tx0_n      (pci_exp_tx0_n   ),
        .pci_exp_tx1_p      (pci_exp_tx1_p   ),
        .pci_exp_tx1_n      (pci_exp_tx1_n   ),
        .pci_exp_tx2_p      (pci_exp_tx2_p   ),
        .pci_exp_tx2_n      (pci_exp_tx2_n   ),
        .pci_exp_tx3_p      (pci_exp_tx3_p   ),
        .pci_exp_tx3_n      (pci_exp_tx3_n   ),

        .pci_exp_rx0_p      (pci_exp_rx0_p   ),
        .pci_exp_rx0_n      (pci_exp_rx0_n   ),
        .pci_exp_rx1_p      (pci_exp_rx1_p   ),
        .pci_exp_rx1_n      (pci_exp_rx1_n   ),
        .pci_exp_rx2_p      (pci_exp_rx2_p   ),
        .pci_exp_rx2_n      (pci_exp_rx2_n   ),
        .pci_exp_rx3_p      (pci_exp_rx3_p   ),
        .pci_exp_rx3_n      (pci_exp_rx3_n   ),

        .dma_wrdata_valid_i (dma_wrdata_valid),
        .dma_wrdata_ready_o (dma_wrdata_ready),
        .dma_wrdata_count_i (dma_wrdata_count),
        .dma_wrdata_data_i  (dma_wrdata_data ),

        .dma_rddata_valid_o (dma_rddata_valid),
        .dma_rddata_ready_i (dma_rddata_ready),
        .dma_rddata_free_i  (dma_rddata_free ),
        .dma_rddata_data_o  (dma_rddata_data ),

        .user_psel_o        (                ),
        .user_penable_o     (                ),
        .user_pready_i      ('1              ),
        .user_paddr_o       (                ),
        .user_pwrite_o      (                ),
        .user_pwdata_o      (                ),
        .user_pstrb_o       (                ),
        .user_prdata_i      ('0              ),

        .user_irq_i         ('0              ),

        .dma_clk_o          (dma_clk         ),
        .dma_resetn_o       (dma_resetn_o    ),
        .pcie_resetn_o      (                )
    );

    testbed_ila_0 u_ila_0 (
        .clk          (dma_clk        ),
        .trig_out     (               ),
        .trig_out_ack ('1             ),
        .trig_in      ('0             ),
        .trig_in_ack  (               ),
        .probe0       (slowdma_rstn   ),
        .probe1       (slowclk_gated  ),
        .probe2       (rddata_data_rd ),
        .probe3       (rddata_valid_rd),
        .probe4       (rddata_ready_rd),
        .probe5       (wrdata_data_wr ),
        .probe6       (wrdata_valid_wr),
        .probe7       (wrdata_ready_wr)
    );

    testbed_ila_0 u_ila_1 (
        .clk          (dma_clk            ),
        .trig_out     (                   ),
        .trig_out_ack ('1                 ),
        .trig_in      ('0                 ),
        .trig_in_ack  (                   ),
        .probe0       (dma_wrdata_valid[0]),
        .probe1       (dma_wrdata_ready[0]),
        .probe2       (dma_wrdata_count[0]),
        .probe3       (dma_wrdata_data [0]),
        .probe4       (dma_rddata_valid[0]),
        .probe5       (dma_rddata_ready[0]),
        .probe6       (dma_rddata_free [0]),
        .probe7       (dma_rddata_data [0])
    );

    generate
        genvar i;
        
        for (i = 0; i < DMA_CHANNEL_COUNT; i++) begin : dma_fifos
            cdc_stream_afifo #(
                .DATA_WIDTH (128                    ),
                .ADDR_WIDTH ($clog2(DMA_RQ_DEPTH[i]))
            ) dmard_fifo (
                .clk_wr   (dma_clk                      ),
                .rst_n_wr (dma_resetn_o                 ),

                .data_i   (dma_rddata_data [i]          ),
                .valid_i  (dma_rddata_valid[i]          ),
                .ready_o  (dma_rddata_ready[i]          ),
                .free_o   (dma_rddata_free [i]          ),

                .clk_rd   (slowclk_gated                ),
                .rst_n_rd (slowdma_rstn                 ),

                .data_o   (rddata_data_rd [i*128 +: 128]),
                .valid_o  (rddata_valid_rd[i]           ),
                .ready_i  (rddata_ready_rd[i]           ),
                .count_o  (                             )
            );

            cdc_stream_afifo #(
                .DATA_WIDTH (128                    ),
                .ADDR_WIDTH ($clog2(DMA_WQ_DEPTH[i]))
            ) dmawr_fifo (
                .clk_wr   (slowclk_gated                ),
                .rst_n_wr (slowdma_rstn                 ),

                .data_i   (wrdata_data_wr [i*128 +: 128]),
                .valid_i  (wrdata_valid_wr[i]           ),
                .ready_o  (wrdata_ready_wr[i]           ),
                .free_o   (                             ),

                .clk_rd   (dma_clk                      ),
                .rst_n_rd (dma_resetn_o                 ),

                .data_o   (dma_wrdata_data [i]          ),
                .valid_o  (dma_wrdata_valid[i]          ),
                .ready_i  (dma_wrdata_ready[i]          ),
                .count_o  (dma_wrdata_count[i]          )
            );
        end
    endgenerate
    
endmodule