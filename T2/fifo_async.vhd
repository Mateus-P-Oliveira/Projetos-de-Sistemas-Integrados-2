--Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY FIFO_ASYNC IS
    PORT (
        rst : IN STD_LOGIC;
        wr_clk : IN STD_LOGIC;
        wr_en : IN STD_LOGIC;
        wr_data : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        rd_clk : IN STD_LOGIC;
        rd_en : IN STD_LOGIC;
        rd_data : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        sts_full : OUT STD_LOGIC;
        sts_empty : OUT STD_LOGIC;
        sts_high : OUT STD_LOGIC;
        sts_low : OUT STD_LOGIC;
        sts_error : OUT STD_LOGIC
    );
END FIFO_ASYNC;

ARCHITECTURE Behavioral OF FIFO_ASYNC IS
    CONSTANT ARMAZENAMENTO : INTEGER := 64;
    TYPE mem_array IS ARRAY (0 TO ARMAZENAMENTO - 1) OF STD_LOGIC_VECTOR(7 DOWNTO 0);

    SIGNAL mem : mem_array := (OTHERS => (OTHERS => '0'));
    SIGNAL wr_ptr : INTEGER RANGE 0 TO ARMAZENAMENTO - 1 := 0;
    SIGNAL rd_ptr : INTEGER RANGE 0 TO ARMAZENAMENTO - 1 := 0;

    -- Contadores de escrita e leitura
    SIGNAL wr_count : INTEGER RANGE 0 TO ARMAZENAMENTO := 0;
    SIGNAL rd_count : INTEGER RANGE 0 TO ARMAZENAMENTO := 0;
    -- Contador geral 
    SIGNAL count : INTEGER RANGE 0 TO ARMAZENAMENTO := 0;
    SIGNAL error_flag : STD_LOGIC := '0';

BEGIN
    -- Processo de escrita
    PROCESS (wr_clk, rst)
    BEGIN
        IF rst = '1' THEN
            wr_ptr <= 0;
            wr_count <= 0;
            error_flag <= '0';
            mem <= (OTHERS => (OTHERS => '0'));
        ELSIF rising_edge(wr_clk) THEN
            IF wr_en = '1' AND count < ARMAZENAMENTO THEN
                mem(wr_ptr) <= wr_data;
                wr_ptr <= (wr_ptr + 1) MOD ARMAZENAMENTO;
                wr_count <= wr_count + 1;

            END IF;
            --Teste para o error_flag 
            IF wr_en = '1' AND count >= ARMAZENAMENTO THEN
                --Detecta Overflow
                error_flag <= '1';
            ELSIF rd_en = '1' AND count = 0 THEN
                --Detecta Underflow
                error_flag <= '1';
            END IF;

        END IF;
    END PROCESS;

    -- Processo de leitura
    PROCESS (rd_clk, rst)
    BEGIN
        IF rst = '1' THEN
            rd_ptr <= 0;
            rd_count <= 0;
            --error_flag <= '0'; 
            rd_data <= (OTHERS => '0');
        ELSIF rising_edge(rd_clk) THEN
            IF rd_en = '1' AND count > 0 THEN
                rd_data <= mem(rd_ptr);
                rd_ptr <= (rd_ptr + 1) MOD ARMAZENAMENTO;
                rd_count <= rd_count + 1;

            END IF;
        END IF;
    END PROCESS;

    -- Atualização segura da contagem de elementos na FIFO
    count <= wr_count - rd_count;

    -- Status Flags
    sts_full <= '1' WHEN count = ARMAZENAMENTO ELSE
        '0';
    sts_empty <= '1' WHEN count = 0 ELSE
        '0';
    sts_high <= '1' WHEN count >= ARMAZENAMENTO - 4 ELSE
        '0';
    sts_low <= '1' WHEN count <= 4 ELSE
        '0';
    sts_error <= error_flag;

END Behavioral;