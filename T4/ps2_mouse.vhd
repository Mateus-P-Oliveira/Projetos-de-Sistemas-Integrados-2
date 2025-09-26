-- Mateus Pinto de Oliveira
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ps2_mouse is
  Port (
    clock_in   : in  std_logic;
    reset_in   : in  std_logic;
    ps2_clock  : in  std_logic;
    ps2_data   : in  std_logic;
    LR         : out std_logic_vector(1 downto 0);
    XV         : out std_logic;
    YV         : out std_logic;
    XS         : out std_logic;
    YS         : out std_logic;
    X          : out std_logic_vector(7 downto 0);
    Y          : out std_logic_vector(7 downto 0);
    enable     : out std_logic
  );
end ps2_mouse;

architecture Behavioral of ps2_mouse is
  type state_type is (IDLE, RECEIVE_BIT, CHECK_PARITY, STORE_FRAME);
  signal state       : state_type := IDLE;
  signal bit_count   : integer range 0 to 10 := 0;
  signal frame_count : integer range 0 to 2 := 0;
  signal shift_reg   : std_logic_vector(10 downto 0);
  signal data_frame  : std_logic_vector(7 downto 0);
  signal status_byte : std_logic_vector(7 downto 0);
  signal x_byte      : std_logic_vector(7 downto 0);
  signal y_byte      : std_logic_vector(7 downto 0);
  signal ps2_clk_sync: std_logic_vector(2 downto 0) := (others => '1');
  signal clk_falling_edge : std_logic;
begin

  -- Sincronizador do clock PS/2
  process(clock_in)
  begin
    if rising_edge(clock_in) then
      ps2_clk_sync <= ps2_clk_sync(1 downto 0) & ps2_clock;
      if (ps2_clk_sync(2) = '1') and (ps2_clk_sync(1) = '0') then
        clk_falling_edge <= '1';
      else
        clk_falling_edge <= '0';
      end if;
    end if;
  end process;

  -- FSM principal
  process(clock_in)
    variable parity_count : integer;
  begin
    if rising_edge(clock_in) then
      if reset_in = '1' then
        state <= IDLE;
        bit_count <= 0;
        frame_count <= 0;
        enable <= '0';
      else
        enable <= '0';  -- padrão

        case state is
          when IDLE =>
            if clk_falling_edge = '1' then
              shift_reg(bit_count) <= ps2_data;
              bit_count <= bit_count + 1;
              if bit_count = 10 then
                state <= CHECK_PARITY;
              else
                state <= RECEIVE_BIT;
              end if;
            end if;

          when RECEIVE_BIT =>
            if clk_falling_edge = '1' then
              shift_reg(bit_count) <= ps2_data;
              bit_count <= bit_count + 1;
              if bit_count = 10 then
                state <= CHECK_PARITY;
              end if;
            end if;

          when CHECK_PARITY =>
            parity_count := 0;
            for i in 1 to 8 loop
              if shift_reg(i) = '1' then
                parity_count := parity_count + 1;
              end if;
            end loop;

            if shift_reg(0) = '0' and shift_reg(10) = '1' and
               ((parity_count mod 2 = 0 and shift_reg(9) = '1') or
                (parity_count mod 2 = 1 and shift_reg(9) = '0')) then
              data_frame <= shift_reg(8 downto 1);
              state <= STORE_FRAME;
            else
              bit_count <= 0;
              frame_count <= 0;
              state <= IDLE;
            end if;

          when STORE_FRAME =>
            if frame_count = 0 then
              status_byte <= data_frame;
            elsif frame_count = 1 then
              x_byte <= data_frame;
            elsif frame_count = 2 then
              y_byte <= data_frame;

              -- Atualiza saídas
              LR <= status_byte(1) & status_byte(0);
              XV <= status_byte(6);
              YV <= status_byte(7); 
              XS <= status_byte(4);
              YS <= status_byte(5);
              X  <= x_byte;
              Y  <= y_byte;
              enable <= '1';
            end if;

            frame_count <= frame_count + 1;
            if frame_count = 2 then
              frame_count <= 0;
            end if;
            bit_count <= 0;
            state <= IDLE;
        end case;
      end if;
    end if;
  end process;
end Behavioral;
