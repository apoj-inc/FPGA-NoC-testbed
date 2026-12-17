###############################################################################
# Timing Constraints
###############################################################################


create_clock -period  10.00 -name clk_100m   [get_ports clk_100m            ]
create_clock -period 160.00 -name clk_gat    [get_pins  slowclk_gated_buf/O ]
create_clock -period 160.00 -name clk_ungat  [get_pins  slowclk_buf/O       ]
create_clock -period   6.40 -name gtx_refclk [get_ports aurora_clk_p        ]

# clock group between dma and aurora userclk
set_clock_groups -name async_group -asynchronous -group [get_clocks clk_100m] -group [get_clocks {clk_gat clk_ungat}] -group [get_clocks user_clk_i]