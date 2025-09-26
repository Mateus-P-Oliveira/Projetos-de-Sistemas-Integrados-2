--Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY uart_rx_tb IS
END uart_rx_tb;

ARCHITECTURE behavior OF uart_rx_tb IS

   
    COMPONENT uart_rx
        PORT(
            clock_in         : IN  STD_LOGIC;
            reset_in         : IN  STD_LOGIC;
            data_p_out       : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
            data_p_en_out    : OUT STD_LOGIC;
            uart_data_rx     : IN  STD_LOGIC;
            uart_rate_rx_sel : IN  STD_LOGIC_VECTOR(1 DOWNTO 0)
        );
    END COMPONENT;

    
    SIGNAL clock_in         : STD_LOGIC := '0';
    SIGNAL reset_in         : STD_LOGIC := '1';
    SIGNAL data_p_out       : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL data_p_en_out    : STD_LOGIC;
    SIGNAL uart_data_rx     : STD_LOGIC := '1'; -- Idle 
    SIGNAL uart_rate_rx_sel : STD_LOGIC_VECTOR(1 DOWNTO 0) := "00"; -- 9600bps default

    CONSTANT CLOCK_PERIOD : TIME := 10 ns;  -- 100 MHz

BEGIN

    -- Instancia o UART_RX
    uut: uart_rx
        PORT MAP (
            clock_in         => clock_in,
            reset_in         => reset_in,
            data_p_out       => data_p_out,
            data_p_en_out    => data_p_en_out,
            uart_data_rx     => uart_data_rx,
            uart_rate_rx_sel => uart_rate_rx_sel
        );

    -- Geração do clock
    clock_process : PROCESS
    BEGIN
        WHILE TRUE LOOP
            clock_in <= '0';
            WAIT FOR CLOCK_PERIOD / 2;
            clock_in <= '1';
            WAIT FOR CLOCK_PERIOD / 2;
        END LOOP;
    END PROCESS;

    -- Estímulo de entrada com dois bytes
    stimulus: PROCESS
        CONSTANT bit_time : TIME := 17361.11 ns; -- Bit time para 57600 bps-- 1/9600 s = 104.166 µs -- 104166 ns
        -- 1/57600 s = 17361.11 ns

        PROCEDURE send_byte(signal tx_line : OUT STD_LOGIC; byte : STD_LOGIC_VECTOR(7 DOWNTO 0)) IS
        BEGIN
            -- Start bit
            tx_line <= '0';
            WAIT FOR bit_time;

            -- Envia 8 bits 
            FOR i IN 0 TO 7 LOOP
                tx_line <= byte(i);
                WAIT FOR bit_time;
            END LOOP;

            -- Stop bit
            tx_line <= '1';
            WAIT FOR bit_time;
        END PROCEDURE;

    BEGIN
        -- Reset
        reset_in <= '1';
        WAIT FOR 100 ns;
        reset_in <= '0';
        uart_rate_rx_sel <= "11";  -- 57600 bps -- Mudar quando usar outra baud rate
        WAIT FOR 100 us;

        -- Envia primeiro byte (0xAA)
        send_byte(uart_data_rx, "10101010");
        WAIT FOR 50 us;

        -- Envia segundo byte (0xCC)
        send_byte(uart_data_rx, "11001100");
        WAIT FOR 50 us;
        
        --Envia terceiro byte (0x3A)
        send_byte(uart_data_rx, "00111010");
        WAIT FOR 50 us;
        -- Fim da simulação
        WAIT;
    END PROCESS;

END behavior;
