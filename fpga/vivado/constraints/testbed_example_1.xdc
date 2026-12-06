set_property PACKAGE_PIN F17     [get_ports clk_100m      ]
set_property IOSTANDARD LVCMOS33 [get_ports clk_100m      ]

set_property PACKAGE_PIN D6      [get_ports aurora_clk_p  ]

set_property PACKAGE_PIN H2      [get_ports aurora_tx_p   ]
set_property PACKAGE_PIN J4      [get_ports aurora_rx_p   ]

set_property PACKAGE_PIN J20 [get_ports clk_gated_i   ]
set_property PACKAGE_PIN G20 [get_ports clk_ungated_i ]
set_property PACKAGE_PIN L20 [get_ports clken0_i      ]
set_property PACKAGE_PIN E20 [get_ports clken1_o      ]
set_property PACKAGE_PIN H18 [get_ports works_o       ]
set_property PACKAGE_PIN F18 [get_ports works_i       ]
set_property PACKAGE_PIN G16 [get_ports reference_i   ]

set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets clk_gated_i_IBUF   ]
set_property CLOCK_DEDICATED_ROUTE FALSE [get_nets clk_ungated_i_IBUF ]

set_property IOSTANDARD LVCMOS33 [get_ports clk_gated_i   ]
set_property IOSTANDARD LVCMOS33 [get_ports clk_ungated_i ]
set_property IOSTANDARD LVCMOS33 [get_ports clken0_i      ]
set_property IOSTANDARD LVCMOS33 [get_ports clken1_o      ]
set_property IOSTANDARD LVCMOS33 [get_ports works_o       ]
set_property IOSTANDARD LVCMOS33 [get_ports works_i       ]
set_property IOSTANDARD LVCMOS33 [get_ports reference_i   ]

###############################################################################
# Timing Constraints
###############################################################################


create_clock -period  10.00 -name clk_100m   [get_ports clk_100m      ]
create_clock -period 160.00 -name clk_gat    [get_ports clk_gated_i   ]
create_clock -period 160.00 -name clk_ungat  [get_ports clk_ungated_i ]
create_clock -period   6.40 -name gtx_refclk [get_ports aurora_clk_p  ]

# clock group between dma and aurora userclk
set_clock_groups -name async_group -asynchronous -group [get_clocks clk_100m] -group [get_clocks user_clk_i] -group [get_clocks {clk_gat clk_ungat}]

set_property LOC GTXE2_CHANNEL_X0Y3 [get_cells u_aurora/inst/kdma_aurora_64b66b_0_core_i/kdma_aurora_64b66b_0_wrapper_i/kdma_aurora_64b66b_0_multi_gt_i/kdma_aurora_64b66b_0_gtx_inst/gtxe2_i]


set_property BITSTREAM.CONFIG.SPI_BUSWIDTH 4 [current_design]
set_property CONFIG_MODE SPIx4 [current_design]