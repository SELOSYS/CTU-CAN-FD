--------------------------------------------------------------------------------
--
-- CTU CAN FD IP Core
-- Copyright (C) 2021-present Ondrej Ille
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this VHDL component and associated documentation files (the "Component"),
-- to use, copy, modify, merge, publish, distribute the Component for
-- educational, research, evaluation, self-interest purposes. Using the
-- Component for commercial purposes is forbidden unless previously agreed with
-- Copyright holder.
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
-- @TestInfoStart
--
-- @Purpose:
--  TXT Buffer hazard test
--
-- @Verifies:
--  @1. If one TXT buffer is already validated (A), and validation
--      of another TXT buffer (B) with higher priority ends at the same time
--      as Lock command is issued by Protocol control.
--
-- @Test sequence:
--  @1. Configure TXT Buffer 2 to be higher priority then TXT Buffer 1
--      in DUT Node.
--  @2. Generate two random frames (TX1 and TX2). Insert them to TXT Buffers
--      1 and 2 respectively. Generate helper frame with highest identifier
--      (to loose arbitration always), and insert it for transmission by Test Node.
--  @3. Loop with incrementing i from 0:
--      @3.1 Wait until sample point in Test Node, issue Set Ready to its TXT Buffer
--      @3.2 Wait again until sample point and then until start of next bit in
--           Test Node. Now Test Node should be starting to transmit SOF.
--           Issue "Set ready" to TXT Buffer 1.
--      @3.3 Wait for i clock cycles and issue "Set ready" to TXT Bufer 2.
--      @3.4 Wait until DUT node becomes transmitter, and then wait until
--           it is idle (it has transmitted both frames).
--      @3.5 Read two received frames from Test Node (RX1 and RX2).
--      @3.6 Check that either is valid:
--              - TX1 = RX1 and TX2 = RX2
--              - TX1 = RX2 and TX2 = RX1
--
-- @TestInfoEnd
--------------------------------------------------------------------------------
-- Revision History:
--      17.12.2026   Created file
--------------------------------------------------------------------------------

Library ctu_can_fd_tb;
context ctu_can_fd_tb.ieee_context;
context ctu_can_fd_tb.rtl_context;
context ctu_can_fd_tb.tb_common_context;

use ctu_can_fd_tb.feature_test_agent_pkg.all;
use ctu_can_fd_tb.clk_gen_agent_pkg.all;

package txt_buffer_hazard_2_ftest is
    procedure txt_buffer_hazard_2_ftest_exec(
        signal      chn             : inout  t_com_channel
    );
end package;


package body txt_buffer_hazard_2_ftest is

    procedure txt_buffer_hazard_2_ftest_exec(
        signal      chn             : inout  t_com_channel
    ) is
        variable CAN_frame_aux      :       SW_CAN_frame_type;
        variable CAN_frame_tx_1     :       SW_CAN_frame_type;
        variable CAN_frame_tx_2     :       SW_CAN_frame_type;
        variable CAN_frame_rx_1     :       SW_CAN_frame_type;
        variable CAN_frame_rx_2     :       SW_CAN_frame_type;
        variable equal_tx_1_rx_1    :       boolean;
        variable equal_tx_2_rx_2    :       boolean;
        variable equal_tx_1_rx_2    :       boolean;
        variable equal_tx_2_rx_1    :       boolean;
        variable bus_timing         :       bit_time_config_type;
        variable ph1_cycles         :       natural;
        variable rx_buf_info        :       SW_RX_Buffer_info;
        constant C_HIGHEST_ID       :       natural := 2 ** 29 - 1;
    begin

        -----------------------------------------------------------------------
        -- @1. Configure TXT Buffer 2 to be higher priority then TXT Buffer 1
        --     in DUT Node.
        -----------------------------------------------------------------------
        info_m("Step 1");

        CAN_configure_tx_priority(1, 1, DUT_NODE, chn);
        CAN_configure_tx_priority(2, 2, DUT_NODE, chn);

        -- Sweep "Set ready" of TXT Buffer 2 over PH1 of nominal bit time,
        -- so that its validation hits the moment when Protocol control locks
        -- TXT Buffer 1 while dominant bit is being transmitted
        CAN_read_timing_v(bus_timing, DUT_NODE, chn);
        ph1_cycles := bus_timing.tq_nbt *
                           (bus_timing.prop_nbt + bus_timing.ph1_nbt);
        info_m("Nominal PH1 + SYNC in clock cycles: " &
               integer'image(ph1_cycles));

        -----------------------------------------------------------------------
        -- @2. Generate two random frames (TX1 and TX2). Insert them to TXT
        --     Buffers 1 and 2 respectively. Generate helper frame with highest
        --     identifier (to loose arbitration always), and insert it for
        --     transmission by Test Node.
        -----------------------------------------------------------------------
        info_m("Step 2");

        loop
            CAN_generate_frame(CAN_frame_tx_1);
            -- Generate frames that have some data words, but not to overflow
            -- the smallest possible RX buffer. Also make sure these win arbitration
            -- over Test Nodes frame.
            exit when CAN_frame_tx_1.data_length > 0   and
                      CAN_frame_tx_1.data_length <= 16 and
                      CAN_frame_tx_1.identifier < C_HIGHEST_ID;
        end loop;

        loop
            -- Generate frames that have some data words, but not to overflow
            -- the smallest possible RX buffer. Also make sure these win arbitration
            -- over Test Nodes frame.
            CAN_generate_frame(CAN_frame_tx_2);
            -- Generate frames that have some data words, but not to overflow
            -- the smallest possible RX buffer. Also make sure these win arbitration
            -- over Test Nodes frame.
            exit when CAN_frame_tx_2.data_length > 0   and
                      CAN_frame_tx_2.data_length <= 16 and
                      CAN_frame_tx_2.identifier < C_HIGHEST_ID;
        end loop;

        CAN_generate_frame(CAN_frame_aux);
        CAN_frame_aux.ident_type := EXTENDED;
        CAN_frame_aux.identifier := C_HIGHEST_ID;

        CAN_insert_TX_frame(CAN_frame_tx_1, 1, DUT_NODE, chn);
        CAN_insert_TX_frame(CAN_frame_tx_2, 2, DUT_NODE, chn);

        CAN_insert_TX_frame(CAN_frame_aux, 1, TEST_NODE, chn);

        -----------------------------------------------------------------------
        -- @3. Loop with incrementing i from 0:
        -----------------------------------------------------------------------
        info_m("Step 3");

        for i in 0 to ph1_cycles loop
            info_m("Step 3, iteration: " & integer'image(i));

            -------------------------------------------------------------------
            -- @3.1 Wait until sample point in Test Node, issue Set Ready to
            --      its TXT Buffer 1.
            -------------------------------------------------------------------
            info_m("Step 3.1");

            CAN_wait_sample_point(TEST_NODE, chn);
            send_TXT_buf_cmd(buf_set_ready, 1, TEST_NODE, chn);

            -------------------------------------------------------------------
            -- @3.2 Wait again until sample point and then until start of next
            --      bit in Test Node. Now Test Node should be starting to
            --      transmit SOF. Issue "Set ready" to TXT Buffer 1.
            -------------------------------------------------------------------
            info_m("Step 3.2");

            CAN_wait_sample_point(TEST_NODE, chn);
            CAN_wait_sync_seg(TEST_NODE, chn);

            send_TXT_buf_cmd(buf_set_ready, 1, DUT_NODE, chn);

            -------------------------------------------------------------------
            -- @3.3 Wait for i clock cycles and issue "Set ready" to TXT Bufer 2.
            -------------------------------------------------------------------
            info_m("Step 3.3");

            for j in 1 to i loop
                clk_agent_wait_cycle(chn);
            end loop;
            send_TXT_buf_cmd(buf_set_ready, 2, DUT_NODE, chn);

            release_bus_level(chn);

            -------------------------------------------------------------------
            -- @3.3 Wait until DUT node becomes transmitter, and then wait
            --      until it is idle (it has transmitted both frames).
            -------------------------------------------------------------------
            info_m("Step 3.3");

            CAN_wait_tx_rx_start(true, false, DUT_NODE, chn);
            CAN_wait_bus_idle(DUT_NODE, chn);
            CAN_wait_bus_idle(TEST_NODE, chn);

            -- Make sure both frames were really received by Test node.
            get_rx_buf_state(rx_buf_info, TEST_NODE, chn);
            check_m(rx_buf_info.rx_frame_count = 2,
                    "Two frames received by Test node. Received: " &
                    integer'image(rx_buf_info.rx_frame_count));

            -------------------------------------------------------------------
            -- @3.4 Read two received frames from Test Node (RX1 and RX2).
            -------------------------------------------------------------------
            info_m("Step 3.4");

            CAN_read_frame(CAN_frame_rx_1, TEST_NODE, chn);
            CAN_read_frame(CAN_frame_rx_2, TEST_NODE, chn);

            -------------------------------------------------------------------
            -- @3.5 Check that either is valid:
            --         - TX1 = RX1 and TX2 = RX2
            --         - TX1 = RX2 and TX2 = RX1
            -------------------------------------------------------------------
            info_m("Step 3.5");

            info_m("Comparing TX 1 vs RX 1");
            CAN_compare_frames(CAN_frame_rx_1, CAN_frame_tx_1, false,
                               equal_tx_1_rx_1);

            info_m("Comparing TX 2 vs RX 2");
            CAN_compare_frames(CAN_frame_rx_2, CAN_frame_tx_2, false,
                               equal_tx_2_rx_2);

            info_m("Comparing TX 2 vs RX 1");
            CAN_compare_frames(CAN_frame_rx_1, CAN_frame_tx_2, false,
                               equal_tx_2_rx_1);

            info_m("Comparing TX 1 vs RX 2");
            CAN_compare_frames(CAN_frame_rx_2, CAN_frame_tx_1, false,
                               equal_tx_1_rx_2);

            if (equal_tx_1_rx_1 and equal_tx_2_rx_2) then
                info_m("TX 1 = RX 1");
                info_m("TX 2 = RX 2");
                next;
            end if;

            if (equal_tx_2_rx_1 and equal_tx_1_rx_2) then
                info_m("TX 1 = RX 2");
                info_m("TX 2 = RX 1");
                next;
            end if;

            info_m("TX frame 1:");
            CAN_print_frame(CAN_frame_tx_1);
            info_m("TX frame 2:");
            CAN_print_frame(CAN_frame_tx_2);
            info_m("RX frame 1:");
            CAN_print_frame(CAN_frame_rx_1);
            info_m("RX frame 2:");
            CAN_print_frame(CAN_frame_rx_2);

            info_m("Equal:");
            info_m("TX 1 vs RX1 :" & boolean'image(equal_tx_1_rx_1));
            info_m("TX 2 vs RX2 :" & boolean'image(equal_tx_2_rx_2));
            info_m("TX 1 vs RX2 :" & boolean'image(equal_tx_1_rx_2));
            info_m("TX 2 vs RX1 :" & boolean'image(equal_tx_2_rx_1));

            error_m("Received frames do not match transmitted frames!" &
                    " [" & integer'image(i) & "]");

        end loop;

  end procedure;
end package body;
