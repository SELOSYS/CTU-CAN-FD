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
-- Package:
--  Testbench top level package
--
-- Purpose:
--  Contains common testbench and VIP level constants.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

library ctu_can_fd_tb;
use ctu_can_fd_tb.tb_force_pkg.all;

package tb_top_pkg is

    -----------------------------------------------------------------------------------------------
    -- Addressing of agents
    -----------------------------------------------------------------------------------------------

    -- TODO: Add adressing for all agents!
    constant C_COM_ID_TEST_CONTROLLER_AGENT             : natural := 0;

    constant C_COM_ID_RESET_AGENT                       : natural := 10;

    constant C_COM_ID_CLK_AGENT                         : natural := 20;

    constant C_COM_ID_TIMESTAMP_AGENT                   : natural := 40;

    constant C_COM_ID_SCAN_MODE_DIO_AGENT               : natural := 50;
    constant C_COM_ID_IRQ_DIO_AGENT                     : natural := 51;
    constant C_COM_ID_DUT_NODE_RX_TRIG_NBS_DIO_AGENT    : natural := 52;
    constant C_COM_ID_DUT_NODE_RX_TRIG_WBS_DIO_AGENT    : natural := 53;
    constant C_COM_ID_DUT_NODE_TX_TRIG_DIO_AGENT        : natural := 54;

    constant C_COM_ID_TEST_NODE_RX_TRIG_NBS_DIO_AGENT   : natural := 55;
    constant C_COM_ID_TEST_NODE_RX_TRIG_WBS_DIO_AGENT   : natural := 56;
    constant C_COM_ID_TEST_NODE_TX_TRIG_DIO_AGENT       : natural := 57;

    constant C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT     : natural := 60;
    constant C_COM_ID_TEST_NODE_MEM_BUS_MASTER_AGENT    : natural := 61;

    constant C_COM_ID_FEATURE_TEST_AGENT                : natural := 80;

    constant C_COM_ID_CAN_AGENT                         : natural := 90;

    constant C_MEM_BUS_MASTER_ACCESS_FIFO_DEPTH         : integer := 32;
    constant C_FEATURE_DUT_NAME                         : string := "ctu_can_fd_top";

    -----------------------------------------------------------------------------------------------
    -- TB-wide variables
    -----------------------------------------------------------------------------------------------
    shared variable tb_force                            : t_prot_force_values;


end package;

package body tb_top_pkg is

end package body;