library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity legacy_tb is end;

architecture test of legacy_tb is
  subtype nibble is std_logic_vector(3 downto 0);
  subtype mask is std_logic_vector(15 downto 0);
  type selections is array (0 to 15) of mask;
  constant original : selections := (
    x"8000", x"4000", x"2000", x"1000", x"0800", x"0000", x"0400", x"0200",
    x"0100", x"0080", x"0040", x"0020", x"0010", x"0008", x"0004", x"0002"
  );
  type codes is array (0 to 8) of natural;
  constant transitions : codes := (0, 1, 8, 2, 7, 3, 6, 4, 5);
  type results is array (0 to 8) of unsigned(7 downto 0);
  -- Baseline ALU outputs for A=A5 and B=3C, indexed by the selected bit number.
  constant expected : results := (x"E1", x"69", x"5A", x"DB", x"42", x"24", x"BD", x"99", x"66");

  signal clk, advance, reset_n, enabled : std_logic := '0';
  signal hold : std_logic := '1';
  signal a : std_logic_vector(7 downto 0) := x"A5";
  signal qa, qb : std_logic_vector(7 downto 0);
  signal state, probe : nibble;
  signal decoded, observed : mask;
  signal indexed : unsigned(15 downto 0);
  signal historical, remapped, direct : unsigned(7 downto 0);
  signal neg, direct_neg : std_logic;
  signal direct_clk : std_logic := '0';
  signal direct_op : unsigned(15 downto 0) := x"0002";
begin
  -- Reconstruct the registered arithmetic path from the lab schematic.
  reg_a: entity work.baseline_register port map (a, reset_n, clk, qa);
  reg_b: entity work.baseline_register port map (x"3C", reset_n, clk, qb);
  control: entity work.baseline_fsm port map (clk, advance, hold, state);
  decoder: entity work.baseline_decoder port map (state, enabled, decoded);
  alu: entity work.baseline_alu port map (
    clk, unsigned(qa), unsigned(qb), unsigned(decoded), historical, neg
  );

  -- Same registered operands, same state, same ALU. Only the mapping changes.
  indexed <= shift_left(to_unsigned(1, 16), to_integer(unsigned(state)))
             when enabled = '1' else x"0000";
  comparison: entity work.baseline_alu port map (
    clk, unsigned(qa), unsigned(qb), indexed, remapped, open
  );

  -- These independent probes can supply codes and masks the FSM cannot reach.
  sweep: entity work.baseline_decoder port map (probe, enabled, observed);
  isolated: entity work.baseline_alu port map (
    direct_clk, x"01", x"02", direct_op, direct, direct_neg
  );

  process
    procedure run_cycle(on_falling : std_logic; stride : positive) is
      variable k, pos : natural;
      variable sampled : mask;
      variable reached, remapped_bits : unsigned(15 downto 0) := x"0000";
    begin
      for i in transitions'range loop
        pos := i * stride mod 9;
        k := transitions(pos);
        advance <= '1';
        wait for 1 ns;
        sampled := decoded;
        assert unsigned(state) = k and sampled = original(k) and indexed = 2 ** k
          report "unexpected sampled state or mask at step " & integer'image(i) severity failure;
        reached := reached or (unsigned(sampled) and x"01FF");
        remapped_bits := remapped_bits or indexed;
        clk <= '1';
        wait for 1 ns;
        assert unsigned(state) = transitions((pos + 1) mod 9)
          report "wrong state after rising edge" severity failure;
        if sampled = x"0100" then
          assert historical = x"66" severity failure;
        else
          assert historical = x"00" severity failure;
        end if;
        assert neg = '0' and remapped = expected(k)
          report "unexpected ALU result for code " & integer'image(k) severity failure;
        advance <= on_falling;
        wait for 1 ns;
        clk <= '0';
        wait for 1 ns;
        assert unsigned(state) = transitions((pos + stride) mod 9)
          report "wrong state after falling edge" severity failure;
      end loop;
      assert reached = x"0100" and remapped_bits = x"01FF" and state = x"0"
        report "unexpected operation coverage" severity failure;
    end procedure;
  begin
    -- Check the complete binary decoder table, with enable low and high.
    for active in std_logic range '0' to '1' loop
      enabled <= active;
      for k in original'range loop
        probe <= std_logic_vector(to_unsigned(k, 4));
        wait for 1 ns;
        if active = '0' then
          assert observed = x"0000" severity failure;
        else
          assert observed = original(k) and observed(0) = '0' severity failure;
        end if;
      end loop;
    end loop;
    report "Legacy decoder skips code 5 and never selects bit 0";

    -- Prime both operand registers with the FSM held at its initial state.
    assert qa = x"00" and qb = x"00" severity failure;
    reset_n <= '1'; enabled <= '0'; wait for 1 ns;
    clk <= '1'; wait for 1 ns;
    assert qa = x"A5" and qb = x"3C" and historical = x"00" severity failure;
    clk <= '0'; wait for 1 ns;
    hold <= '0'; enabled <= '1'; wait for 1 ns;
    run_cycle('1', 2);
    report "FSM advances on both edges. ALU samples 0 8 7 6 5 1 2 3 4";
    run_cycle('0', 1);
    report "FSM held at falling edges. ALU samples 0 1 8 2 7 3 6 4 5";
    report "Both schedules reach only XNOR with legacy decoding and all operations when remapped";

    -- The controller holds its state while hold is high. Releasing hold
    -- advances it even with clk low. Only reset_n clears the input registers.
    advance <= '1'; wait for 1 ns;
    clk <= '1'; wait for 1 ns;
    hold <= '1'; wait for 1 ns;
    clk <= '0'; wait for 1 ns;
    assert state = x"1" and qa = x"A5" and qb = x"3C"
      report "hold must preserve the state and operand values" severity failure;
    hold <= '0'; wait for 1 ns;
    assert state = x"8" and clk = '0' and qa = x"A5" and qb = x"3C"
      report "releasing hold must advance only the controller" severity failure;
    a <= x"F0"; wait for 1 ns;
    clk <= '1'; wait for 1 ns;
    assert qa = x"F0" and historical = x"66"
      report "ALU must sample the previous registered operands" severity failure;
    reset_n <= '0'; wait for 1 ns;
    assert state = x"2" and qa = x"00" and qb = x"00" and historical = x"66"
      report "reset_n must clear only the input registers" severity failure;

    direct_clk <= '1'; wait for 1 ns;
    assert direct = x"FF" and direct_neg = '1' severity failure;
    direct_clk <= '0'; direct_op <= x"0001"; wait for 1 ns;
    direct_clk <= '1'; wait for 1 ns;
    assert direct = x"03" and direct_neg = '1' severity failure;
    report "Direct ALU stimulus keeps borrow high on 1 + 2 after 1 - 2";
    std.env.finish;
  end process;
end;
