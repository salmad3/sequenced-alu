library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.datapath.all;
use work.oracle.all;

entity interface_tb is
  generic (sweep : boolean := false);
end;

architecture test of interface_tb is
  signal clk, reset, enable, auto_mode, extended, valid, borrow : std_logic := '0';
  signal code, issued : code_t := x"0";
  signal a, b, data : word_t := x"00";
begin
  dut: entity work.sequenced_alu port map (
    clk, reset, enable, auto_mode, extended, code, a, b, issued, data, borrow, valid
  );

  process
    -- Expected order at the pins, independent of the internal phase register.
    type order_t is array (0 to 8) of natural;
    constant order : order_t := (0, 1, 8, 2, 7, 3, 6, 4, 5);
    variable position : natural range order'range := 0;
    variable expected : result_t;
    variable instruction : natural;
    variable initialized : boolean := false;
    variable count : natural := 0;
    variable controls : std_logic_vector(3 downto 0);

    procedure check_pins(moment : string) is
    begin
      assert issued = to_unsigned(instruction, 4) and data = expected.data
        and borrow = expected.borrow and valid = expected.valid
        report "pin mismatch " & moment & " rst/en/auto/ext=" &
          to_string(std_logic_vector'(reset, enable, auto_mode, extended)) &
          " code=" & to_hstring(code) & " a=" & to_hstring(a) & " b=" & to_hstring(b) &
          " expected op/data/borrow/valid=" & integer'image(instruction) & "/" &
          to_hstring(expected.data) & "/" & std_logic'image(expected.borrow) & "/" &
          std_logic'image(expected.valid) & " observed=" & integer'image(to_integer(issued)) &
          "/" & to_hstring(data) & "/" & std_logic'image(borrow) & "/" & std_logic'image(valid)
        severity failure;
    end procedure;

    procedure tick(rst, en, auto, bank : std_logic; op, x, y : natural) is
    begin
      reset <= rst; enable <= en; auto_mode <= auto; extended <= bank;
      code <= to_unsigned(op, 4);
      a <= to_unsigned(x, 8); b <= to_unsigned(y, 8);
      wait for 1 ns;
      if initialized and not sweep then check_pins("before rise"); end if;
      clk <= '1';
      if rst = '1' then
        position := 0;
        instruction := 0;
        expected := (x"00", '0', '0');
      elsif en = '0' then
        expected.valid := '0';
        expected.borrow := '0';
      else
        instruction := op;
        if auto = '1' then
          instruction := order(position);
          position := (position + 1) mod order'length;
        end if;
        expected := predict(x, y, instruction, bank);
      end if;
      wait for 1 ns;
      check_pins("after rise");
      initialized := true;
      if not sweep then
        -- Check that the result does not follow inputs during the high level.
        a <= not a; b <= not b; code <= not code; extended <= not extended;
        wait for 1 ns;
        check_pins("during high");
      end if;
      clk <= '0';
      wait for 1 ns;
      if not sweep then check_pins("after fall"); end if;
    end procedure;
  begin
    -- Counts and position assertions check stimulus construction.
    -- check_pins compares the observed DUT outputs with the model.
    if sweep then
      tick('1', '0', '0', '0', 0, 0, 0);
      for bank in std_logic range '0' to '1' loop
        for op in 0 to 15 loop
          for x in 0 to 255 loop
            for y in 0 to 255 loop
              tick('0', '1', '0', bank, op, x, y);
              count := count + 1;
            end loop;
          end loop;
        end loop;
      end loop;
      assert count = 2097152 severity failure;
      report "Registered manual sweep passed " & natural'image(count) & " vectors";
    else
      for phase in order'range loop
        for pattern in 0 to 15 loop
          controls := std_logic_vector(to_unsigned(pattern, 4));
          for op in 0 to 15 loop
            tick('1', '1', '1', '0', 15, 0, 0);
            for i in 1 to phase loop
              tick('0', '1', '1', '0', 15, 17, 34);
            end loop;
            -- A manual subtraction primes both flags without consuming a phase.
            tick('0', '1', '0', '0', 1, 1, 2);
            assert position = phase severity failure;
            tick(controls(3), controls(2), controls(1), controls(0), op, 165, 60);
            -- A following automatic issue exposes a skipped, repeated or reset phase.
            tick('0', '1', '1', '0', 15, 85, 170);
            count := count + 1;
          end loop;
        end loop;
      end loop;
      assert count = 2304 severity failure;
      report "Phase/control matrix passed " & natural'image(count) & " cases";
    end if;
    std.env.finish;
  end process;
end;
