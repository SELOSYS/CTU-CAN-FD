--------------------------------------------------------------------------------
--
-- CTU CAN FD IP Core
-- Copyright (C) 2021-2023 Ondrej Ille
-- Copyright (C) 2023-2026 Logic Design Services Ltd.
-- Copyright (C) 2026-     SELOSYS Ltd.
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
--  @Purpose:
--    Reference test agent. Executes reference tests.
--
--    Reference test agent is started by test controller agent, when test_type
--    is configured to "reference". Reference test agent resets DUT, configures
--    it, enables it and runs reference test sequence based on selected data
--    set.
--
--    Reference test agent uses CAN agent to apply reference test sequence to
--    DUT and Memory bus agent to access DUT.
--
--    Reference tests are ALWAYS run on 2 MBit/500 KBit with 80 % sample point!
--
--------------------------------------------------------------------------------
-- Revision History:
--    09.4.2021   Created file
--------------------------------------------------------------------------------

library ctu_can_fd_tb;
context ctu_can_fd_tb.tb_common_context;
context ctu_can_fd_tb.rtl_context;

use ctu_can_fd_tb.tb_feature_test_helpers_pkg.all;
use ctu_can_fd_tb.reference_test_agent_pkg.all;
use ctu_can_fd_tb.tb_top_pkg.all;

use ctu_can_fd_tb.reference_data_set_1.all;
use ctu_can_fd_tb.reference_data_set_2.all;
use ctu_can_fd_tb.reference_data_set_3.all;
use ctu_can_fd_tb.reference_data_set_4.all;
use ctu_can_fd_tb.reference_data_set_5.all;
use ctu_can_fd_tb.reference_data_set_6.all;
use ctu_can_fd_tb.reference_data_set_7.all;
use ctu_can_fd_tb.reference_data_set_8.all;
use ctu_can_fd_tb.reference_data_set_9.all;
use ctu_can_fd_tb.reference_data_set_10.all;

entity reference_test_agent is
end entity;


architecture tb of reference_test_agent is

begin

    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------
    -- Test control process
    --
    -- Waits on start request from Test controller agent and runs a test.
    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------
    p_test : process
        -- 2 Mbit / 500 Kbit, 80 % sample point
        variable bus_timing     : t_ctu_bit_time_cfg :=
            (2, 1, 40, 39, 20, 10, 20, 14, 15, 10);
        variable data_set : t_reference_data_set;
        variable driver_item : t_can_driver_entry :=
            ('0', 0 ns, false, (OTHERS => '0'));
        variable rx_frame : t_ctu_frame;
        variable result : boolean;
        variable reference_offset : natural;
        variable refrence_iterations : natural;
    begin

        wait until reference_start = '1';

        -- Pre-set test to be "passed", any error will make it fail
        ctu_vip_test_result.set(true);

        info_m("Configuring Clock agent");
        clock_agent_set_period(default_channel, C_COM_ID_CLK_AGENT, config_db.get("CLK_SYS_PERIOD"));
        clock_agent_set_duty(default_channel,   C_COM_ID_CLK_AGENT, 50);
        clock_agent_set_jitter(default_channel, C_COM_ID_CLK_AGENT, 0 ns);
        clock_agent_start(default_channel,      C_COM_ID_CLK_AGENT);

        info_m("Setting DIO agent for scan_mode = 0");
        dio_agent_drive(default_channel, C_COM_ID_SCAN_MODE_DIO_AGENT, '0');

        info_m("Configuring Reset agent, executing reset");
        rst_agent_polarity_set(default_channel, C_COM_ID_RESET_AGENT,   '0');
        rst_agent_assert(default_channel,       C_COM_ID_RESET_AGENT);
        wait for 10 ns;
        rst_agent_deassert(default_channel,     C_COM_ID_RESET_AGENT);
        wait for 100 ns; -- For reset to internally de-assert!

        info_m("Configuring Memory bus agent");
        mem_bus_master_agent_x_mode_start(default_channel,     C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT);
        mem_bus_master_agent_set_x_mode_setup(default_channel, C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT, 2 ns);
        mem_bus_master_agent_set_x_mode_hold(default_channel,  C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT, 2 ns);
        mem_bus_master_agent_set_output_delay(default_channel, C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT, 4 ns);
        mem_bus_master_agent_start(default_channel,            C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT);

        -- Configure bit timing
        ctu_set_bit_time_cfg(bus_timing, DUT_NODE, default_channel);

        -- Enable CAN controllers
        ctu_turn(true, DUT_NODE, default_channel);
        info_m("DUT is ON");

        -- Wait till integration is over in both nodes
        ctu_wait_err_active(DUT_NODE, default_channel);
        info_m("Bus integration finished");

        if (config_db.get_string("TEST_NAME") = "data_set_1") then
            data_set := C_reference_data_set_1;
        elsif (config_db.get_string("TEST_NAME") = "data_set_2") then
            data_set := C_reference_data_set_2;
        elsif (config_db.get_string("TEST_NAME") = "data_set_3") then
            data_set := C_reference_data_set_3;
        elsif (config_db.get_string("TEST_NAME") = "data_set_4") then
            data_set := C_reference_data_set_4;
        elsif (config_db.get_string("TEST_NAME") = "data_set_5") then
            data_set := C_reference_data_set_5;
        elsif (config_db.get_string("TEST_NAME") = "data_set_6") then
            data_set := C_reference_data_set_6;
        elsif (config_db.get_string("TEST_NAME") = "data_set_7") then
            data_set := C_reference_data_set_7;
        elsif (config_db.get_string("TEST_NAME") = "data_set_8") then
            data_set := C_reference_data_set_8;
        elsif (config_db.get_string("TEST_NAME") = "data_set_9") then
            data_set := C_reference_data_set_9;
        elsif (config_db.get_string("TEST_NAME") = "data_set_10") then
            data_set := C_reference_data_set_10;
        else
            error_m("Invalid reference test data set");
        end if;

        -----------------------------------------------------------------------
        -- Test sequence itself
        -----------------------------------------------------------------------
        rand_int_v(898, reference_offset);
        reference_offset := reference_offset + 1;
        refrence_iterations := config_db.get("REFERENCE_ITERATIONS");

        for frame_index in reference_offset to reference_offset + refrence_iterations loop

            info_m("Testing frame nr: " & integer'image(frame_index - reference_offset));
            info_m("Frame position in dataset: " & integer'image(frame_index));

            info_m("Pushing frame to CAN agent...");
            can_agent_driver_flush(default_channel, C_COM_ID_CAN_AGENT);
            for seq_ind in 1 to data_set(frame_index).seq_len loop

                driver_item.value := data_set(frame_index).seq(seq_ind).value;
                driver_item.drive_time := data_set(frame_index).seq(seq_ind).drive_time;
                can_agent_driver_push_item(default_channel, C_COM_ID_CAN_AGENT, driver_item);
            end loop;

            info_m("Running CAN Agent driver...");
            can_agent_driver_start(default_channel, C_COM_ID_CAN_AGENT);
            can_agent_driver_wait_finish(default_channel, C_COM_ID_CAN_AGENT);

            info_m("Reading out CAN frame...");
            ctu_read_frame(rx_frame, DUT_NODE, default_channel);

            info_m("Comparing received vs golden frame...");
            -- Pre-calculate RWCNT of TX frame
            dlc_to_rwcnt(data_set(frame_index).frame.dlc, data_set(frame_index).frame.rwcnt);
            compare_can_frames(rx_frame, data_set(frame_index).frame, false, result);

            check_m(result, "Frames equal");
        end loop;

        -- Signal test is done.
        if ctu_vip_test_result.get then
            reference_result <= '1';
        else
            reference_result <= '0';
        end if;
        wait for 0 ns;
        reference_done <= '1';
        wait until reference_start = '0';
        reference_done <= '0';
        wait for 0 ns;

    end process;

end architecture;