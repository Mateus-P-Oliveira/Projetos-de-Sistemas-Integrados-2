--Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.STD_LOGIC_ARITH.ALL;
USE IEEE.STD_LOGIC_UNSIGNED.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY FIFO_ASYNC_TB IS
END FIFO_ASYNC_TB;

ARCHITECTURE Behavioral OF FIFO_ASYNC_TB IS
    CONSTANT CLK_PERIOD : TIME := 10 ns;

    SIGNAL wr_clk : STD_LOGIC := '0';
    SIGNAL rd_clk : STD_LOGIC := '0';
    SIGNAL rst : STD_LOGIC := '0';
    SIGNAL wr_en : STD_LOGIC := '0';
    SIGNAL wr_data : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL rd_en : STD_LOGIC := '0';
    SIGNAL rd_data : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL sts_full : STD_LOGIC;
    SIGNAL sts_empty : STD_LOGIC;
    SIGNAL sts_high : STD_LOGIC;
    SIGNAL sts_low : STD_LOGIC;
    SIGNAL sts_error : STD_LOGIC;

    COMPONENT FIFO_ASYNC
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
    END COMPONENT;

BEGIN
    uut : FIFO_ASYNC PORT MAP(
        rst => rst,
        wr_clk => wr_clk,
        wr_en => wr_en,
        wr_data => wr_data,
        rd_clk => rd_clk,
        rd_en => rd_en,
        rd_data => rd_data,
        sts_full => sts_full,
        sts_empty => sts_empty,
        sts_high => sts_high,
        sts_low => sts_low,
        sts_error => sts_error
    );

    -- Clock de escrita
    PROCESS
    BEGIN
        WHILE true LOOP
            wr_clk <= '0';
            WAIT FOR CLK_PERIOD / 2;
            wr_clk <= '1';
            WAIT FOR CLK_PERIOD / 2;
        END LOOP;
    END PROCESS;

    -- Clock de leitura
    PROCESS
    BEGIN
        WHILE true LOOP
            rd_clk <= '0';
            WAIT FOR CLK_PERIOD * 1.5;
            rd_clk <= '1';
            WAIT FOR CLK_PERIOD * 1.5;
        END LOOP;
    END PROCESS;

    -- Testes
    PROCESS
    BEGIN
        -- Reset inicial
        rst <= '1';
        WAIT FOR 20 ns;
        rst <= '0';
        WAIT FOR 20 ns;

        -- Preenchendo a FIFO até o limite
        FOR i IN 0 TO 63 LOOP
            wr_en <= '1';
            wr_data <= STD_LOGIC_VECTOR(to_unsigned(i, 8));
            WAIT FOR CLK_PERIOD;
        END LOOP;
        wr_en <= '0';
        WAIT FOR 20 ns;

        -- Tentativa de escrita após FIFO cheia (Overflow)
        wr_en <= '1';
        wr_data <= x"FF";
        WAIT FOR CLK_PERIOD;
        wr_en <= '0';
        WAIT FOR 40 ns;

        -- Reset global
        rst <= '1';
        WAIT FOR 20 ns;
        rst <= '0';
        WAIT FOR 20 ns;

        -- Preenchendo a FIFO até o limite novamente
        FOR i IN 0 TO 63 LOOP
            wr_en <= '1';
            wr_data <= STD_LOGIC_VECTOR(to_unsigned(i, 8));
            WAIT FOR CLK_PERIOD;
        END LOOP;
        wr_en <= '0';
        WAIT FOR 20 ns;

        -- Esvaziando a FIFO (leitura)
        FOR i IN 0 TO 126 LOOP
            rd_en <= '1';
            WAIT FOR CLK_PERIOD * 2;
        END LOOP;
        rd_en <= '0';
        WAIT FOR 40 ns;

        -- Tentativa de leitura após FIFO vazia (Underflow)
        rd_en <= '1';
        WAIT FOR CLK_PERIOD;
        rd_en <= '0';
        WAIT FOR 20 ns;

        -- Verificação se o erro persiste
        WAIT FOR 50 ns;

        -- Reset global novamente
        rst <= '1';
        WAIT FOR 20 ns;
        rst <= '0';
        WAIT FOR 20 ns;

        -- Aguardar estabilização
        WAIT FOR 50 ns;

        WAIT;
    END PROCESS;

END Behavioral;