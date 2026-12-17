set_property PACKAGE_PIN F17     [get_ports clk_100m      ]
set_property IOSTANDARD LVCMOS33 [get_ports clk_100m      ]

set_property PACKAGE_PIN D6      [get_ports aurora_clk_p  ]

set_property PACKAGE_PIN H2      [get_ports aurora_tx_p   ]
set_property PACKAGE_PIN J4      [get_ports aurora_rx_p   ]

set_property PACKAGE_PIN H17 [get_ports clk_gated_i    ]
set_property PACKAGE_PIN G17 [get_ports clk_ungated_i  ]
set_property PACKAGE_PIN J20 [get_ports clken0_i       ]
set_property PACKAGE_PIN K20 [get_ports clken1_o       ]
set_property PACKAGE_PIN G20 [get_ports dma_resetn_i   ]

set_property IOSTANDARD LVCMOS33 [get_ports clk_gated_i   ]
set_property IOSTANDARD LVCMOS33 [get_ports clk_ungated_i ]
set_property IOSTANDARD LVCMOS33 [get_ports clken0_i      ]
set_property IOSTANDARD LVCMOS33 [get_ports clken1_o      ]
set_property IOSTANDARD LVCMOS33 [get_ports dma_resetn_i  ]


set_property LOC GTXE2_CHANNEL_X0Y3 [get_cells u_aurora/inst/kdma_aurora_64b66b_0_core_i/kdma_aurora_64b66b_0_wrapper_i/kdma_aurora_64b66b_0_multi_gt_i/kdma_aurora_64b66b_0_gtx_inst/gtxe2_i]


set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 4 [current_design]
set_property CONFIG_MODE SPIx4 [current_design]