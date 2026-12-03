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
--    CTU CAN FD main testbench top
--
--------------------------------------------------------------------------------
-- Revision History:
--    26.1.2021   Created file
--------------------------------------------------------------------------------

-- Only top level uses Vunit. This allows keeping CTU CAN FD VIP Vunit-less,
-- when integrating RTL and VIP into other TB!
library vunit_lib;
context vunit_lib.vunit_context;

-- Common contexts
Library ctu_can_fd_tb;
context ctu_can_fd_tb.tb_common_context;
context ctu_can_fd_tb.rtl_context;

use ctu_can_fd_tb.tb_top_pkg.all;

entity tb_top_ctu_can_fd is
    generic(
        -- Test-bench specific stuff
        runner_cfg              : string := runner_cfg_default;
        test_name               : string := "device_id";
        test_type               : string := "feature"; -- "feature", "compliance" or "reference"
        elem_test_from          : natural := 0;
        elem_test_to            : natural := 0;
        log_level               : t_log_verbosity := verbosity_info;
        func_cov_en             : boolean := false;

        iterations              : natural := 1;
        timeout                 : string := "10 ms";

        is_force_supported      : boolean := true;

        -- Clock configuration of DUT
        cfg_sys_clk_period      : string := "10 ns";

        -- Bit timing config of DUT on CAN bus (used by compliance tests)
        cfg_brp                 : natural := 4;
        cfg_prop                : natural := 0;
        cfg_ph_1                : natural := 1;
        cfg_ph_2                : natural := 1;
        cfg_sjw                 : natural := 2;
        cfg_brp_fd              : natural := 1;
        cfg_prop_fd             : natural := 3;
        cfg_ph_1_fd             : natural := 1;
        cfg_ph_2_fd             : natural := 2;
        cfg_sjw_fd              : natural := 2;

        -- Secondary sample point config
        cfg_ssp_src             : natural := 0;
        cfg_ssp_offset          : natural := 10;

        -- DUT configuration
        G_RX_BUF_SIZE           : natural := 64;
        G_TXT_BUF_COUNT         : natural range 2 to 8 := 8;
        G_FILT_A_EN             : boolean := true;
        G_FILT_B_EN             : boolean := true;
        G_FILT_C_EN             : boolean := true;
        G_FILT_RANGE_EN         : boolean := true;
        G_TRAFFIC_CTRS_EN       : boolean := true;
        G_PARITY_EN             : boolean := true;
        G_TECHNOLOGY            : natural := C_TECH_ASIC;
        G_RST_SYNC              : boolean := false;
        G_RESET_BUF_RAMS        : boolean := false;

        -- Seed
        seed                    : natural := 0
    );
end entity;

architecture tb of tb_top_ctu_can_fd is

   -- DUT interface
   signal clk_sys               : std_logic;
   signal rst_n                 : std_logic;

   signal write_data            : std_logic_vector(31 DOWNTO 0);
   signal read_data             : std_logic_vector(31 DOWNTO 0);
   signal address               : std_logic_vector(15 DOWNTO 0);
   signal scs                   : std_logic;
   signal swr                   : std_logic;
   signal srd                   : std_logic;
   signal sbe                   : std_logic_vector(3 DOWNTO 0);

   signal irq                   : std_logic;

   signal can_tx                : std_logic;
   signal can_rx                : std_logic;

   signal timestamp             : std_logic_vector(63 DOWNTO 0);

   signal tp_rx_trigger_nbs     : std_logic;
   signal tp_rx_trigger_wbs     : std_logic;
   signal tp_tx_trigger         : std_logic;

   -- Test control
   signal test_start            : std_logic := '0';
   signal test_done             : std_logic := '0';
   signal test_success          : std_logic := '0'; -- 0 fail / 1 success

   signal scan_mode             : std_logic;

   component ctu_can_fd_vip is
   generic(
       -- Test details
       test_type               : string;
       func_cov_en             : boolean;

       -- DUT configuration
       G_RX_BUF_SIZE          : natural;
       G_TXT_BUF_COUNT        : natural range 2 to 8 := 8
    );
    port(
       -- Test control
       test_start          : in  std_logic;
       test_done           : out std_logic := '0';
       test_success        : out std_logic := '0';

       -- DUT interface
       clk_sys             : out std_logic;
       rst_n               : out std_logic;

       scan_mode           : out   std_logic;

       write_data          : out   std_logic_vector(31 DOWNTO 0);
       read_data           : in    std_logic_vector(31 DOWNTO 0);
       adress              : out   std_logic_vector(15 DOWNTO 0);
       scs                 : out   std_logic;
       srd                 : out   std_logic;
       swr                 : out   std_logic;
       sbe                 : out   std_logic_vector(3 DOWNTO 0);

       irq                 : in    std_logic;

       can_tx              : in    std_logic;
       can_rx              : out   std_logic;

       tp_rx_trigger_nbs   : in    std_logic;
       tp_rx_trigger_wbs   : in    std_logic;
       tp_tx_trigger       : in    std_logic;

       timestamp           : out   std_logic_vector(63 DOWNTO 0)
    );
    end component;

begin

    ---------------------------------------------------------------------------
    -- DUT (Use RAM-like memory bus)
    ---------------------------------------------------------------------------
    i_dut : entity ctu_can_fd_rtl.ctu_can_fd_top
    generic map(
        G_RX_BUF_SIZE        => G_RX_BUF_SIZE,
        G_TXT_BUF_COUNT      => G_TXT_BUF_COUNT,
        G_FILT_A_EN          => G_FILT_A_EN,
        G_FILT_B_EN          => G_FILT_B_EN,
        G_FILT_C_EN          => G_FILT_C_EN,
        G_FILT_RANGE_EN      => G_FILT_RANGE_EN,
        G_TRAFFIC_CTRS_EN    => G_TRAFFIC_CTRS_EN,
        G_PARITY_EN          => G_PARITY_EN,
        G_TECHNOLOGY         => G_TECHNOLOGY,
        G_RST_SYNC           => G_RST_SYNC,
        G_RESET_BUF_RAMS     => G_RESET_BUF_RAMS
    )
    port map(
        -- Clock and Asynchronous reset
        clk_sys             => clk_sys,
        rst_n               => rst_n,

        -- DFT support
        scan_mode           => scan_mode,

        -- Memory interface
        data_in             => write_data,
        data_out            => read_data,
        adress              => address,
        scs                 => scs,
        srd                 => srd,
        swr                 => swr,
        sbe                 => sbe,

        -- Interrupt Interface
        irq                 => irq,

        -- CAN Bus Interface
        can_tx              => can_tx,
        can_rx              => can_rx,

        -- Test probe
        tp_rx_trigger_nbs   => tp_rx_trigger_nbs,
        tp_rx_trigger_wbs   => tp_rx_trigger_wbs,
        tp_tx_trigger       => tp_tx_trigger,

        -- Timestamp for time based transmission / reception
        timestamp           => timestamp
    );


    ---------------------------------------------------------------------------
    -- CTU CAN FD VIP
    ---------------------------------------------------------------------------
    i_ctu_can_fd_vip : ctu_can_fd_vip
    generic map(
        test_type           => test_type,
        func_cov_en         => func_cov_en,

        G_RX_BUF_SIZE       => G_RX_BUF_SIZE,
        G_TXT_BUF_COUNT     => G_TXT_BUF_COUNT
    )
    port map(
        -- Test control
        test_start          => test_start,
        test_done           => test_done,
        test_success        => test_success,

        -----------------------------------------------------------------------
        -- DUT interface
        -----------------------------------------------------------------------

        -- Clock, reset
        clk_sys             => clk_sys,
        rst_n               => rst_n,

        -- DFT support
        scan_mode           => scan_mode,

        -- Memory bus
        write_data          => write_data,
        read_data           => read_data,
        adress              => address,
        scs                 => scs,
        srd                 => srd,
        swr                 => swr,
        sbe                 => sbe,

        -- Interrupt
        irq                 => irq,

        -- CAN bus
        can_tx              => can_tx,
        can_rx              => can_rx,

        -- Test interface
        tp_rx_trigger_nbs   => tp_rx_trigger_nbs,
        tp_rx_trigger_wbs   => tp_rx_trigger_wbs,
        tp_tx_trigger       => tp_tx_trigger,

        -- Timestamp
        timestamp           => timestamp
    );


    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------
    -- Vunit manager - controls CTU CAN FD VIP
    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------
    p_vunit_manager : process
    begin
        test_runner_setup(runner, runner_cfg);

        ---------------------------------------------------------------------------
        -- Populate configuration database
        ---------------------------------------------------------------------------
        -- Common test stuff
        config_db.put("TEST_NAME",              test_name);
        config_db.put("TEST_TYPE",              test_type);
        config_db.put("ITERATIONS",             iterations);
        config_db.put("ELEM_TEST_FROM",         elem_test_from);
        config_db.put("ELEM_TEST_TO",           elem_test_to);
        config_db.put("SEED",                   seed);
        config_db.put("TIMEOUT",                time'value(timeout));
        config_db.put("LOG_LEVEL",              t_log_verbosity'image(log_level));
        config_db.put("IS_FORCE_SUPPORTED",     is_force_supported);

        -- Clocks
        config_db.put("CLK_SYS_PERIOD",         time'value(cfg_sys_clk_period));
        -- Both clocks are the same in CTU CAN FD!
        config_db.put("CLK_CAN_PERIOD",         time'value(cfg_sys_clk_period));

        -- DUT configuration
        config_db.put("RX_BUF_SIZE",            G_RX_BUF_SIZE);
        config_db.put("TXT_BUF_COUNT",          G_TXT_BUF_COUNT);
        config_db.put("FILT_A_EN",              G_FILT_A_EN);
        config_db.put("FILT_A_EN",              G_FILT_B_EN);
        config_db.put("FILT_C_EN",              G_FILT_C_EN);
        config_db.put("FILT_RANGE_EN",          G_FILT_RANGE_EN);
        config_db.put("TRAFFIC_CTRS_EN",        G_TRAFFIC_CTRS_EN);
        config_db.put("TECHNOLOGY",             G_TECHNOLOGY);
        config_db.put("RST_SYNC",               G_RST_SYNC);
        config_db.put("RESET_BUF_RAMS",         G_RESET_BUF_RAMS);

        -- Bit timing config of DUT on CAN bus
        config_db.put("BRP",                    cfg_brp);
        config_db.put("PH_1",                   cfg_ph_1);
        config_db.put("PROP",                   cfg_prop);
        config_db.put("PH_2",                   cfg_ph_2);
        config_db.put("SJW",                    cfg_sjw);

        config_db.put("BRP_FD",                 cfg_brp_fd);
        config_db.put("PH_1_FD",                cfg_ph_1_fd);
        config_db.put("PROP_FD",                cfg_prop_fd);
        config_db.put("PH_2_FD",                cfg_ph_2_fd);
        config_db.put("SJW_FD",                 cfg_sjw_fd);

        -- Secondary sample point config
        config_db.put("SSP_SRC",                cfg_ssp_src);
        config_db.put("SSP_OFFSET",             cfg_ssp_offset);

        config_db.randomize;
        config_db.print;

        wait for 1 ns;

        tb_force.set_force_supported(is_force_supported);

        show(get_logger(default_checker), display_handler, pass);
        set_log_verbosity(log_level, global_verbosity);

        for i in 1 to iterations loop
            info_m("***************************************************************");
            info_m(" Iteration nr: " & integer'image(i));
            info_m("***************************************************************");

            -- Execute test
            test_start <= '1';
            wait until test_done = '1';
            wait for 1 ns;

            -- Propagate fail to Vunit if test signals it failed
            -- true indicates fail (exit code 1)
            if (test_success = '0') then
                test_runner_cleanup(runner, true);
            end if;

            -- Finish handshake
            test_start <= '0';
            wait until test_done = '0';
            wait for 10 ns;
        end loop;

        -- Finish succesfully
        test_runner_cleanup(runner);
        std.env.finish;
    end process;

end architecture;
