--Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY uart_tx IS
    PORT (
        clock_in : IN STD_LOGIC;
        reset_in : IN STD_LOGIC;
        data_p_in : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        data_p_en_in : IN STD_LOGIC; --Aviso se esta disponivel para enviar sinal
        uart_data_tx : OUT STD_LOGIC;
        uart_rate_tx_sel : IN STD_LOGIC_VECTOR(1 DOWNTO 0)); --Seletor de Baud Rate
END uart_tx;

ARCHITECTURE Behavioral OF uart_tx IS
    -- Definindo as constantes de Baud Rates
    CONSTANT CLK_FREQ : INTEGER := 100000000; -- 100 MHz
    SIGNAL baud_rate : INTEGER := 9600;
    SIGNAL baud_count : INTEGER := 0;
    SIGNAL bit_count : INTEGER := 0;
    SIGNAL uart_reg : STD_LOGIC_VECTOR(9 DOWNTO 0); -- 1 bit de start, 8 bits de dados, 1 bit de stop
    SIGNAL uart_tx_internal : STD_LOGIC := '1'; -- Transmissão interna de UART

    SIGNAL A : STD_LOGIC := '0';
    SIGNAL B : STD_LOGIC := '0';
    SIGNAL busy_tx : STD_LOGIC := '0'; --Indica se a uart esta ocupada  
    SIGNAL envia : STD_LOGIC := '0';

    -- Definindo os Baud Rates permitidos
    CONSTANT BAUD_9600 : INTEGER := 9600;
    CONSTANT BAUD_19200 : INTEGER := 19200;
    CONSTANT BAUD_28800 : INTEGER := 28800;
    CONSTANT BAUD_57600 : INTEGER := 57600;

BEGIN
    -- Ajusta a taxa de transmissão de acordo com a seleção
    PROCESS (uart_rate_tx_sel)
    BEGIN
        CASE uart_rate_tx_sel IS
            WHEN "00" => baud_rate <= BAUD_9600;
            WHEN "01" => baud_rate <= BAUD_19200;
            WHEN "10" => baud_rate <= BAUD_28800;
            WHEN "11" => baud_rate <= BAUD_57600;
            WHEN OTHERS => baud_rate <= BAUD_9600; -- Default 9600
        END CASE;
    END PROCESS;

    PROCESS (clock_in)
    BEGIN
        IF (clock_in'event AND clock_in = '1') THEN
            IF (data_p_en_in = '1') THEN
                envia <= NOT envia;
            END IF;
        END IF;

    END PROCESS;
    -- Processo de contagem do baud rate e envio de dados
    PROCESS (clock_in, reset_in)
    BEGIN
        IF reset_in = '1' THEN
            baud_count <= 0;
            bit_count <= 0;
            uart_reg <= (OTHERS => '1'); -- Iniciar com linha inativa (bit '1')
            uart_tx_internal <= '1'; -- Linha de transmissão sem valores
            busy_tx <= '0';

        ELSIF rising_edge(clock_in) THEN
            IF baud_count >= (CLK_FREQ / baud_rate) - 1 THEN
                baud_count <= 0;
                IF bit_count = 0 THEN
                    -- Enviar bit de start
                    uart_reg <= '0' & data_p_in & '1'; -- Começar com start bit (0) + 8 dados + stop bit (1)
                    uart_tx_internal <= uart_reg(0); -- Enviar o start bit
                ELSE
                    -- Enviar os bits de dados ou stop bit
                    uart_tx_internal <= uart_reg(bit_count);
                END IF;

                -- Incrementar o contador de bits (de 0 a 9) somente quando busy_tx for 1
                IF bit_count < 9 THEN

                    bit_count <= bit_count + 1;
                ELSE

                END IF;

            ELSE
                baud_count <= baud_count + 1;
            END IF;

            -- Atualização do estado de busy_tx
            IF baud_count = 0 THEN
                B <= A;
                A <= envia;
                IF (A = '0') AND (B = '1') THEN
                    busy_tx <= '1';
                    bit_count <= 0; -- Resetar contador de bits
                ELSIF (A = '1') AND (B = '0') THEN
                    busy_tx <= '1';
                    bit_count <= 0; -- Resetar contador de bits
                ELSE
                    busy_tx <= '0';
                END IF;
            END IF;

        END IF;
    END PROCESS;

    -- Atribuir a saída serial de UART
    uart_data_tx <= uart_tx_internal;

END Behavioral;
