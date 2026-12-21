library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.datapath.all;
use work.oracle.all;

entity exhaustive_tb is end;

architecture test of exhaustive_tb is
begin
  process
    variable r : result_t;
    variable op : select_t;
    variable last : natural;
  begin
    assert decode("00X0") = 0 severity failure;
    assert evaluate(x"FF", x"01", x"0001", 'X') = (x"00", '0', '0') severity failure;
    assert evaluate(x"FF", x"01", x"000" & "000X", '0') = (x"00", '0', '0') severity failure;
    for bank in std_logic range '0' to '1' loop
      if bank = '0' then last := 8; else last := 7; end if;
      for mask in 0 to 65535 loop
        op := to_unsigned(mask, 16);
        if mask = 0 or mask > 2 ** last or (op and (op - 1)) /= 0 then
          assert evaluate(x"00", x"FF", op, bank) = (x"00", '0', '0') severity failure;
          assert evaluate(x"F0", x"5A", op, bank) = (x"00", '0', '0') severity failure;
        end if;
      end loop;
      for k in 0 to 15 loop
        op := decode(to_unsigned(k, 4));
        assert op = to_unsigned(2 ** k, 16) severity failure;
        if k <= last then
          for a in 0 to 255 loop
            for b in 0 to 255 loop
              r := evaluate(to_unsigned(a, 8), to_unsigned(b, 8), op, bank);
              assert r = predict(a, b, k, bank)
                report "bank=" & std_logic'image(bank) & " op=" & integer'image(k)
                  & " a=" & integer'image(a) & " b=" & integer'image(b) severity failure;
            end loop;
          end loop;
        end if;
      end loop;
    end loop;
    report "Package matched all defined operations and rejected invalid masks";
    std.env.finish;
  end process;
end;
