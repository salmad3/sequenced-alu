library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.datapath.all;

entity compatibility_tb is end;

architecture test of compatibility_tb is
  signal clk, base_neg, extra_neg : std_logic := '0';
  signal a, b, base, extra : word_t;
  signal mask : select_t;
begin
  first: entity work.baseline_alu port map (clk, a, b, mask, base, base_neg);
  second: entity work.baseline_alu
    generic map (extended => true)
    port map (clk, a, b, mask, extra, extra_neg);

  process
    type operations is array (0 to 8) of natural;
    -- An add immediately follows each subtraction. No initial flag is assumed.
    constant order : operations := (1, 0, 2, 3, 4, 5, 6, 7, 8);
    variable current : result_t;
    variable stale : natural := 0;
  begin
    for x in 0 to 255 loop
      for y in 0 to 255 loop
        a <= to_unsigned(x, 8);
        b <= to_unsigned(y, 8);
        for i in order'range loop
          mask <= to_unsigned(2 ** order(i), 16);
          wait for 1 ns;
          clk <= '1';
          wait for 1 ns;

          current := evaluate(a, b, mask, '0');
          assert current.valid = '1' and base = current.data
            report "base result mismatch, mask=" & to_hstring(mask) &
              " A=" & to_hstring(a) & " B=" & to_hstring(b) severity failure;
          if order(i) = 0 and x < y then
            assert base_neg = '1' and current.borrow = '0' severity failure;
            stale := stale + 1;
          else
            assert base_neg = current.borrow severity failure;
          end if;

          if order(i) < 8 then
            current := evaluate(a, b, mask, '1');
            assert current.valid = '1' and extra = current.data and extra_neg = current.borrow
              report "extended result mismatch, mask=" & to_hstring(mask) &
                " A=" & to_hstring(a) & " B=" & to_hstring(b) severity failure;
          end if;
          clk <= '0';
          wait for 1 ns;
        end loop;
      end loop;
    end loop;
    assert stale = 256 * 255 / 2 severity failure;
    report "All defined result bytes matched. Stale flags after subtract then add: " &
      natural'image(stale);
    std.env.finish;
  end process;
end;
