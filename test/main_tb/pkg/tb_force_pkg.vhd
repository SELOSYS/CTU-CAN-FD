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
--  @Purpose:
--    Package with force support
--
--------------------------------------------------------------------------------
-- Revision History:
--    24.7.2026   Created file
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

package tb_force_pkg is

    -----------------------------------------------------------------------
    -- Values forced to DUT ingter
    -----------------------------------------------------------------------
    type t_prot_force_values is protected

        procedure force_tx_counter(val : std_logic_vector(31 downto 0));
        procedure release_tx_counter;
        impure function get_tx_counter_force_val return std_logic_vector;
        impure function is_forced_tx_counter     return boolean;
        impure function is_released_tx_counter   return boolean;

        procedure force_rx_counter(val : std_logic_vector(31 downto 0));
        procedure release_rx_counter;
        impure function get_rx_counter_force_val return std_logic_vector;
        impure function is_forced_rx_counter     return boolean;
        impure function is_released_rx_counter   return boolean;

        procedure force_err_norm(val : std_logic_vector(15 downto 0));
        procedure release_err_norm;
        impure function get_err_norm_force_val return std_logic_vector;
        impure function is_forced_err_norm     return boolean;
        impure function is_released_err_norm   return boolean;

        procedure force_err_fd(val : std_logic_vector(15 downto 0));
        procedure release_err_fd;
        impure function get_err_fd_force_val return std_logic_vector;
        impure function is_forced_err_fd     return boolean;
        impure function is_released_err_fd   return boolean;

        impure function something_to_force   return boolean;
        impure function something_to_release return boolean;

        -- Check if force on DUT is supported
        procedure set_force_supported(val : boolean);
        impure function is_force_supported   return boolean;

    end protected;

end package;


package body tb_force_pkg is

    type t_prot_force_values is protected body

        variable tx_counter             : std_logic_vector(31 downto 0);
        variable to_force_tx_counter    : boolean;
        variable to_release_tx_counter  : boolean;

        variable rx_counter             : std_logic_vector(31 downto 0);
        variable to_force_rx_counter    : boolean;
        variable to_release_rx_counter  : boolean;

        variable err_norm               : std_logic_vector(15 downto 0);
        variable to_force_err_norm      : boolean;
        variable to_release_err_norm    : boolean;

        variable err_fd                 : std_logic_vector(15 downto 0);
        variable to_force_err_fd        : boolean;
        variable to_release_err_fd      : boolean;

        variable is_force_supported_i   : boolean;

        procedure force_tx_counter(val : std_logic_vector(31 downto 0)) is
        begin
            tx_counter := val;
            to_force_tx_counter := true;
        end procedure;

        procedure release_tx_counter is
        begin
            to_release_tx_counter := true;
        end procedure;

        impure function get_tx_counter_force_val return std_logic_vector is
        begin
            return tx_counter;
        end function;

        impure function is_forced_tx_counter return boolean is
            variable rv : boolean;
        begin
            rv := to_force_tx_counter;
            to_force_tx_counter := false;
            return rv;
        end;

        impure function is_released_tx_counter return boolean is
            variable rv : boolean;
        begin
            rv := to_release_tx_counter;
            to_release_tx_counter := false;
            return rv;
        end;


        procedure force_rx_counter(val : std_logic_vector(31 downto 0)) is
        begin
            rx_counter := val;
            to_force_rx_counter := true;
        end procedure;

        procedure release_rx_counter is
        begin
            to_force_rx_counter := false;
        end procedure;

        impure function get_rx_counter_force_val return std_logic_vector is
        begin
            return rx_counter;
        end function;

        impure function is_forced_rx_counter return boolean is
            variable rv : boolean;
        begin
            rv := to_force_rx_counter;
            to_force_rx_counter := false;
            return rv;
        end;

        impure function is_released_rx_counter return boolean is
            variable rv : boolean;
        begin
            rv := to_release_rx_counter;
            to_release_rx_counter := false;
            return rv;
        end;


        procedure force_err_norm(val : std_logic_vector(15 downto 0)) is
        begin
            err_norm := val;
            to_force_err_norm := true;
        end procedure;

        procedure release_err_norm is
        begin
            to_force_err_norm := false;
        end procedure;

        impure function get_err_norm_force_val return std_logic_vector is
        begin
            return err_norm;
        end function;

        impure function is_forced_err_norm return boolean is
            variable rv : boolean;
        begin
            rv := to_force_err_norm;
            to_force_err_norm := false;
            return rv;
        end;

        impure function is_released_err_norm return boolean is
            variable rv : boolean;
        begin
            rv := to_release_err_norm;
            to_release_err_norm := false;
            return rv;
        end;


        procedure force_err_fd(val : std_logic_vector(15 downto 0)) is
        begin
            err_fd := val;
            to_force_err_fd := true;
        end procedure;

        procedure release_err_fd is
        begin
            to_force_err_fd := false;
        end procedure;

        impure function get_err_fd_force_val return std_logic_vector is
        begin
            return err_fd;
        end function;

        impure function is_forced_err_fd return boolean is
            variable rv : boolean;
        begin
            rv := to_force_err_fd;
            to_force_err_fd := false;
            return rv;
        end;

        impure function is_released_err_fd return boolean is
            variable rv : boolean;
        begin
            rv := to_release_err_fd;
            to_release_err_fd := false;
            return rv;
        end;

        impure function something_to_force return boolean is
        begin
            return to_force_tx_counter or to_force_rx_counter or
                   to_force_err_norm   or to_force_err_fd;
        end function;

        impure function something_to_release return boolean is
        begin
            return to_release_tx_counter or to_release_rx_counter or
                   to_release_err_norm   or to_release_err_fd;
        end function;

        procedure set_force_supported(val : boolean) is
        begin
            is_force_supported_i := val;
        end procedure;

        impure function is_force_supported return boolean is
        begin
            return is_force_supported_i;
        end function;

    end protected body;

end package body;