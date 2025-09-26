-- driver_i2c_tb.vhd
-- Testbench para verificar operações de escrita e leitura do driver_i2c

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity driver_i2c_tb is
end driver_i2c_tb;

architecture tb of driver_i2c_tb is
    -- Sinais de estímulo
    signal clk       : std_logic := '0';
    signal reset     : std_logic := '1';
    signal wr_data   : std_logic_vector(7 downto 0) := (others => '0');
    signal wr_addr   : std_logic_vector(7 downto 0) := (others => '0');
    signal wr_enable : std_logic := '0';
    signal rd_addr   : std_logic_vector(7 downto 0) := (others => '0');
    signal rd_enable : std_logic := '0';
    signal done      : std_logic;
    signal scl       : std_logic;
    signal sda       : std_logic := '1';  -- SDA inicial alto
    signal rd_data   : std_logic_vector(7 downto 0);

    -- Clock period constants
    constant CLK_PERIOD : time := 20 ns;  -- 50 MHz

begin
    -- Instancia o DUT
    uut: entity work.driver_i2c
        port map (
            clock     => clk,
            reset     => reset,
            wr_data   => wr_data,
            wr_addr   => wr_addr,
            wr_enable => wr_enable,
            rd_data   => rd_data,
            rd_addr   => rd_addr,
            rd_enable => rd_enable,
            done      => done,
            scl       => scl,
            sda       => sda
        );

    -- Gerador de clock de 50MHz
    clk_process: process
    begin
        while true loop
            clk <= '0';
            wait for CLK_PERIOD/2;
            clk <= '1';
            wait for CLK_PERIOD/2;
        end loop;
    end process;

    -- Stimulus process
    stimulus: process
    begin
        -- Reset assíncrono
        reset <= '1';
        wait for 100 ns;
        reset <= '0';
        wait for 100 ns;

        -- Operação de escrita
        wr_addr   <= x"1A";
        wr_data   <= x"5C";
        wr_enable <= '1';
        wait until done = '1';   -- aguarda conclusão
        wait for 200 ns;
        wr_enable <= '0';

        -- Pausa antes da leitura
        wait for 500 ns;

        -- Operação de leitura
        rd_addr   <= x"1A";
        rd_enable <= '1';
        wait until done = '1';   -- aguarda conclusão
        wait for 200 ns;
        rd_enable <= '0';

        -- Finaliza simulação
        wait for 500 ns;
        report "Teste concluído: rd_data = " & integer'image(to_integer(unsigned(rd_data)));
        wait;
    end process;

    -- Modelo simplificado de escravo I2C (ACK + zeros em leitura)
    -- Sempre ACK e fornece zeros no data
    slave_model: process(scl)
    begin
        if falling_edge(scl) then
            sda <= '0'; -- mantém SDA em '0' para ACK e bits lidos
        end if;
    end process;

end tb;
