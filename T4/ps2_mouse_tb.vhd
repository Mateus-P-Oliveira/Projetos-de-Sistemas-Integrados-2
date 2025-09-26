--Mateus Pinto de Oliveira
LIBRARY IEEE;
USE IEEE.STD_LOGIC_1164.ALL;
USE IEEE.NUMERIC_STD.ALL;

ENTITY ps2_mouse_tb IS
END ps2_mouse_tb;

ARCHITECTURE behavior OF ps2_mouse_tb IS

  COMPONENT ps2_mouse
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
  END COMPONENT;

  SIGNAL clk : STD_LOGIC := '0';
  SIGNAL rst : STD_LOGIC := '1';
  SIGNAL ps2_clk : STD_LOGIC := '1';
  SIGNAL ps2_data : STD_LOGIC := '1';
  SIGNAL LR_sig : STD_LOGIC_VECTOR(1 DOWNTO 0);
  SIGNAL XV_sig : STD_LOGIC;
  SIGNAL YV_sig : STD_LOGIC;
  SIGNAL XS_sig : STD_LOGIC;
  SIGNAL YS_sig : STD_LOGIC;
  SIGNAL X_sig : STD_LOGIC_VECTOR(7 DOWNTO 0);
  SIGNAL Y_sig : STD_LOGIC_VECTOR(7 DOWNTO 0);
  SIGNAL enable_sig : STD_LOGIC;

  CONSTANT CLK_PERIOD : TIME := 10 ns;

  -- Função para calcular bit de paridade ímpar
  FUNCTION parity_odd(data : STD_LOGIC_VECTOR(7 DOWNTO 0)) RETURN STD_LOGIC IS
    VARIABLE count : INTEGER := 0;
  BEGIN
    FOR i IN 0 TO 7 LOOP
      IF data(i) = '1' THEN
        count := count + 1;
      END IF;
    END LOOP;
    IF (count MOD 2) = 0 THEN
      RETURN '1'; -- precisa adicionar um 1 para tornar o total de ‘1’ ímpar
    ELSE
      RETURN '0';
    END IF;
  END FUNCTION;

  -- Procedimento para enviar uma palavra de 11 bits (start + 8 bits + paridade + stop)
  PROCEDURE send_ps2_word(
    SIGNAL ps2_clk : OUT STD_LOGIC;
    SIGNAL ps2_data : OUT STD_LOGIC;
    byte : STD_LOGIC_VECTOR(7 DOWNTO 0)
  ) IS
    VARIABLE parity : STD_LOGIC;
  BEGIN
    parity := parity_odd(byte);

    -- start bit
    ps2_data <= '0';
    WAIT FOR 20 us;
    ps2_clk <= '0';
    WAIT FOR 20 us;
    ps2_clk <= '1';

    -- 8 data bits (LSB first)
    FOR i IN 0 TO 7 LOOP
      ps2_data <= byte(i);
      WAIT FOR 20 us;
      ps2_clk <= '0';
      WAIT FOR 20 us;
      ps2_clk <= '1';
    END LOOP;

    -- paridade correta
    ps2_data <= parity;
    WAIT FOR 20 us;
    ps2_clk <= '0';
    WAIT FOR 20 us;
    ps2_clk <= '1';

    -- stop bit
    ps2_data <= '1';
    WAIT FOR 20 us;
    ps2_clk <= '0';
    WAIT FOR 20 us;
    ps2_clk <= '1';
  END PROCEDURE;

BEGIN

  -- Instanciação do DUT
  uut : ps2_mouse
  PORT MAP(
    clock_in => clk,
    reset_in => rst,
    ps2_clock => ps2_clk,
    ps2_data => ps2_data,
    LR => LR_sig,
    XV => XV_sig,
    YV => YV_sig,
    XS => XS_sig,
    YS => YS_sig,
    X => X_sig,
    Y => Y_sig,
    enable => enable_sig
  );

  -- Clock de 100 MHz
  clk_process : PROCESS
  BEGIN
    clk <= '0';
    WAIT FOR CLK_PERIOD/2;
    clk <= '1';
    WAIT FOR CLK_PERIOD/2;
  END PROCESS;

  -- Estímulos e verificações
  stim_proc : PROCESS
    VARIABLE detected : BOOLEAN;
  BEGIN
    -- Reset inicial
    rst <= '1';
    WAIT FOR 50 ns;
    rst <= '0';
    WAIT FOR 100 ns;

    ----------------------------------------
    -- Teste 1: X negativo (-4), Y positivo (+6), sem botões, sem overflow
    -- Byte de status:
    --   b7=0 (Y overflow=0), b6=0 (X overflow=0)
    --   b5=0 (YS=0 → Y positivo), b4=1 (XS=1 → X negativo)
    --   b3=1 (constante PS/2), b2=0
    --   b1=0 (Right solto), b0=0 (Left solto)
    -- → 0 0 0 1 1 0 0 0 = "00011000"
    send_ps2_word(ps2_clk, ps2_data, "00011000"); -- status
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "11111100"); -- X = -4  (0xFC)
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000110"); -- Y = +6  (0x06)

    -- Loop curto para detectar enable_sig em até 10 ciclos de clk
    detected := false;
    FOR i IN 0 TO 9 LOOP
      WAIT UNTIL rising_edge(clk);
      IF enable_sig = '1' THEN
        detected := true;
        EXIT;
      END IF;
    END LOOP;

    --assert detected
    --  report "Erro: enable não foi ativado (Teste 1)!" severity warning;

    -- Verificações do conteúdo
    ASSERT XS_sig = '1'
    REPORT "Erro: XS incorreto (Teste 1)!" SEVERITY warning; -- X negativo
    ASSERT YS_sig = '0'
    REPORT "Erro: YS incorreto (Teste 1)!" SEVERITY warning; -- Y positivo
    ASSERT X_sig = "11111100"
    REPORT "Erro: X incorreto (Teste 1)!" SEVERITY warning;
    ASSERT Y_sig = "00000110"
    REPORT "Erro: Y incorreto (Teste 1)!" SEVERITY warning;
    ASSERT LR_sig = "00"
    REPORT "Erro: LR incorreto (Teste 1)!" SEVERITY warning;
    ASSERT XV_sig = '0'
    REPORT "Erro: XV incorreto (Teste 1)!" SEVERITY warning;
    ASSERT YV_sig = '0'
    REPORT "Erro: YV incorreto (Teste 1)!" SEVERITY warning;

    WAIT FOR 50 us;

    ----------------------------------------
    -- Teste 2: X positivo (+5), Y negativo (-1), sem botões, sem overflow
    -- Byte de status:
    --   b7=0 (YV=0), b6=0 (XV=0)
    --   b5=1 (YS=1 → Y negativo), b4=0 (XS=0 → X positivo)
    --   b3=1, b2=0, b1=0, b0=0
    -- → "00101000" (0x28)
    send_ps2_word(ps2_clk, ps2_data, "00101000"); -- status
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000101"); -- X = +5  (0x05)
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "11111111"); -- Y = -1  (0xFF)

    detected := false;
    FOR i IN 0 TO 9 LOOP
      WAIT UNTIL rising_edge(clk);
      IF enable_sig = '1' THEN
        detected := true;
        EXIT;
      END IF;
    END LOOP;

    --assert detected
    --report "Erro: enable não foi ativado (Teste 2)!" severity warning;

    ASSERT XS_sig = '0'
    REPORT "Erro: XS incorreto (Teste 2)!" SEVERITY warning; -- X positivo
    ASSERT YS_sig = '1'
    REPORT "Erro: YS incorreto (Teste 2)!" SEVERITY warning; -- Y negativo
    ASSERT X_sig = "00000101"
    REPORT "Erro: X incorreto (Teste 2)!" SEVERITY warning;
    ASSERT Y_sig = "11111111"
    REPORT "Erro: Y incorreto (Teste 2)!" SEVERITY warning;
    ASSERT LR_sig = "00"
    REPORT "Erro: LR incorreto (Teste 2)!" SEVERITY warning;
    ASSERT XV_sig = '0'
    REPORT "Erro: XV incorreto (Teste 2)!" SEVERITY warning;
    ASSERT YV_sig = '0'
    REPORT "Erro: YV incorreto (Teste 2)!" SEVERITY warning;

    WAIT FOR 50 us;

    ----------------------------------------
    -- Teste 3: Botão esquerdo e direito pressionados, sem movimento, sem overflow
    -- Byte de status:
    --   b0=1 (Left=1), b1=1 (Right=1), b3=1
    --   b4=0, b5=0, b6=0, b7=0
    -- → "00001011" (0x0B)
    send_ps2_word(ps2_clk, ps2_data, "00001011"); -- status
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- X = 0
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- Y = 0

    detected := false;
    FOR i IN 0 TO 9 LOOP
      WAIT UNTIL rising_edge(clk);
      IF enable_sig = '1' THEN
        detected := true;
        EXIT;
      END IF;
    END LOOP;

    -- assert detected
    --  report "Erro: enable não foi ativado (Teste 3)!" severity warning;

    ASSERT LR_sig = "11"
    REPORT "Erro: LR incorreto (Teste 3)!" SEVERITY warning; -- ambos botões
    ASSERT X_sig = "00000000"
    REPORT "Erro: X incorreto (Teste 3)!" SEVERITY warning;
    ASSERT Y_sig = "00000000"
    REPORT "Erro: Y incorreto (Teste 3)!" SEVERITY warning;
    ASSERT XS_sig = '0'
    REPORT "Erro: XS incorreto (Teste 3)!" SEVERITY warning;
    ASSERT YS_sig = '0'
    REPORT "Erro: YS incorreto (Teste 3)!" SEVERITY warning;
    ASSERT XV_sig = '0'
    REPORT "Erro: XV incorreto (Teste 3)!" SEVERITY warning;
    ASSERT YV_sig = '0'
    REPORT "Erro: YV incorreto (Teste 3)!" SEVERITY warning;

    WAIT FOR 50 us;

    ----------------------------------------
    -- Teste 4: Overflow em X e Y, sem movimento, sem botões
    -- Byte de status:
    --   b6=1 (XV=1), b7=1 (YV=1), b3=1, b4=0, b5=0, b1=0, b0=0
    -- → "11001000" (0xC8)
    send_ps2_word(ps2_clk, ps2_data, "11001000"); -- status
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- X = 0
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- Y = 0

    detected := false;
    FOR i IN 0 TO 9 LOOP
      WAIT UNTIL rising_edge(clk);
      IF enable_sig = '1' THEN
        detected := true;
        EXIT;
      END IF;
    END LOOP;

    -- assert detected
    --  report "Erro: enable não foi ativado (Teste 4)!" severity warning;

    ASSERT XV_sig = '1'
    REPORT "Erro: XV incorreto (Teste 4)!" SEVERITY warning;
    ASSERT YV_sig = '1'
    REPORT "Erro: YV incorreto (Teste 4)!" SEVERITY warning;
    ASSERT XS_sig = '0'
    REPORT "Erro: XS incorreto (Teste 4)!" SEVERITY warning;
    ASSERT YS_sig = '0'
    REPORT "Erro: YS incorreto (Teste 4)!" SEVERITY warning;
    ASSERT X_sig = "00000000"
    REPORT "Erro: X incorreto (Teste 4)!" SEVERITY warning;
    ASSERT Y_sig = "00000000"
    REPORT "Erro: Y incorreto (Teste 4)!" SEVERITY warning;
    ASSERT LR_sig = "00"
    REPORT "Erro: LR incorreto (Teste 4)!" SEVERITY warning;

    WAIT FOR 50 us;

    ----------------------------------------
    -- Teste 5: Nenhum movimento, sem botões, sem overflow
    -- Byte de status neutro: b3=1, demais bits = 0 → "00001000" (0x08)
    send_ps2_word(ps2_clk, ps2_data, "00001000"); -- status
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- X = 0
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- Y = 0

    detected := false;
    FOR i IN 0 TO 9 LOOP
      WAIT UNTIL rising_edge(clk);
      IF enable_sig = '1' THEN
        detected := true;
        EXIT;
      END IF;
    END LOOP;

    --assert detected
    --  report "Erro: enable não foi ativado (Teste 5)!" severity warning;

    ASSERT X_sig = "00000000"
    REPORT "Erro: X incorreto (Teste 5)!" SEVERITY warning;
    ASSERT Y_sig = "00000000"
    REPORT "Erro: Y incorreto (Teste 5)!" SEVERITY warning;
    ASSERT LR_sig = "00"
    REPORT "Erro: LR incorreto (Teste 5)!" SEVERITY warning;
    ASSERT XS_sig = '0'
    REPORT "Erro: XS incorreto (Teste 5)!" SEVERITY warning;
    ASSERT YS_sig = '0'
    REPORT "Erro: YS incorreto (Teste 5)!" SEVERITY warning;
    ASSERT XV_sig = '0'
    REPORT "Erro: XV incorreto (Teste 5)!" SEVERITY warning;
    ASSERT YV_sig = '0'
    REPORT "Erro: YV incorreto (Teste 5)!" SEVERITY warning;

    WAIT FOR 50 us;

    ----------------------------------------

    ----------------------------------------
    -- Teste 7: Apenas botão direito pressionado, sem movimento, sem overflow
    -- Byte de status: b0=0, b1=1 (Right=1), b3=1 → "00001010" (0x0A)
    send_ps2_word(ps2_clk, ps2_data, "00001010"); -- status
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- X = 0
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- Y = 0

    detected := false;
    FOR i IN 0 TO 9 LOOP
      WAIT UNTIL rising_edge(clk);
      IF enable_sig = '1' THEN
        detected := true;
        EXIT;
      END IF;
    END LOOP;

    -- assert detected
    -- report "Erro: enable não foi ativado (Teste 7)!" severity warning;

    ASSERT LR_sig = "10"
    REPORT "Erro: LR incorreto (Teste 7)!" SEVERITY warning; -- apenas Right=1
    ASSERT X_sig = "00000000"
    REPORT "Erro: X incorreto (Teste 7)!" SEVERITY warning;
    ASSERT Y_sig = "00000000"
    REPORT "Erro: Y incorreto (Teste 7)!" SEVERITY warning;
    ASSERT XS_sig = '0'
    REPORT "Erro: XS incorreto (Teste 7)!" SEVERITY warning;
    ASSERT YS_sig = '0'
    REPORT "Erro: YS incorreto (Teste 7)!" SEVERITY warning;
    ASSERT XV_sig = '0'
    REPORT "Erro: XV incorreto (Teste 7)!" SEVERITY warning;
    ASSERT YV_sig = '0'
    REPORT "Erro: YV incorreto (Teste 7)!" SEVERITY warning;

    WAIT FOR 50 us;

    ----------------------------------------
    -- Teste 8: Overflow somente em X (XV=1), sem movimento, sem botões
    -- Byte de status: b6=1, b7=0, b3=1 → "01001000" (0x48)
    send_ps2_word(ps2_clk, ps2_data, "01001000"); -- status
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- X = 0
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- Y = 0

    detected := false;
    FOR i IN 0 TO 9 LOOP
      WAIT UNTIL rising_edge(clk);
      IF enable_sig = '1' THEN
        detected := true;
        EXIT;
      END IF;
    END LOOP;

    --assert detected
    --report "Erro: enable não foi ativado (Teste 8)!" severity warning;

    ASSERT XV_sig = '1'
    REPORT "Erro: XV incorreto (Teste 8)!" SEVERITY warning;
    ASSERT YV_sig = '0'
    REPORT "Erro: YV incorreto (Teste 8)!" SEVERITY warning;
    ASSERT XS_sig = '0'
    REPORT "Erro: XS incorreto (Teste 8)!" SEVERITY warning;
    ASSERT YS_sig = '0'
    REPORT "Erro: YS incorreto (Teste 8)!" SEVERITY warning;
    ASSERT LR_sig = "00"
    REPORT "Erro: LR incorreto (Teste 8)!" SEVERITY warning;
    ASSERT X_sig = "00000000"
    REPORT "Erro: X incorreto (Teste 8)!" SEVERITY warning;
    ASSERT Y_sig = "00000000"
    REPORT "Erro: Y incorreto (Teste 8)!" SEVERITY warning;

    WAIT FOR 50 us;

    ----------------------------------------
    -- Teste 9: Overflow somente em Y (YV=1), sem movimento, sem botões
    -- Byte de status: b7=1, b6=0, b3=1 → "10001000" (0x88)
    send_ps2_word(ps2_clk, ps2_data, "10001000"); -- status
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- X = 0
    WAIT FOR 100 us;
    send_ps2_word(ps2_clk, ps2_data, "00000000"); -- Y = 0

    detected := false;
    FOR i IN 0 TO 9 LOOP
      WAIT UNTIL rising_edge(clk);
      IF enable_sig = '1' THEN
        detected := true;
        EXIT;
      END IF;
    END LOOP;

    -- assert detected
    -- report "Erro: enable não foi ativado (Teste 9)!" severity warning;

    ASSERT XV_sig = '0'
    REPORT "Erro: XV incorreto (Teste 9)!" SEVERITY warning;
    ASSERT YV_sig = '1'
    REPORT "Erro: YV incorreto (Teste 9)!" SEVERITY warning;
    ASSERT XS_sig = '0'
    REPORT "Erro: XS incorreto (Teste 9)!" SEVERITY warning;
    ASSERT YS_sig = '0'
    REPORT "Erro: YS incorreto (Teste 9)!" SEVERITY warning;
    ASSERT LR_sig = "00"
    REPORT "Erro: LR incorreto (Teste 9)!" SEVERITY warning;
    ASSERT X_sig = "00000000"
    REPORT "Erro: X incorreto (Teste 9)!" SEVERITY warning;
    ASSERT Y_sig = "00000000"
    REPORT "Erro: Y incorreto (Teste 9)!" SEVERITY warning;

    WAIT FOR 50 us;

    ----------------------------------------
    -- Fim dos testes
    WAIT;
  END PROCESS;

END behavior;