LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;

ENTITY FIFO_SYNC IS
    PORT (
        clk : IN STD_LOGIC;
        rst : IN STD_LOGIC;
        wr_en : IN STD_LOGIC;
        wr_data : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        rd_en : IN STD_LOGIC;
        rd_data : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        sts_full : OUT STD_LOGIC;
        sts_empty : OUT STD_LOGIC;
        sts_high : OUT STD_LOGIC;
        sts_low : OUT STD_LOGIC;
        sts_error : OUT STD_LOGIC
    );
END FIFO_SYNC;

ARCHITECTURE Behavioral OF FIFO_SYNC IS
    CONSTANT ARMAZENAMENTO : INTEGER := 64; -- Capacidade máxima
    TYPE mem_array IS ARRAY (0 TO ARMAZENAMENTO - 1) OF STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL mem : mem_array := (OTHERS => (OTHERS => '0'));
    SIGNAL wr_ptr : INTEGER RANGE 0 TO ARMAZENAMENTO - 1 := 0; -- Ponteiro de escrita
    SIGNAL rd_ptr : INTEGER RANGE 0 TO ARMAZENAMENTO - 1 := 0; -- Ponteiro de leitura
    SIGNAL count : INTEGER RANGE 0 TO ARMAZENAMENTO := 0;
    SIGNAL error_flag : STD_LOGIC := '0'; -- Flag de erro

BEGIN
    PROCESS (clk, rst)
    BEGIN
        IF rst = '1' THEN -- Reset global assíncrono
            wr_ptr <= 0;
            rd_ptr <= 0;
            count <= 0;
            rd_data <= (OTHERS => '0');
            mem <= (OTHERS => (OTHERS => '0'));
            error_flag <= '0'; -- Resetando erro apenas no reset global
        ELSIF rising_edge(clk) THEN
            -- Escrita na FIFO
            IF wr_en = '1' AND count < ARMAZENAMENTO THEN
                mem(wr_ptr) <= wr_data;
                wr_ptr <= (wr_ptr + 1) MOD ARMAZENAMENTO;
                count <= count + 1;
            ELSIF wr_en = '1' AND count = ARMAZENAMENTO THEN
                error_flag <= '1'; -- Overflow
            END IF;

            -- Leitura da FIFO
            IF rd_en = '1' AND count > 0 THEN
                rd_data <= mem(rd_ptr);
                rd_ptr <= (rd_ptr + 1) MOD ARMAZENAMENTO;
                count <= count - 1;
            ELSIF rd_en = '1' AND count = 0 THEN
                error_flag <= '1'; -- Underflow
            END IF;
        END IF;
    END PROCESS;

    -- Status Flags
    sts_full <= '1' WHEN count = ARMAZENAMENTO ELSE
        '0';
    sts_empty <= '1' WHEN count = 0 ELSE
        '0';
    sts_high <= '1' WHEN count >= ARMAZENAMENTO - 4 ELSE
        '0';
    sts_low <= '1' WHEN count <= 4 ELSE
        '0';
    sts_error <= error_flag; -- O erro só é resetado no reset global

END Behavioral;