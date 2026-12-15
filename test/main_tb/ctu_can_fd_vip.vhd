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
--    CTU CAN FD VIP - Main verification component, encapsulates all test
--    functionality.
--
--------------------------------------------------------------------------------
-- Revision History:
--    26.1.2021   Created file
--------------------------------------------------------------------------------

library ctu_can_fd_tb;

context ctu_can_fd_tb.tb_common_context;
context ctu_can_fd_tb.rtl_context;

use ctu_can_fd_tb.tb_top_pkg.all;
use ctu_can_fd_tb.reference_test_agent_pkg.all;
use ctu_can_fd_tb.func_cov_agent_pkg.all;

entity ctu_can_fd_vip is
    generic(
        -- Test details
        test_type               : string;
        func_cov_en             : boolean;

        -- DUT configuration
        G_RX_BUF_SIZE           : natural;
        G_TXT_BUF_COUNT         : natural range 2 to 8 := 8
    );
    port(
        -- Test control
        test_start          : in  std_logic;
        test_done           : out std_logic := '0';
        test_success        : out std_logic := '0';

        -- DUT interface
        clk_sys             : out std_logic;
        rst_n               : out std_logic;

        -- DFT support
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
end entity;


architecture behav of ctu_can_fd_vip is

    -- Clocking and reset
    signal clk_sys_i                            : std_logic;
    signal clk_sys_clock_agent                  : std_logic;
    signal rst_n_i                              : std_logic;

    -- Helper buses for feature test Test node
    signal test_node_mbs_write_data             : std_logic_vector(31 downto 0);
    signal test_node_mbs_read_data              : std_logic_vector(31 downto 0);
    signal test_node_mbs_adress                 : std_logic_vector(15 downto 0);
    signal test_node_mbs_scs                    : std_logic;
    signal test_node_mbs_srd                    : std_logic;
    signal test_node_mbs_swr                    : std_logic;
    signal test_node_mbs_sbe                    : std_logic_vector(3 downto 0);

    -- RX signals on CAN bus, as driven by various agents.
    -- TX signal is unique (driven by DUT)
    signal can_rx_compliance_agent              : std_logic := '1';
    signal can_rx_feature_agent                 : std_logic := '1';

    -- Internal signals of DIO agents
    signal dut_irq_i                            : std_logic;
    signal dut_rx_trigger_nbs_i                 : std_logic;
    signal dut_rx_trigger_wbs_i                 : std_logic;
    signal dut_tx_trigger_i                     : std_logic;

    signal test_node_tp_rx_trigger_nbs_i        : std_logic;
    signal test_node_tp_rx_trigger_wbs_i        : std_logic;
    signal test_node_tp_tx_trigger_i            : std_logic;

    -- PLI interface for communication with compliance test library
    signal pli_clk                              : std_logic;
    signal pli_req                              : std_logic;
    signal pli_ack                              : std_logic := '0';
    signal pli_cmd                              : std_logic_vector(7 downto 0);
    signal pli_dest                             : std_logic_vector(7 downto 0);
    signal pli_data_in                          : std_logic_vector(63 downto 0);
    signal pli_data_in_2                        : std_logic_vector(63 downto 0);
    signal pli_str_buf_in                       : std_logic_vector(511 downto 0);
    signal pli_data_out                         : std_logic_vector(63 downto 0);

    -- PLI interface for giving test control to compliance test library
    signal pli_control_req                      : std_logic := '0';
    signal pli_control_gnt                      : std_logic;

    signal pli_test_name_array                  : std_logic_vector(511 downto 0) := (OTHERS => '0');

    signal test_node_tp_rx_trigger_nbs          : std_logic;
    signal test_node_tp_rx_trigger_wbs          : std_logic;
    signal test_node_tp_tx_trigger              : std_logic;

begin

    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------
    -- Testbench control
    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------

    ---------------------------------------------------------------------------
    -- Test controller agent - Controls test execution
    ---------------------------------------------------------------------------
    i_test_controller_agent : test_controller_agent
    generic map (
        G_COM_ID                            => C_COM_ID_TEST_CONTROLLER_AGENT,

        G_RESET_AGENT_PLI_COM_ID            => C_COM_ID_RESET_AGENT,
        G_CLOCK_AGENT_PLI_COM_ID            => C_COM_ID_CLK_AGENT,
        G_MEM_BUS_MASTER_AGENT_PLI_COM_ID   => C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT,
        G_CAN_AGENT_PLI_COM_ID              => C_COM_ID_CAN_AGENT
    )
    port map(
        -- Test control interface (to VIP top)
        test_start              => test_start,
        test_done               => test_done,
        test_success            => test_success,

        -- PLI communication interface
        pli_clk                 => pli_clk,
        pli_req                 => pli_req,
        pli_ack                 => pli_ack,
        pli_cmd                 => pli_cmd,
        pli_dest                => pli_dest,
        pli_data_in             => pli_data_in,
        pli_data_in_2           => pli_data_in_2,
        pli_str_buf_in          => pli_str_buf_in,
        pli_data_out            => pli_data_out,
        pli_test_name_array     => pli_test_name_array,

        -- PLI interface for giving test control to compliance test library
        pli_control_req         => pli_control_req,
        pli_control_gnt         => pli_control_gnt
    );

    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------
    -- DUT connections
    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------

    ---------------------------------------------------------------------------
    -- Reset agent - Asserts reset
    ---------------------------------------------------------------------------
    i_reset_agent : reset_agent
    generic map (
        G_COM_ID    => C_COM_ID_RESET_AGENT
    )
    port map (
        reset       => rst_n_i
    );

    ---------------------------------------------------------------------------
    -- Clock agent - Generates SYS clock
    ---------------------------------------------------------------------------
    i_clock_agent : clock_agent
    generic map (
        G_COM_ID    => C_COM_ID_CLK_AGENT
    )
    port map(
        clock_out   => clk_sys_clock_agent,
        clock_in    => clk_sys_i
    );

    ---------------------------------------------------------------------------
    -- DIO agent - scan_mode pin
    ---------------------------------------------------------------------------
    i_scan_mode_dio_agent : dio_agent
    generic map(
        G_COM_ID    => C_COM_ID_SCAN_MODE_DIO_AGENT
    )
    port map(
        dio         => scan_mode
    );

    ---------------------------------------------------------------------------
    -- DIO agent - irq pin
    ---------------------------------------------------------------------------
    i_irq_dio_agent : dio_agent
    generic map(
        G_COM_ID    => C_COM_ID_IRQ_DIO_AGENT
    )
    port map(
        dio         => dut_irq_i
    );
    dut_irq_i <= irq;

    ---------------------------------------------------------------------------
    -- DIO agent - RX trigger NBS
    ---------------------------------------------------------------------------
    i_rx_trigger_nbs_agent : dio_agent
    generic map(
        G_COM_ID    => C_COM_ID_DUT_NODE_RX_TRIG_NBS_DIO_AGENT
    )
    port map(
        dio         => dut_rx_trigger_nbs_i
    );
    dut_rx_trigger_nbs_i <= tp_rx_trigger_nbs;

    ---------------------------------------------------------------------------
    -- DIO agent - RX trigger WBS
    ---------------------------------------------------------------------------
    i_rx_trigger_wbs_agent : dio_agent
    generic map(
        G_COM_ID    => C_COM_ID_DUT_NODE_RX_TRIG_WBS_DIO_AGENT
    )
    port map(
        dio         => dut_rx_trigger_wbs_i
    );
    dut_rx_trigger_wbs_i <= tp_rx_trigger_wbs;

    ---------------------------------------------------------------------------
    -- DIO agent - TX trigger
    ---------------------------------------------------------------------------
    i_tx_trigger_agent : dio_agent
    generic map(
        G_COM_ID    => C_COM_ID_DUT_NODE_TX_TRIG_DIO_AGENT
    )
    port map(
        dio         => dut_tx_trigger_i
    );
    dut_tx_trigger_i <= tp_tx_trigger;

    ---------------------------------------------------------------------------
    -- Timestamp agent - generates timestamp for DUT
    ---------------------------------------------------------------------------
    i_timestamp_agent : timestamp_agent
    generic map (
        G_COM_ID    => C_COM_ID_TIMESTAMP_AGENT
    )
    port map(
        clk_sys     => clk_sys_i,
        timestamp   => timestamp
    );

    ---------------------------------------------------------------------------
    -- Memory bus master agent - Drive transfers to DUT
    ---------------------------------------------------------------------------
    i_mem_bus_master_agent : mem_bus_master_agent
    generic map (
        G_COM_ID            => C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT,
        G_ACCESS_FIFO_DEPTH => 32
    )
    port map(
        clk             => clk_sys_i,
        scs             => scs,
        swr             => swr,
        srd             => srd,
        sbe             => sbe,
        write_data      => write_data,
        read_data       => read_data,
        address         => adress
    );


    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------
    -- Test type specific agents
    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------

    ---------------------------------------------------------------------------
    -- Feature test agent. Used only by feature tests.
    ---------------------------------------------------------------------------
    g_feature_test_agent : if (test_type = "feature") generate

        -----------------------------------------------------------------------
        -- Memory bus master agent - Drivers transfers onto TEST NODE
        -----------------------------------------------------------------------
        i_test_node_mem_bus_master_agent : mem_bus_master_agent
        generic map(
            G_COM_ID            => C_COM_ID_TEST_NODE_MEM_BUS_MASTER_AGENT,
            G_ACCESS_FIFO_DEPTH => C_COM_ID_DUT_NODE_MEM_BUS_MASTER_AGENT
        )
        port map(
            clk                 => clk_sys_i,

            scs                 => test_node_mbs_scs,
            swr                 => test_node_mbs_swr,
            srd                 => test_node_mbs_srd,
            sbe                 => test_node_mbs_sbe,
            write_data          => test_node_mbs_write_data,
            read_data           => test_node_mbs_read_data,
            address             => test_node_mbs_adress
        );

        ---------------------------------------------------------------------------
        -- DIO agent - RX trigger NBS
        ---------------------------------------------------------------------------
        i_rx_trigger_nbs_agent : dio_agent
        generic map(
            G_COM_ID    => C_COM_ID_TEST_NODE_RX_TRIG_NBS_DIO_AGENT
        )
        port map(
            dio         => test_node_tp_rx_trigger_nbs_i
        );
        test_node_tp_rx_trigger_nbs_i <= test_node_tp_rx_trigger_nbs;

        ---------------------------------------------------------------------------
        -- DIO agent - RX trigger WBS
        ---------------------------------------------------------------------------
        i_rx_trigger_wbs_agent : dio_agent
        generic map(
            G_COM_ID    => C_COM_ID_TEST_NODE_RX_TRIG_WBS_DIO_AGENT
        )
        port map(
            dio         => test_node_tp_rx_trigger_wbs_i
        );
        test_node_tp_rx_trigger_wbs_i <= test_node_tp_rx_trigger_wbs;

        ---------------------------------------------------------------------------
        -- DIO agent - TX trigger
        ---------------------------------------------------------------------------
        i_tx_trigger_agent : dio_agent
        generic map(
            G_COM_ID    => C_COM_ID_TEST_NODE_TX_TRIG_DIO_AGENT
        )
        port map(
            dio         => test_node_tp_tx_trigger
        );
        test_node_tp_tx_trigger_i <= test_node_tp_tx_trigger;

        -----------------------------------------------------------------------
        -- Feature test agent - Contains TEST_NODE and simple bus model
        -----------------------------------------------------------------------
        i_feature_test_agent : feature_test_agent
        generic map(
            G_COM_ID                    => C_COM_ID_FEATURE_TEST_AGENT,

            G_DUT_NAME                  => C_FEATURE_DUT_NAME
        )
        port map (
            -- Test node connections
            clk_sys                     => clk_sys_i,
            clk_can                     => '0',
            rst_n                       => rst_n_i,

            mbs_write_data              => test_node_mbs_write_data,
            mbs_read_data               => test_node_mbs_read_data,
            mbs_adress                  => test_node_mbs_adress,
            mbs_scs                     => test_node_mbs_scs,
            mbs_srd                     => test_node_mbs_srd,
            mbs_swr                     => test_node_mbs_swr,
            mbs_sbe                     => test_node_mbs_sbe,

            mbm_read_data               => (others => '0'),
            mbm_write_data              => open,
            mbm_adress                  => open,
            mbm_scs                     => open,
            mbm_srd                     => open,
            mbm_swr                     => open,
            mbm_sbe                     => open,
            mbm_wait_request            => '0',
            mbm_read_data_valid         => '0',
            mbm_response                => (others => '0'),
            mbm_write_response_valid    => '0',

            -- CAN bus from/to DUT
            dut_can_tx                  => can_tx,
            dut_can_rx                  => can_rx_feature_agent,

            test_node_tp_rx_trigger_nbs => test_node_tp_rx_trigger_nbs,
            test_node_tp_rx_trigger_wbs => test_node_tp_rx_trigger_wbs,
            test_node_tp_tx_trigger     => test_node_tp_tx_trigger
        );
    end generate;

    ---------------------------------------------------------------------------
    -- Compliance tests agent (CAN agent of ISO compliance library).
    --
    -- Used by compliance tests and reference tests.
    ---------------------------------------------------------------------------
    g_can_agent : if (test_type = "compliance" or test_type = "reference") generate

        i_compliance_agent : can_agent
        generic map(
            G_COM_ID                => C_COM_ID_CAN_AGENT,
            G_DRIVER_FIFO_DEPTH     => 2048,
            G_MONITOR_FIFO_DEPTH    => 2048
        )
        port map(
            can_tx   => can_tx,
            can_rx   => can_rx_compliance_agent
        );

    end generate;

    ---------------------------------------------------------------------------
    -- Reference test agent
    ---------------------------------------------------------------------------
    i_reference_test_agent : reference_test_agent;

    ---------------------------------------------------------------------------
    -- Functional coverage agent
    ---------------------------------------------------------------------------
    g_func_cov : if (func_cov_en) generate

        i_func_cov_agent : func_cov_agent
        generic map (
            G_RX_BUFF_SIZE      => G_RX_BUF_SIZE,
            G_TXT_BUFFER_COUNT  => G_TXT_BUF_COUNT
        )
        port map (
            clk                 => clk_sys_i
        );

    end generate;

    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------
    -- Other common stuff
    ---------------------------------------------------------------------------
    ---------------------------------------------------------------------------

    clk_sys_i <= clk_sys_clock_agent;
    clk_sys <= clk_sys_clock_agent;
    rst_n <= rst_n_i;

    ---------------------------------------------------------------------------
    -- CAN bus connection
    --
    -- Realize wired-AND by multiple agents. If agents are not active, they
    -- drive high, therfore they dont affect the bus!
    ---------------------------------------------------------------------------
    can_rx <= can_rx_compliance_agent AND can_rx_feature_agent;

    ---------------------------------------------------------------------------
    -- Test specific deposits
    ---------------------------------------------------------------------------
    process
    begin
        wait for 5 ns;

        if (tb_force.something_to_force) then

            if (tb_force.is_forced_tx_counter) then
                <<signal .tb_top_ctu_can_fd.i_dut.i_mac_top.g_bus_traffic_ctrs.i_mac_bus_traffic_counters.tx_frame_ctr_i  : std_logic_vector(31 downto 0) >> <= force tb_force.get_tx_counter_force_val;
            end if;

            if (tb_force.is_forced_rx_counter) then
                <<signal .tb_top_ctu_can_fd.i_dut.i_mac_top.g_bus_traffic_ctrs.i_mac_bus_traffic_counters.rx_frame_ctr_i  : std_logic_vector(31 downto 0) >> <= force tb_force.get_rx_counter_force_val;
            end if;

            if (tb_force.is_forced_err_norm) then
                <<signal .tb_top_ctu_can_fd.i_dut.i_mac_top.i_mac_fc_top.i_mac_fc_err_counters.nom_err_ctr_q   : unsigned(15 downto 0) >> <= force unsigned(tb_force.get_err_norm_force_val);
            end if;

            if (tb_force.is_forced_err_fd) then
                <<signal .tb_top_ctu_can_fd.i_dut.i_mac_top.i_mac_fc_top.i_mac_fc_err_counters.data_err_ctr_q  : unsigned(15 downto 0) >> <= force unsigned(tb_force.get_err_fd_force_val);
            end if;

        end if;

        if (tb_force.something_to_release) then

            if (tb_force.is_released_tx_counter) then
                <<signal .tb_top_ctu_can_fd.i_dut.i_mac_top.g_bus_traffic_ctrs.i_mac_bus_traffic_counters.tx_frame_ctr_i  : std_logic_vector(31 downto 0) >> <= release;
            end if;

            if (tb_force.is_released_rx_counter) then
                <<signal .tb_top_ctu_can_fd.i_dut.i_mac_top.g_bus_traffic_ctrs.i_mac_bus_traffic_counters.rx_frame_ctr_i  : std_logic_vector(31 downto 0) >> <= release;
            end if;

            if (tb_force.is_released_err_norm) then
                <<signal .tb_top_ctu_can_fd.i_dut.i_mac_top.i_mac_fc_top.i_mac_fc_err_counters.nom_err_ctr_q   : unsigned(15 downto 0) >> <= release;
            end if;

            if (tb_force.is_released_err_fd) then
                <<signal .tb_top_ctu_can_fd.i_dut.i_mac_top.i_mac_fc_top.i_mac_fc_err_counters.data_err_ctr_q  : unsigned(15 downto 0) >> <= release;
            end if;

        end if;
    end process;

    ---------------------------------------------------------------------------
    -- Checks
    ---------------------------------------------------------------------------
    assert test_type = "feature" or test_type = "compliance" or test_type = "reference"
    report "Unsupported test type: " & test_type & ", choose one of: feature, compliance, reference"
    severity failure;

end architecture;