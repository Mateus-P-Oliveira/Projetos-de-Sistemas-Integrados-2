## DEFINE VARS
set sdc_version 1.5
set_load_unit -picofarads 1

## INPUTS
set_input_transition -min -rise 0.003 [get_ports data_p_in]
set_input_transition -max -rise 0.16 [get_ports data_p_in]
set_input_transition -min -fall 0.003 [get_ports data_p_in]
set_input_transition -max -fall 0.16 [get_ports data_p_in]

set_input_transition -min -rise 0.003 [get_ports data_p_en_in]
set_input_transition -max -rise 0.16 [get_ports data_p_en_in]
set_input_transition -min -fall 0.003 [get_ports data_p_en_in]
set_input_transition -max -fall 0.16 [get_ports data_p_en_in]

set_input_transition -min -rise 0.003 [get_ports  uart_rate_tx_sel]
set_input_transition -max -rise 0.16 [get_ports  uart_rate_tx_sel]
set_input_transition -min -fall 0.003 [get_ports  uart_rate_tx_sel]
set_input_transition -max -fall 0.16 [get_ports  uart_rate_tx_sel]

set_input_transition -min -rise 0.003 [get_ports reset_in]
set_input_transition -max -rise 0.16 [get_ports reset_in]
set_input_transition -min -fall 0.003 [get_ports reset_in]
set_input_transition -max -fall 0.16 [get_ports reset_in]



## CLOCK
create_clock -name clock_in -period 10 [get_ports clock_in]


## OUTPUTS
set_load -min 0.0014 [all_outputs]
set_load -max 0.32 [all_outputs]