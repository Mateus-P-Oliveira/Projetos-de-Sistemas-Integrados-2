-- Mateus Pinto de Oliveira
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity driver_i2c_tb is
end driver_i2c_tb;

architecture tb of driver_i2c_tb is

    -- sinais 
    signal clk        : std_logic := '0';
    signal reset      : std_logic := '1';
    signal wr_data    : std_logic_vector(7 downto 0) := (others => '0');
    signal wr_addr    : std_logic_vector(7 downto 0) := (others => '0');
    signal wr_enable  : std_logic := '0';
    signal rd_data    : std_logic_vector(7 downto 0);
    signal rd_addr    : std_logic_vector(7 downto 0) := (others => '0');
    signal rd_enable  : std_logic := '0';
    signal done       : std_logic;
    signal scl        : std_logic;

    -- barramento SDA tri-estatal
    signal sda_bus         : std_logic := 'H';  -- pull‑up fraco (‘H’ = weak‑1)
    signal sda_drive_slave : std_logic := 'Z';  -- escravo dirige só quando necessário

    -- contadores para o modelo de escravo
    signal tb_bit_cnt  : integer range -1 to 7 := 7;
    signal tb_byte_cnt : integer := 0;

    constant CLK_PERIOD : time := 20 ns;  -- 50 MHz

begin

    
    -- Pull‑up fraco: injeta 'H' continuamente.
    
    pullup_weak: 
        sda_bus <= 'H';

    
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
            sda       => sda_bus
        );

    
    -- Contador de bits e bytes do escravo
    
    bit_byte_counter: process(scl)
    begin
        if rising_edge(scl) then
            if tb_bit_cnt > -1 then
                tb_bit_cnt <= tb_bit_cnt - 1;
            else
                tb_bit_cnt  <= 7;
                tb_byte_cnt <= tb_byte_cnt + 1;
            end if;
        end if;
    end process;

    
    -- Modelo de escravo I2C
    
    slave_model: process(scl)
    begin
        if falling_edge(scl) then

            -- ACK nos três primeiros bytes de ESCRITA e no byte de controle de LEITURA
            if (tb_byte_cnt <= 1 and tb_bit_cnt = -1) or
               (tb_byte_cnt = 2 and tb_bit_cnt = -1) or
               (tb_byte_cnt = 3 and tb_bit_cnt = -1) then
                   
                sda_drive_slave <= '0';

            -- Dados de leitura no quarto byte (retorna 0xA5)
            elsif tb_byte_cnt = 4 and tb_bit_cnt >= 0 then
                case tb_bit_cnt is
                    when 7 => sda_drive_slave <= '1';  -- 1
                    when 6 => sda_drive_slave <= '0';  -- 0
                    when 5 => sda_drive_slave <= '1';  -- 1
                    when 4 => sda_drive_slave <= '0';  -- 0
                    when 3 => sda_drive_slave <= '0';  -- 0
                    when 2 => sda_drive_slave <= '1';  -- 1
                    when 1 => sda_drive_slave <= '0';  -- 0
                    when 0 => sda_drive_slave <= '1';  -- 1
                    when others => sda_drive_slave <= 'Z';
                end case;

            else
                -- fora dos ciclos de ACK ou dados de leitura, libera barramento
                sda_drive_slave <= 'Z';
            end if;
        end if;
    end process;

    -- conecta o escravo ao barramento
    sda_bus <= sda_drive_slave;

    
    -- Clock de 50 MHz
   
    clk_process: process
    begin
        loop
            clk <= '0';  wait for CLK_PERIOD/2;
            clk <= '1';  wait for CLK_PERIOD/2;
        end loop;
    end process;

    
    -- Estímulos: escrita, depois leitura
    
    stimulus: process
    begin
        -- reset 
        reset <= '1';
        wait for 100 ns;
        reset <= '0';
        wait for 100 ns;

        -- escrita em 0x1A <- 0x5C
        wr_addr   <= x"1A";
        wr_data   <= x"5C";
        wr_enable <= '1';
        wait until done = '1';
        wait for 200 ns;
        wr_enable <= '0';

        -- pausa
        wait for 500 ns;

        -- leitura de 0x1A
        rd_addr   <= x"1A";
        rd_enable <= '1';
        wait until done = '1';
        wait for 200 ns;
        rd_enable <= '0';

        -- fim
        wait for 500 ns;
        report "Teste concluído: rd_data = "
               & integer'image(to_integer(unsigned(rd_data)));
        wait;
    end process;

end tb;
