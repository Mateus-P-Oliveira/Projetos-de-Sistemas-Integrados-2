-- Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY driver_i2c IS
    PORT (
        clock : IN STD_LOGIC; -- 50MHz
        reset : IN STD_LOGIC; -- ativo alto, assíncrono
        wr_data : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        wr_addr : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        wr_enable : IN STD_LOGIC;
        rd_data : OUT STD_LOGIC_VECTOR(7 DOWNTO 0);
        rd_addr : IN STD_LOGIC_VECTOR(7 DOWNTO 0);
        rd_enable : IN STD_LOGIC;
        done : OUT STD_LOGIC;
        scl : OUT STD_LOGIC;
        sda : INOUT STD_LOGIC
    );
END driver_i2c;

ARCHITECTURE Behavioral OF driver_i2c IS
    -- Clock divider para gerar SCL (~100kHz)
    CONSTANT DIV_COUNT : INTEGER := 250; -- 50MHz/ DIV_COUNT/2 = 100kHz
    SIGNAL clk_cnt : INTEGER RANGE 0 TO DIV_COUNT - 1 := 0;
    SIGNAL scl_int : STD_LOGIC := '1';

    -- SDA bidirecional
    SIGNAL sda_out : STD_LOGIC := '1';
    SIGNAL sda_dir : STD_LOGIC := '0'; -- '1' = drive, '0' = tri-state
    SIGNAL sda_int : STD_LOGIC;

    -- FSM states
    TYPE state_type IS (
        IDLE,
        START,
        CTRL_BYTE_WR,
        ADDR_BYTE,
        DATA_BYTE,
        RESTART,
        CTRL_BYTE_RD,
        READ_BYTE,
        SEND_NACK,
        STOP,
        DONE_STATE
    );
    SIGNAL state : state_type := IDLE;
    SIGNAL bit_cnt : INTEGER RANGE -1 TO 7 := 0;
    SIGNAL shift_reg : STD_LOGIC_VECTOR(7 DOWNTO 0) := (OTHERS => '0');
    SIGNAL ack : STD_LOGIC;
    SIGNAL op_read : STD_LOGIC;
    SIGNAL ctrl_byte_sig : STD_LOGIC_VECTOR(7 DOWNTO 0);

BEGIN
    -- SDA inout buffer
    sda <= sda_out WHEN sda_dir = '1' ELSE
        'Z';
    sda_int <= sda; -- leitura

    -- Geração de SCL a partir de clock de 50MHz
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

    -- FSM de controle I2C
    PROCESS (reset, clock)
    BEGIN
        IF reset = '1' THEN
            state <= IDLE;
            done <= '0';
            sda_dir <= '0';
            sda_out <= '1';
            bit_cnt <= 0;
            rd_data <= (OTHERS => '0');
        ELSIF rising_edge(clock) THEN
            -- Default outputs
            done <= '0';
            CASE state IS
                WHEN IDLE =>
                    sda_dir <= '0';
                    sda_out <= '1';
                    IF wr_enable = '1' THEN
                        op_read <= '0';
                        ctrl_byte_sig <= "10100000"; -- 0xA0
                        state <= START;
                    ELSIF rd_enable = '1' THEN
                        op_read <= '1';
                        ctrl_byte_sig <= "10100000"; -- 0xA0 for initial address write
                        state <= START;
                    END IF;

                WHEN START =>
                    -- START condition: SDA 1->0 while SCL=1
                    sda_dir <= '1';
                    sda_out <= '0';
                    IF scl_int = '1' THEN
                        bit_cnt <= 7;
                        shift_reg <= ctrl_byte_sig;
                        IF op_read = '0' THEN
                            state <= CTRL_BYTE_WR;
                        ELSE
                            state <= CTRL_BYTE_WR;
                        END IF;
                    END IF;

                WHEN CTRL_BYTE_WR =>
                    -- Envia CTRL byte MSB first, depois ACK
                    IF scl_int = '0' THEN
                        -- Na metade baixa de SCL, apenas dirigimos SDA se ainda tiver bits a enviar
                        IF bit_cnt >= 0 THEN
                            sda_dir <= '1';
                            sda_out <= shift_reg(bit_cnt);
                        ELSE
                            -- bit_cnt = -1: estamos no "bit de ACK", mas como SCL=0, mantemos mestre
                            sda_dir <= '0'; -- já liberado, aguardando pull-up/escravo
                        END IF;

                    ELSIF scl_int = '1' THEN
                        -- Na borda alta de SCL, avançamos o contador ou capturamos o ACK
                        IF bit_cnt > 0 THEN
                            -- ainda tenho bits de dados para enviar
                            bit_cnt <= bit_cnt - 1;
                        ELSIF bit_cnt = 0 THEN
                            -- último bit de dados foi neste ciclo, agora vamos para ACK
                            bit_cnt <= - 1;
                            sda_dir <= '0'; -- libera SDA para o escravo responder ACK
                        ELSE
                            -- bit_cnt = -1: ciclo de ACK do escravo
                            ack <= sda_int; -- captura ACK (0 = OK, 1 = NACK)
                            -- prepara próximo byte de endereço
                            shift_reg <= wr_addr;
                            bit_cnt <= 7;
                            state <= ADDR_BYTE;
                        END IF;
                    END IF;
                WHEN ADDR_BYTE =>
                    -- Endereço de palavra e ACK
                    IF scl_int = '0' THEN
                        IF bit_cnt >= 0 THEN
                            sda_dir <= '1';
                            sda_out <= shift_reg(bit_cnt);
                        ELSE
                            sda_dir <= '0';
                        END IF;
                    ELSIF scl_int = '1' THEN
                        IF bit_cnt > 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSIF bit_cnt = 0 THEN
                            bit_cnt <= - 1;
                        ELSIF bit_cnt =- 1 THEN
                            ack <= sda_int;
                            IF op_read = '0' THEN
                                state <= DATA_BYTE;
                                shift_reg <= wr_data;
                                bit_cnt <= 7;
                            ELSE
                                state <= RESTART;
                            END IF;
                        END IF;
                    END IF;

                WHEN DATA_BYTE =>
                    -- Escrita de dados
                    IF scl_int = '0' THEN
                        IF bit_cnt >= 0 THEN
                            sda_dir <= '1';
                            sda_out <= shift_reg(bit_cnt);
                        ELSE
                            sda_dir <= '0';
                        END IF;
                    ELSIF scl_int = '1' THEN
                        IF bit_cnt > 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSIF bit_cnt = 0 THEN
                            bit_cnt <= - 1;
                        ELSIF bit_cnt =- 1 THEN
                            ack <= sda_int;
                            state <= STOP;
                        END IF;
                    END IF;

                WHEN RESTART =>
                    -- Repeated START
                    IF scl_int = '1' THEN
                        sda_dir <= '1';
                        --sda_out <= '1';
                        sda_out <= '0';
                        shift_reg <= "10100001"; -- 0xA1
                        bit_cnt <= 7;
                        state <= CTRL_BYTE_RD;
                    END IF;

                WHEN CTRL_BYTE_RD =>
                    -- Envia byte de controle para leitura
                    IF scl_int = '0' THEN
                        sda_dir <= '1';
                        sda_out <= shift_reg(bit_cnt);
                    ELSIF scl_int = '1' THEN
                        IF bit_cnt > 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSE
                            bit_cnt <= - 1;
                        END IF;
                        IF bit_cnt =- 1 THEN
                            state <= READ_BYTE;
                            bit_cnt <= 7;
                        END IF;
                    END IF;

                WHEN READ_BYTE =>
                    -- Leitura de dados
                    IF scl_int = '0' THEN
                        sda_dir <= '0'; -- mestre libera SDA
                    ELSIF scl_int = '1' THEN
                        rd_data(bit_cnt) <= sda_int;
                        IF bit_cnt > 0 THEN
                            bit_cnt <= bit_cnt - 1;
                        ELSE
                            state <= SEND_NACK;
                        END IF;
                    END IF;

                WHEN SEND_NACK =>
                    -- NACK final
                    IF scl_int = '0' THEN
                        sda_dir <= '1';
                        sda_out <= '1';
                    ELSIF scl_int = '1' THEN
                        state <= STOP;
                    END IF;

                WHEN STOP =>
                    -- STOP condition: SDA 0->1 while SCL=1
                    IF scl_int = '1' THEN
                        sda_dir <= '1';
                        sda_out <= '1';
                        state <= DONE_STATE;
                    END IF;

                WHEN DONE_STATE =>
                    done <= '1';
                    state <= IDLE;

            END CASE;
        END IF;
    END PROCESS;

END Behavioral;