--------------------------------------------------------------------------------
--
-- CTU CAN FD IP Core
-- Copyright (C) 2021-2023 Ondrej Ille
-- Copyright (C) 2023-     Logic Design Services Ltd.s
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this VHDL component and associated documentation files (the "Component"),
-- to use, copy, modify, merge, publish, distribute the Component for
-- non-commercial purposes. Using the Component for commercial purposes is
-- forbidden unless previously agreed with Copyright holder.
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Component.
--
-- THE COMPONENT IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHTHOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
-- FROM, OUT OF OR IN CONNECTION WITH THE COMPONENT OR THE USE OR OTHER DEALINGS
-- IN THE COMPONENT.
--
-- The CAN protocol is developed by Robert Bosch GmbH and protected by patents.
-- Anybody who wants to implement this IP core on silicon has to obtain a CAN
-- protocol license from Bosch.
--
-- -------------------------------------------------------------------------------
--
-- CTU CAN FD IP Core
-- Copyright (C) 2015-2020 MIT License
--
-- Authors:
--     Ondrej Ille <ondrej.ille@gmail.com>
--     Martin Jerabek <martin.jerabek01@gmail.com>
--
-- Project advisors:
-- 	Jiri Novak <jnovak@fel.cvut.cz>
-- 	Pavel Pisa <pisa@cmp.felk.cvut.cz>
--
-- Department of Measurement         (http://meas.fel.cvut.cz/)
-- Faculty of Electrical Engineering (http://www.fel.cvut.cz)
-- Czech Technical University        (http://www.cvut.cz/)
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this VHDL component and associated documentation files (the "Component"),
-- to deal in the Component without restriction, including without limitation
-- the rights to use, copy, modify, merge, publish, distribute, sublicense,
-- and/or sell copies of the Component, and to permit persons to whom the
-- Component is furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Component.
--
-- THE COMPONENT IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHTHOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
-- FROM, OUT OF OR IN CONNECTION WITH THE COMPONENT OR THE USE OR OTHER DEALINGS
-- IN THE COMPONENT.
--
-- The CAN protocol is developed by Robert Bosch GmbH and protected by patents.
-- Anybody who wants to implement this IP core on silicon has to obtain a CAN
-- protocol license from Bosch.
--
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
--  Purpose:
--    API with package for test control.
--
--    Testbench shall implement body of this package.
--
--------------------------------------------------------------------------------
-- Revision History:
--    17.12.2026     Created file
--------------------------------------------------------------------------------

library ctu_can_agents;
context ctu_can_agents.ieee_context;
context ctu_can_agents.agents_deps_context;

library ctu_can_fd_tb;
context ctu_can_fd_tb.tb_common_context;

use ctu_can_fd_tb.tb_feature_test_helpers_pkg.all;
use ctu_can_fd_tb.tb_top_pkg.all;

package body test_controller_agent_api_pkg  is

    procedure initialize_test(
        signal   chn        : inout   t_com_channel
    ) is
        variable init_timestamp     : std_logic_vector(63 downto 0);
    begin

        -----------------------------------------------------------------------
        -- Configure System clock,
        --  - Period based on generic
        -----------------------------------------------------------------------
        info_m("Configuring Clock agent");
        clock_agent_set_period(chn, C_COM_ID_CLK_AGENT, config_db.get("CLK_SYS_PERIOD"));
        clock_agent_set_duty(chn,   C_COM_ID_CLK_AGENT, 50);
        clock_agent_set_jitter(chn, C_COM_ID_CLK_AGENT, 0 ns);
        clock_agent_start(chn,      C_COM_ID_CLK_AGENT);

        -----------------------------------------------------------------------
        -- Configure Timestamp generation
        --  - Step 1
        --  - Each clock cycle
        -----------------------------------------------------------------------
        info_m("Configuring Timestamp agent");
        timestamp_agent_set_step(chn,           C_COM_ID_TIMESTAMP_AGENT, 1);
        timestamp_agent_set_prescaler(chn,      C_COM_ID_TIMESTAMP_AGENT, 1);
        timestamp_agent_timestamp_preset(chn,   C_COM_ID_TIMESTAMP_AGENT, x"0000000000000000");
        timestamp_agent_start(chn,              C_COM_ID_TIMESTAMP_AGENT);

        -----------------------------------------------------------------------
        -- Randomize starting timestamp for better toggle coverage
        -----------------------------------------------------------------------
        rand_logic_vect_v(init_timestamp, 0.5);
        timestamp_agent_timestamp_preset(chn,   C_COM_ID_TIMESTAMP_AGENT, init_timestamp);

        -----------------------------------------------------------------------
        -- DIO agents for DUTs scan_mode, tie low
        -----------------------------------------------------------------------
        dio_agent_drive(chn, C_COM_ID_SCAN_MODE_DIO_AGENT, '0');

        -----------------------------------------------------------------------
        -- Configure Reset agent and Execute reset
        --  - Polarity 0
        -----------------------------------------------------------------------
        info_m("Configuring Reset agent, executing reset");
        rst_agent_polarity_set(chn, C_COM_ID_RESET_AGENT,   '0');
        rst_agent_assert(chn,       C_COM_ID_RESET_AGENT);
        wait for 10 ns;
        rst_agent_deassert(chn,     C_COM_ID_RESET_AGENT);
        wait for 100 ns; -- For reset to internally de-assert!

        -----------------------------------------------------------------------
        -- Configure Memory bus agent
        -----------------------------------------------------------------------
        info_m("Configuring Memory bus agents");
        mem_bus_master_agent_x_mode_start(chn,     C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT);
        mem_bus_master_agent_set_x_mode_setup(chn, C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT, 2 ns);
        mem_bus_master_agent_set_x_mode_hold(chn,  C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT, 2 ns);
        mem_bus_master_agent_set_output_delay(chn, C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT, 4 ns);
        mem_bus_master_agent_start(chn,            C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT);

        if (config_db.get_string("TEST_TYPE") = "feature") then
            mem_bus_master_agent_x_mode_start(chn,     C_COM_ID_TEST_NODE_MEM_BUS_MASTER_AGENT);
            mem_bus_master_agent_set_x_mode_setup(chn, C_COM_ID_TEST_NODE_MEM_BUS_MASTER_AGENT, 2 ns);
            mem_bus_master_agent_set_x_mode_hold(chn,  C_COM_ID_TEST_NODE_MEM_BUS_MASTER_AGENT, 2 ns);
            mem_bus_master_agent_set_output_delay(chn, C_COM_ID_TEST_NODE_MEM_BUS_MASTER_AGENT, 4 ns);
            mem_bus_master_agent_start(chn,            C_COM_ID_TEST_NODE_MEM_BUS_MASTER_AGENT);
        end if;

        -- Pre-set test to be "passed", any error will make it fail
        ctu_vip_test_result.set(true);
    end procedure;

    procedure finalize_test(
        signal   chn        : inout   t_com_channel
    ) is
    begin
        -------------------------------------------------------------------------------------------
        -- Reset the DUT to clean-up
        -------------------------------------------------------------------------------------------
        rst_agent_assert(chn, C_COM_ID_RESET_AGENT);
        wait for 10 ns;
        rst_agent_deassert(chn, C_COM_ID_RESET_AGENT);
        wait for 100 ns;  -- For reset to internally propagate

        clock_agent_stop(chn, C_COM_ID_CLK_AGENT);

    end procedure;

end package body;