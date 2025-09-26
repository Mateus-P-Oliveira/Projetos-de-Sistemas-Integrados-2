--Mateus Pinto de Oliveira

LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY uart_rx IS
    PORT (
        clock_in : IN STD_LOGIC;
        reset_in : IN STD_LOGIC;
        data_p_out : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        data_p_en_out : OUT STD_LOGIC;
        uart_data_rx : IN STD_LOGIC;
        uart_rate_rx_sel : IN STD_LOGIC_VECTOR(1 DOWNTO 0)
    );
END uart_rx;

ARCHITECTURE Behavioral OF uart_rx IS

    TYPE state_type IS (idle, start_bit, data_bits, stop_bit);
    SIGNAL state : state_type := idle;
    SIGNAL bit_index : INTEGER RANGE 0 TO 7 := 0;
    SIGNAL sample_cnt : INTEGER := 0;
    SIGNAL baud_cnt_max : INTEGER := 651; -- default para 9600bps
    SIGNAL baud_tick : STD_LOGIC := '0';
    SIGNAL sample_clk : INTEGER := 0;
    SIGNAL shift_reg : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL data_ready : STD_LOGIC := '0';

BEGIN

    -- Baud rate generator
    PROCESS (clock_in)
    BEGIN
        IF rising_edge(clock_in) THEN
            CASE uart_rate_rx_sel IS --Define a taxa de recepção 
                WHEN "00" => baud_cnt_max <= 651; -- 9600 * 16
                WHEN "01" => baud_cnt_max <= 325; -- 19200 * 16
                WHEN "10" => baud_cnt_max <= 217; -- 28800 * 16
                WHEN OTHERS => baud_cnt_max <= 109; -- 57600 * 16
            END CASE;

            IF sample_clk = baud_cnt_max THEN 
                sample_clk <= 0; --Zera o contador 
                baud_tick <= '1'; -- Gera pulso de baud_tick para amostrar o sinal serial
            ELSE
                sample_clk <= sample_clk + 1; 
                baud_tick <= '0';
            END IF;
        END IF;
    END PROCESS;

    -- Receptor
    PROCESS (clock_in)
    BEGIN
        IF rising_edge(clock_in) THEN
            IF reset_in = '1' THEN
                state <= idle;
                bit_index <= 0;
                shift_reg <= (OTHERS => '0');
                data_ready <= '0';
            ELSIF baud_tick = '1' THEN
                data_ready <= '0'; -- Desativa a flag no começo de cada tick, ativa só quando necessário

                CASE state IS
                    WHEN idle =>
                        IF uart_data_rx = '0' THEN
                            state <= start_bit;
                            sample_cnt <= 0;
                        END IF;

                    WHEN start_bit =>
                        IF sample_cnt = 7 THEN
                            IF uart_data_rx = '0' THEN
                                state <= data_bits;
                                bit_index <= 0;
                            ELSE
                                state <= idle;
                            END IF;
                        ELSE
                            sample_cnt <= sample_cnt + 1;
                        END IF;

                    WHEN data_bits =>
                        IF sample_cnt = 15 THEN
                            sample_cnt <= 0;
                            shift_reg(bit_index) <= uart_data_rx;
                            IF bit_index = 7 THEN
                                state <= stop_bit;
                            ELSE
                                bit_index <= bit_index + 1;
                            END IF;
                        ELSE
                            sample_cnt <= sample_cnt + 1;
                        END IF;

                    WHEN stop_bit =>
                        IF sample_cnt = 15 THEN
                            IF uart_data_rx = '1' THEN
                                data_ready <= '1'; -- Sinaliza dado pronto
                            END IF;
                            state <= idle;
                            sample_cnt <= 0;
                        ELSE
                            sample_cnt <= sample_cnt + 1;
                        END IF;
                END CASE;
            END IF;
        END IF;

    END PROCESS;

    data_p_out <= shift_reg;

    data_p_en_out <= data_ready;
   
END Behavioral;