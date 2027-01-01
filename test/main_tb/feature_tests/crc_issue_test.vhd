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
-- @TestInfoStart
--
-- @Purpose:
--  Verify scenario where CRC issue as in CAN FD 1.0 occurs that lead to
--  introucing Stuff count field.
--
-- @Verifies:
--  @1. When Non-ISO FD DUT variant is used, loosing a bit due to resynchronization
--      causes a CRC issue and incorrect frame is received
--
-- @Test sequence:
--  @1. Disable DUT node and Test Node. Set both to non-ISO FD. Configure
--      Data bit-rate of both nodes to "typical" one (BRP_FD=2, PROP_FD=5,
--      PH1_FD=7, PH2_FD=7) and SJW_FD=31 (so that positive resynchronization
--      by TSEG2 + 1 is fully compensated). Enable them and wait until they
--      become error active.
--  @2. Read Data bit time configuration of DUT Node and get length of TSEG2.
--  @3. Generate random frame A that is CAN FD frame with Extended identifier,
--      3 data bytes and Bit-rate shift. The frame is selected such that CRC 17
--      register will have value of 0x00 at the beginning of Data field (a specific
--      Identifier is chosen). This assumes non-ISO FD initialization vector of
--      CRC-17. Set first byte of data to 0x00. This is sequence of 5 dominant
--      bits followed by single recessive stuff bit at the beginning of Data field.
--  @4. Insert frame A for transmission to Test Node and transmit the frame.
--  @5. Wait until start of Data field in DUT Node, and force can_rx of DUT Node
--      to Recessive. Wait until Start of bit in DUT Node, and further wait
--      TSEG2 + 1. Then release can_rx of DUT Node. This will cause positive
--      resynchronization causing drop of one of the 5 dominant data bits,
--      and sampling the recessive stuff bit as regular bit without affecting the
--      CRC.
--  @6. Wait until bus is idle, and check both REC and TEC of DUT Node
--      are 0 (no error frame occured). Check the DUT Node contains one frame
--      in its RX buffer.
--  @7. Read a frame from DUT Nodes RX Buffer, and check its first data byte
--      is 0x08 (the recessive stuff bit was sampled as regular data bit).
--  @8. Disable DUT Node and Test Node again. Set them to use ISO FD variant
--      of CAN protocol. Enable both and wait until they are on.
--  @9. Generate CAN frame B as in Step 3. Choose ID such that the CRC17 shift
--      register is zero at start of Data field (now CRC algorithm has different
--      init vector.).
--  @10. Send frame B by Test Node.
--  @11. Wait until start of Data field in DUT Node, and force can_rx of DUT Node
--       to Recessive. Wait until Start of bit in DUT Node, and further wait
--       TSEG2 + 1. Then release can_rx of DUT Node. This will cause positive
--       resynchronization causing drop of one of the 5 dominant data bits,
--       and sampling the recessive stuff bit as regular bit without affecting the
--       CRC.
--  @12. Wait until error frame in DUT Node, then wait until bus is idle.
--       Check DUT Nodes TEC is 0 and REC is 1. Check there is no frame in
--       DUTs RX Buffer. Check DUT Nodes last error is CRC Error.
--s
-- @TestInfoEnd
--------------------------------------------------------------------------------
-- Revision History:
--    01.01.2027   Created file
--------------------------------------------------------------------------------

Library ctu_can_fd_tb;
context ctu_can_fd_tb.rtl_context;
context ctu_can_fd_tb.tb_common_context;

use ctu_can_fd_tb.tb_feature_test_helpers_pkg.all;
use ctu_can_fd_tb.tb_top_pkg.all;

package crc_issue_ftest is
    procedure crc_issue_ftest_exec(
        signal      chn             : inout  t_com_channel
    );
end package;


package body crc_issue_ftest is
    procedure crc_issue_ftest_exec(
        signal      chn             : inout  t_com_channel
    ) is
        variable can_tx_frame       :       t_ctu_frame;
        variable can_rx_frame       :       t_ctu_frame;
        variable frame_sent         :       boolean := false;

        variable mode_1             :       t_ctu_mode := t_ctu_mode_rst_val;
        variable mode_2             :       t_ctu_mode := t_ctu_mode_rst_val;
        variable bus_timing         :       t_ctu_bit_time_cfg;
        variable rx_buf_state       :       t_ctu_rx_buf_state;
        variable err_counters       :       t_ctu_err_ctrs;
        variable tseg2_cycles       :       natural;

        ------------------------------------------------------------------------
        -- Extended Identifier for which CRC-17 shift register is zero at the
        -- start of Data field.
        ------------------------------------------------------------------------
        constant C_IDENT_NISO       :       natural := 16#0AE6D21C#;

        ------------------------------------------------------------------------
        -- The same, but for ISO FD (CRC-17 initialization vector is 0x10000).
        ------------------------------------------------------------------------
        constant C_IDENT_ISO        : natural := 16#0A1E69A0#;
    begin

        -----------------------------------------------------------------------
        -- @1. Disable DUT node and Test Node. Set both to non-ISO FD.
        --     Configure Data bit-rate of both nodes to "typical" one and
        --     SJW_FD=31. Enable them and wait until they become error active.
        -----------------------------------------------------------------------
        info_m("Step 1");

        ctu_turn(false, DUT_NODE, chn);
        ctu_turn(false, TEST_NODE, chn);

        mode_1.iso_fd_support := false;
        ctu_set_mode(mode_1, DUT_NODE, chn);

        mode_2.iso_fd_support := false;
        ctu_set_mode(mode_2, TEST_NODE, chn);

        ctu_get_bit_time_cfg_v(bus_timing, DUT_NODE, chn);
        bus_timing.tq_dbt   := 2;
        bus_timing.prop_dbt := 5;
        bus_timing.ph1_dbt  := 7;
        bus_timing.ph2_dbt  := 7;
        bus_timing.sjw_dbt  := 31;
        ctu_set_bit_time_cfg(bus_timing, DUT_NODE, chn);
        ctu_set_bit_time_cfg(bus_timing, TEST_NODE, chn);

        ctu_turn(true, DUT_NODE, chn);
        ctu_turn(true, TEST_NODE, chn);

        ctu_wait_err_active(DUT_NODE, chn);
        ctu_wait_err_active(TEST_NODE, chn);

        -----------------------------------------------------------------------
        -- @2. Read Data bit time configuration of DUT Node and get length of
        --     TSEG2.
        -----------------------------------------------------------------------
        info_m("Step 2");

        ctu_get_bit_time_cfg_v(bus_timing, DUT_NODE, chn);
        tseg2_cycles := bus_timing.ph2_dbt * bus_timing.tq_dbt;
        info_m("TSEG2 (Data bit time) in clock cycles: " &
               integer'image(tseg2_cycles));

        -----------------------------------------------------------------------
        -- @3. Generate random frame A that is CAN FD frame with Extended
        --     identifier, 3 data bytes and Bit-rate shift. The frame is
        --     selected such that CRC 17 register will have value of 0x00 at
        --     the beginning of Data field. Set first byte of data to 0x00.
        -----------------------------------------------------------------------
        info_m("Step 3");

        generate_can_frame(can_tx_frame);
        can_tx_frame.frame_format := FD_CAN;
        can_tx_frame.ident_type := EXTENDED;
        can_tx_frame.identifier := C_IDENT_NISO;
        can_tx_frame.brs := BR_SHIFT;
        can_tx_frame.rtr := NO_RTR_FRAME;
        can_tx_frame.data_length := 3;
        length_to_dlc(can_tx_frame.data_length, can_tx_frame.dlc);
        dlc_to_rwcnt(can_tx_frame.dlc, can_tx_frame.rwcnt);
        can_tx_frame.data(0) := x"00";

        -----------------------------------------------------------------------
        -- @4. Insert frame A for transmission to Test Node and transmit the
        --     frame.
        -----------------------------------------------------------------------
        info_m("Step 4");

        ctu_send_frame(can_tx_frame, 1, TEST_NODE, chn, frame_sent);

        -----------------------------------------------------------------------
        -- @5. Wait until start of Data field in DUT Node, and force can_rx of
        --     DUT Node to Recessive. Wait until Start of bit in DUT Node, and
        --     further wait TSEG2 + 1. Then release can_rx of DUT Node.
        -----------------------------------------------------------------------
        info_m("Step 5");

        ctu_wait_ff(ff_data, DUT_NODE, chn);
        force_can_rx(RECESSIVE, DUT_NODE, chn);

        ctu_wait_sync_seg(DUT_NODE, chn);
        for i in 1 to tseg2_cycles + 1 loop
            clock_agent_wait_cycle(chn, C_COM_ID_CLK_AGENT);
        end loop;
        release_can_rx(chn);

        -----------------------------------------------------------------------
        -- @6. Wait until bus is idle, and check both REC and TEC of DUT Node
        --     are 0 (no error frame occured). Check the DUT Node contains one
        --     frame in its RX buffer.
        -----------------------------------------------------------------------
        info_m("Step 6");

        ctu_wait_bus_idle(DUT_NODE, chn);
        ctu_wait_bus_idle(TEST_NODE, chn);

        ctu_get_err_ctrs(err_counters, DUT_NODE, chn);
        check_m(err_counters.rx_counter = 0, "DUT REC = 0");
        check_m(err_counters.tx_counter = 0, "DUT TEC = 0");

        ctu_get_rx_buf_state(rx_buf_state, DUT_NODE, chn);
        check_m(rx_buf_state.rx_frame_count = 1, "DUT received one frame");

        -----------------------------------------------------------------------
        -- @7. Read a frame from DUT Nodes RX Buffer, and check its first data
        --     byte is 0x08 (the recessive stuff bit was sampled as regular
        --     data bit).
        -----------------------------------------------------------------------
        info_m("Step 7");

        ctu_read_frame(can_rx_frame, DUT_NODE, chn);
        check_m(can_rx_frame.data(0) = x"08",
                "First data byte is 0x08, Read: 0x" &
                to_hstring(can_rx_frame.data(0)));

        -----------------------------------------------------------------------
        -- @8. Disable DUT Node and Test Node again. Set them to use ISO FD
        --     variant of CAN protocol. Enable both and wait until they are on.
        -----------------------------------------------------------------------
        info_m("Step 8");

        ctu_turn(false, DUT_NODE, chn);
        ctu_turn(false, TEST_NODE, chn);

        mode_1.iso_fd_support := true;
        ctu_set_mode(mode_1, DUT_NODE, chn);

        mode_2.iso_fd_support := true;
        ctu_set_mode(mode_2, TEST_NODE, chn);

        ctu_turn(true, DUT_NODE, chn);
        ctu_turn(true, TEST_NODE, chn);

        ctu_wait_err_active(DUT_NODE, chn);
        ctu_wait_err_active(TEST_NODE, chn);

        -----------------------------------------------------------------------
        -- @9. Generate CAN frame B as in Step 3. Choose ID such that the CRC17
        --     shift register is zero at start of Data field (now CRC algorithm
        --     has different init vector.).
        -----------------------------------------------------------------------
        info_m("Step 9");

        generate_can_frame(can_tx_frame);
        can_tx_frame.frame_format := FD_CAN;
        can_tx_frame.ident_type := EXTENDED;
        can_tx_frame.identifier := C_IDENT_ISO;
        can_tx_frame.brs := BR_SHIFT;
        can_tx_frame.rtr := NO_RTR_FRAME;
        can_tx_frame.data_length := 3;
        length_to_dlc(can_tx_frame.data_length, can_tx_frame.dlc);
        dlc_to_rwcnt(can_tx_frame.dlc, can_tx_frame.rwcnt);
        can_tx_frame.data(0) := x"00";

        -----------------------------------------------------------------------
        -- @10. Send frame B by Test Node.
        -----------------------------------------------------------------------
        info_m("Step 10");

        ctu_send_frame(can_tx_frame, 1, TEST_NODE, chn, frame_sent);

        -----------------------------------------------------------------------
        -- @11. Wait until start of Data field in DUT Node, and force can_rx of
        --      DUT Node to Recessive. Wait until Start of bit in DUT Node, and
        --      further wait TSEG2 + 1. Then release can_rx of DUT Node.
        -----------------------------------------------------------------------
        info_m("Step 11");

        ctu_wait_ff(ff_data, DUT_NODE, chn);
        force_can_rx(RECESSIVE, DUT_NODE, chn);

        ctu_wait_sync_seg(DUT_NODE, chn);
        for i in 1 to tseg2_cycles + 1 loop
            clock_agent_wait_cycle(chn, C_COM_ID_CLK_AGENT);
        end loop;
        release_can_rx(chn);

        -----------------------------------------------------------------------
        -- @12. Wait until error frame in DUT Node, then wait until bus is
        --      idle. Check DUT Nodes TEC is 0 and REC is 1. Check there is no
        --      frame in DUTs RX Buffer.
        -----------------------------------------------------------------------
        info_m("Step 12");

        ctu_wait_err_frame(DUT_NODE, chn);
        ctu_wait_bus_idle(DUT_NODE, chn);
        ctu_wait_bus_idle(TEST_NODE, chn);

        ctu_get_err_ctrs(err_counters, DUT_NODE, chn);
        check_m(err_counters.rx_counter = 1, "DUT REC = 1, Read: " &
                integer'image(err_counters.rx_counter));
        check_m(err_counters.tx_counter = 0, "DUT TEC = 0, Read: " &
                integer'image(err_counters.tx_counter));

        ctu_get_rx_buf_state(rx_buf_state, DUT_NODE, chn);
        check_m(rx_buf_state.rx_frame_count = 0, "No frame in DUT RX Buffer");

    end procedure;

end package body;
