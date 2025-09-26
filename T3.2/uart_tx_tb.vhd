--Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY uart_tx_tb IS
END uart_tx_tb;

ARCHITECTURE Behavioral OF uart_tx_tb IS

    -- Declaração de componentes

    COMPONENT uart_tx
        PORT (
            clock_in : IN STD_LOGIC;
            reset_in : IN STD_LOGIC;
            data_p_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
            data_p_en_in : IN STD_LOGIC;
            uart_data_tx : OUT STD_LOGIC;
            uart_rate_tx_sel : IN STD_LOGIC_VECTOR(1 DOWNTO 0));
    END COMPONENT;

    --Sinais para a testbench
    SIGNAL clock_tb : STD_LOGIC := '0';
    SIGNAL reset_tb : STD_LOGIC := '0';
    SIGNAL data_p_in_tb : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL data_p_en_in_tb : STD_LOGIC := '0';
    SIGNAL uart_data_tx_tb : STD_LOGIC;
    SIGNAL uart_rate_tx_sel_tb : STD_LOGIC_VECTOR(1 DOWNTO 0) := "00";

    CONSTANT CLK_PERIOD : TIME := 10 ns; -- 100 MHz

BEGIN

    clock_process : PROCESS
    BEGIN
        WHILE true LOOP
            clock_tb <= '0';
            WAIT FOR CLK_PERIOD / 2;
            clock_tb <= '1';
            WAIT FOR CLK_PERIOD / 2;
        END LOOP;
    END PROCESS;

    -- Instanceamento 
    uut : uart_tx
    PORT MAP(
        clock_in => clock_tb,
        reset_in => reset_tb,
        data_p_in => data_p_in_tb,
        data_p_en_in => data_p_en_in_tb,
        uart_data_tx => uart_data_tx_tb,
        uart_rate_tx_sel => uart_rate_tx_sel_tb
    );

    
    stim_proc : PROCESS
    BEGIN
        -- Reset
        reset_tb <= '1';
        WAIT FOR 20 ns;
        reset_tb <= '0';
        WAIT FOR 20 ns;

        -- Enviar dado com taxa 9600 bps
        data_p_in_tb <= "10101010";
        data_p_en_in_tb <= '1';
        uart_rate_tx_sel_tb <= "00"; -- 9600
        WAIT FOR 10 ns;
        data_p_en_in_tb <= '0';

        -- Esperar tempo suficiente para a transmissão terminar (10 bits * período de 9600)
        WAIT FOR 10 ms;

        -- Enviar outro dado com taxa 57600 bps
        data_p_in_tb <= "11001100";
        data_p_en_in_tb <= '1';
        uart_rate_tx_sel_tb <= "11"; -- 57600
        WAIT FOR 10 ns;
        data_p_en_in_tb <= '0';

        WAIT FOR 10 ms;

        data_p_in_tb <= "11011111";
        data_p_en_in_tb <= '1';
        uart_rate_tx_sel_tb <= "10"; -- 28800
        WAIT FOR 10 ns;
        data_p_en_in_tb <= '0';

        WAIT FOR 10 ms;

        data_p_in_tb <= "11111111";
        data_p_en_in_tb <= '1';
        uart_rate_tx_sel_tb <= "01"; -- 19200
        WAIT FOR 10 ns;
        data_p_en_in_tb <= '0';

        WAIT FOR 10 ms;

        data_p_in_tb <= "11110000";
        data_p_en_in_tb <= '1';
        uart_rate_tx_sel_tb <= "00"; -- 9600
        WAIT FOR 10 ns;
        data_p_en_in_tb <= '0';

        WAIT FOR 10 ms;

        data_p_in_tb <= "00000000";
        data_p_en_in_tb <= '1';
        uart_rate_tx_sel_tb <= "00"; -- 9600
        WAIT FOR 10 ns;
        data_p_en_in_tb <= '0';

        WAIT FOR 500 us;

        -- Fim da simulação
        WAIT;
    END PROCESS;

END Behavioral;