-- Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY driver_i2c IS
    PORT (
        clock      : IN  STD_LOGIC;            -- 50MHz
        reset      : IN  STD_LOGIC;            -- ativo alto, assíncrono
        wr_data    : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
        wr_addr    : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
        wr_enable  : IN  STD_LOGIC;
        rd_data    : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        rd_addr    : IN  STD_LOGIC_VECTOR(7 DOWNTO 0);
        rd_enable  : IN  STD_LOGIC;
        done       : OUT STD_LOGIC;
        error_flag : OUT STD_LOGIC;
        scl        : OUT STD_LOGIC;
        sda        : INOUT STD_LOGIC
    );
END driver_i2c;

ARCHITECTURE Behavioral OF driver_i2c IS
    CONSTANT DIV_COUNT : INTEGER := 250;  -- 50MHz / 250 / 2 = 100kHz
    SIGNAL clk_cnt   : INTEGER RANGE 0 TO DIV_COUNT - 1 := 0;
    SIGNAL scl_int   : STD_LOGIC := '1';

    -- SDA bidirecional com sincronização
    SIGNAL sda_out    : STD_LOGIC := '1';
    SIGNAL sda_dir    : STD_LOGIC := '0';
    SIGNAL sda_meta   : STD_LOGIC;
    SIGNAL sda_sync1  : STD_LOGIC;
    SIGNAL sda_sync2  : STD_LOGIC;

    TYPE state_type IS (
        IDLE,
        START,
        CTRL_BYTE_WR,
        ADDR_BYTE,
        DATA_BYTE,
        RESTART_WAIT,
        RESTART,
        CTRL_BYTE_RD,
        READ_BYTE,
        SEND_NACK,
        STOP,
        DONE_STATE
    );
    SIGNAL state          : state_type := IDLE;
    SIGNAL bit_cnt        : INTEGER RANGE -1 TO 7 := 0;
    SIGNAL shift_reg      : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL ack            : STD_LOGIC;
    SIGNAL op_read        : STD_LOGIC;
    SIGNAL ctrl_byte_sig  : STD_LOGIC_VECTOR(7 DOWNTO 0);
    SIGNAL read_buffer    : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
BEGIN

    sda <= sda_out WHEN sda_dir = '1' ELSE 'Z';
    sda_meta <= sda;

    -- Sincronizador SDA
    PROCESS (clock, reset)
    BEGIN
        IF reset = '1' THEN
            sda_sync1 <= '1';
            sda_sync2 <= '1';
        ELSIF rising_edge(clock) THEN
            sda_sync1 <= sda_meta;
            sda_sync2 <= sda_sync1;
        END IF;
    END PROCESS;

    -- Geração de SCL
    PROCESS (reset, clock)
    BEGIN
        IF reset = '1' THEN
            clk_cnt <= 0;
            scl_int <= '1';
        ELSIF rising_edge(clock) THEN
            IF clk_cnt = DIV_COUNT - 1 THEN
                clk_cnt <= 0;
                scl_int <= NOT scl_int;
            ELSE
                clk_cnt <= clk_cnt + 1;
            END IF;
        END IF;
    END PROCESS;
    scl <= scl_int;

    -- FSM principal I2C
    PROCESS (reset, clock)
    BEGIN
        IF reset = '1' THEN
            state       <= IDLE;
            done        <= '0';
            error_flag  <= '0';
            sda_dir     <= '0';
            sda_out     <= '1';
            bit_cnt     <= 0;
            rd_data     <= (OTHERS => '0');
            read_buffer <= (OTHERS => '0');
        ELSIF rising_edge(clock) THEN
            done       <= '0';
            error_flag <= '0';

            CASE state IS
                WHEN IDLE =>
                    sda_dir <= '0';
                    sda_out <= '1';
                    IF wr_enable = '1' THEN
                        op_read       <= '0';
                        ctrl_byte_sig <= "10100000"; -- 0xA0
                        state         <= START;
                    ELSIF rd_enable = '1' THEN
                        op_read       <= '1';
                        ctrl_byte_sig <= "10100000"; -- 0xA0
                        state         <= START;
                    END IF;

                WHEN START =>
                    IF scl_int = '1' THEN
                        sda_dir   <= '1';
                        sda_out   <= '0';
                        bit_cnt   <= 7;
                        shift_reg <= ctrl_byte_sig;
                        state     <= CTRL_BYTE_WR;
                    END IF;

                WHEN CTRL_BYTE_WR =>
                    IF scl_int = '0' THEN
                        IF bit_cnt >= 0 THEN
                            sda_dir <= '1';
                            sda_out <= shift_reg(bit_cnt);
                        ELSE
                            sda_dir <= '0'; -- libera para ACK
                        END IF;
                    ELSIF scl_int = '1' THEN
                        IF bit_cnt >= 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSE
                            ack <= sda_sync2;
                            IF ack = '1' THEN
                                state      <= STOP;
                                error_flag <= '1';
                            ELSE
                                shift_reg <= wr_addr;
                                bit_cnt   <= 7;
                                state     <= ADDR_BYTE;
                            END IF;
                        END IF;
                    END IF;

                WHEN ADDR_BYTE =>
                    IF scl_int = '0' THEN
                        IF bit_cnt >= 0 THEN
                            sda_dir <= '1';
                            sda_out <= shift_reg(bit_cnt);
                        ELSE
                            sda_dir <= '0';
                        END IF;
                    ELSIF scl_int = '1' THEN
                        IF bit_cnt >= 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSE
                            ack <= sda_sync2;
                            IF ack = '1' THEN
                                state      <= STOP;
                                error_flag <= '1';
                            ELSIF op_read = '0' THEN
                                shift_reg <= wr_data;
                                bit_cnt   <= 7;
                                state     <= DATA_BYTE;
                            ELSE
                                shift_reg <= rd_addr;
                                bit_cnt   <= 7;
                                state     <= RESTART_WAIT;
                            END IF;
                        END IF;
                    END IF;

                WHEN DATA_BYTE =>
                    IF scl_int = '0' THEN
                        IF bit_cnt >= 0 THEN
                            sda_dir <= '1';
                            sda_out <= shift_reg(bit_cnt);
                        ELSE
                            sda_dir <= '0';
                        END IF;
                    ELSIF scl_int = '1' THEN
                        IF bit_cnt >= 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSE
                            ack <= sda_sync2;
                            IF ack = '1' THEN
                                error_flag <= '1';
                            END IF;
                            state <= STOP;
                        END IF;
                    END IF;

                WHEN RESTART_WAIT =>
                    IF scl_int = '1' THEN
                        sda_dir <= '0';
                        sda_out <= '1';
                    ELSIF scl_int = '0' THEN
                        state <= RESTART;
                    END IF;

                WHEN RESTART =>
                    IF scl_int = '1' THEN
                        sda_dir   <= '1';
                        sda_out   <= '0';
                        shift_reg <= "10100001"; -- 0xA1
                        bit_cnt   <= 7;
                        state     <= CTRL_BYTE_RD;
                    END IF;

                WHEN CTRL_BYTE_RD =>
                    IF scl_int = '0' THEN
                        IF bit_cnt >= 0 THEN
                            sda_dir <= '1';
                            sda_out <= shift_reg(bit_cnt);
                        ELSE
                            sda_dir <= '0';
                        END IF;
                    ELSIF scl_int = '1' THEN
                        IF bit_cnt >= 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSE
                            ack <= sda_sync2;
                            IF ack = '1' THEN
                                error_flag <= '1';
                                state <= STOP;
                            ELSE
                                bit_cnt <= 7;
                                state   <= READ_BYTE;
                            END IF;
                        END IF;
                    END IF;

                WHEN READ_BYTE =>
                    IF scl_int = '0' THEN
                        sda_dir <= '0';
                    ELSIF scl_int = '1' THEN
                        read_buffer(bit_cnt) <= sda_sync2;
                        IF bit_cnt > 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSE
                            state <= SEND_NACK;
                        END IF;
                    END IF;

                WHEN SEND_NACK =>
                    IF scl_int = '0' THEN
                        sda_dir <= '1';
                        sda_out <= '1';
                    ELSIF scl_int = '1' THEN
                        rd_data <= read_buffer;
                        state   <= STOP;
                    END IF;

                WHEN STOP =>
                    IF scl_int = '1' THEN
                        sda_dir <= '1';
                        sda_out <= '1';
                        state   <= DONE_STATE;
                    END IF;

                WHEN DONE_STATE =>
                    done  <= '1';
                    state <= IDLE;

            END CASE;
        END IF;
    END PROCESS;

END Behavioral;
