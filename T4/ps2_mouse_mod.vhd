-- Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY ps2_mouse IS
    PORT (
        clock_in : IN STD_LOGIC;
        reset_in : IN STD_LOGIC;
        ps2_clock : IN STD_LOGIC;
        ps2_data : IN STD_LOGIC;
        LR : OUT STD_LOGIC_VECTOR(1 DOWNTO 0);
        XV : OUT STD_LOGIC;
        YV : OUT STD_LOGIC;
        XS : OUT STD_LOGIC;
        YS : OUT STD_LOGIC;
        X : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        Y : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        enable : OUT STD_LOGIC
    );
END ps2_mouse;

ARCHITECTURE Behavioral OF ps2_mouse IS
    TYPE state_type IS (IDLE, RECEIVE_BIT, CHECK_PARITY, STORE_FRAME);
    SIGNAL state : state_type := IDLE;
    SIGNAL bit_count : INTEGER RANGE 0 TO 10 := 0;
    SIGNAL frame_count : INTEGER RANGE 0 TO 2 := 0;
    SIGNAL shift_reg : STD_LOGIC_VECTOR(10 DOWNTO 0);
    SIGNAL data_frame : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL status_byte : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL x_byte : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL y_byte : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL ps2_clk_sync : STD_LOGIC_VECTOR(2 DOWNTO 0) := (OTHERS => '1');
    SIGNAL clk_falling_edge : STD_LOGIC;
    SIGNAL LR_reg : STD_LOGIC_VECTOR(1 DOWNTO 0) := (OTHERS => '0');
    SIGNAL XV_reg : STD_LOGIC := '0';
    SIGNAL YV_reg : STD_LOGIC := '0';
    SIGNAL YS_reg : STD_LOGIC := '0';
    SIGNAL X_reg : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL Y_reg : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL enable_reg : STD_LOGIC := '0';
    SIGNAL XS_reg : STD_LOGIC := '0';
BEGIN
    -- Sincronizador do clock PS/2
    PROCESS (clock_in)
    BEGIN
        IF rising_edge(clock_in) THEN
            ps2_clk_sync <= ps2_clk_sync(1 DOWNTO 0) & ps2_clock;
            IF (ps2_clk_sync(2) = '1') AND (ps2_clk_sync(1) = '0') THEN
                clk_falling_edge <= '1';
            ELSE
                clk_falling_edge <= '0';
            END IF;
        END IF;
    END PROCESS;

    -- FSM principal
    PROCESS (clock_in)
        VARIABLE parity_count : INTEGER;
        VARIABLE next_frame : INTEGER;
        VARIABLE status_v : STD_LOGIC_VECTOR(7 DOWNTO 0);
        VARIABLE x_v : STD_LOGIC_VECTOR(7 DOWNTO 0);
        VARIABLE y_v : STD_LOGIC_VECTOR(7 DOWNTO 0);

    BEGIN
        IF rising_edge(clock_in) THEN
            IF reset_in = '1' THEN
                state <= IDLE;
                bit_count <= 0;
                frame_count <= 0;
                enable_reg <= '0';
            ELSE
                --enable <= '0'; -- padrão
                        enable_reg <= '0';  -- valor default em todo ciclo

                CASE state IS
                    WHEN IDLE =>
                        IF clk_falling_edge = '1' THEN
                            shift_reg(bit_count) <= ps2_data;
                            IF bit_count < 10 THEN
                                bit_count <= bit_count + 1;
                                state <= RECEIVE_BIT;
                            ELSE
                                state <= CHECK_PARITY;
                            END IF;
                        END IF;

                    WHEN RECEIVE_BIT =>
                        IF clk_falling_edge = '1' THEN
                            shift_reg(bit_count) <= ps2_data;
                            IF bit_count < 10 THEN
                                bit_count <= bit_count + 1;
                            END IF;

                            IF bit_count = 10 THEN
                                state <= CHECK_PARITY;
                            END IF;
                        END IF;
                    WHEN CHECK_PARITY =>
                        parity_count := 0;
                        FOR i IN 1 TO 8 LOOP
                            IF shift_reg(i) = '1' THEN
                                parity_count := parity_count + 1;
                            END IF;
                        END LOOP;

                        IF shift_reg(0) = '0' AND shift_reg(10) = '1' AND
                            ((parity_count MOD 2 = 0 AND shift_reg(9) = '1') OR
                            (parity_count MOD 2 = 1 AND shift_reg(9) = '0')) THEN
                            data_frame <= shift_reg(8 DOWNTO 1);
                            state <= STORE_FRAME;
                        ELSE
                            bit_count <= 0;
                            frame_count <= 0;
                            state <= IDLE;
                        END IF;

                    WHEN STORE_FRAME =>
                        CASE frame_count IS
                            WHEN 0 =>
                                status_byte <= data_frame;
                                
                            WHEN 1 =>
                                x_byte <= data_frame;

                            WHEN 2 =>
                                y_byte <= data_frame;

                                LR_reg <= status_byte(1) & status_byte(0);
                                XV_reg <= status_byte(6);
                                YV_reg <= status_byte(7);
                                XS_reg <= status_byte(4);
                                YS_reg <= status_byte(5);
                                X_reg <= x_byte;
                                Y_reg <= data_frame; 
                                enable_reg <= '1';
                        END CASE;

                        next_frame := (frame_count + 1) MOD 3;
                        frame_count <= next_frame;
                        bit_count <= 0;
                        state <= IDLE;
                END CASE;
            END IF;
        END IF;
    END PROCESS;
    LR <= LR_reg;
    XV <= XV_reg;
    YV <= YV_reg;
    XS <= XS_reg;
    YS <= YS_reg;
    X <= X_reg;
    Y <= Y_reg;
    enable <= enable_reg;
END Behavioral;