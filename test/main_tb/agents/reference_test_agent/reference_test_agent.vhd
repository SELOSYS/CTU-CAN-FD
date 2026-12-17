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
        variable bus_timing             : t_ctu_bit_time_cfg;
        variable data_set               : t_reference_data_set;
        variable driver_item            : t_can_driver_entry := ('0', 0 ns, false, (OTHERS => '0'));
        variable rx_frame               : t_ctu_frame;
        variable result                 : boolean;
        variable refrence_iterations    : natural;

        variable elem_test_from         : integer;
        variable elem_test_to           : integer;
    begin

        wait until reference_start = '1';

        -- Pre-set test to be "passed", any error will make it fail
        ctu_vip_test_result.set(true);

        info_m("***************************************************************");
        info_m("Configuring DUTs Bit timing:");
        info_m("***************************************************************");

        bus_timing.tq_nbt   := config_db.get("BRP");
        bus_timing.tq_dbt   := config_db.get("BRP_FD");
        bus_timing.prop_nbt := config_db.get("PROP");
        bus_timing.ph1_nbt  := config_db.get("PH_1");
        bus_timing.ph2_nbt  := config_db.get("PH_2");
        bus_timing.sjw_nbt  := config_db.get("SJW");
        bus_timing.prop_dbt := config_db.get("PROP_FD");
        bus_timing.ph1_dbt  := config_db.get("PH_1_FD");
        bus_timing.ph2_dbt  := config_db.get("PH_2_FD");
        bus_timing.sjw_dbt  := config_db.get("SJW_FD");

        ctu_set_bit_time_cfg(bus_timing, DUT_NODE, default_channel);

        info_m("***************************************************************");
        info_m("Enable DUT:");
        info_m("***************************************************************");
        ctu_turn(true, DUT_NODE, default_channel);

        info_m("DUT is ON");

        -- Wait till integration is over in both nodes
        ctu_wait_err_active(DUT_NODE, default_channel);

        info_m("***************************************************************");
        info_m("DUT initialized");
        info_m("***************************************************************");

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

        elem_test_from := config_db.get("ELEM_TEST_FROM");
        elem_test_to := config_db.get("ELEM_TEST_TO");

        if (elem_test_from = 0 and elem_test_to = 0) then
            elem_test_from := 1;
            elem_test_to   := 1000;
        end if;

        if (elem_test_from < 1 or elem_test_from > 1000 or
            elem_test_to   < 1 or elem_test_to   > 1000 or
            elem_test_from > elem_test_to)
        then
            error_m("Invalid elementary test configuration: " & LF &
                    "   ELEM_TEST_FROM: " & integer'image(elem_test_from) & LF &
                    "   ELEM_TEST_TO:   " & integer'image(elem_test_to));
        end if;

        for frame_index in elem_test_from to elem_test_to loop

            info_m("Testing frame nr: " & integer'image(frame_index));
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