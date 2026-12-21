library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.datapath.all;

-- Shares only the interface types with the implementation.
package oracle is
  function predict(a, b, op : natural; bank : std_logic) return result_t;
end package;

package body oracle is
  -- Integer arithmetic and a per-bit truth table keep the oracle independent
  -- of the RTL's vector operators and one-hot case choices.
  function arithmetic(a, b, operation : natural; bank : std_logic) return natural is
    variable av, bv, answer, bit_value : natural := 0;
  begin
    if bank = '1' then
      case operation is
        when 0 => return a / 4;
        when 1 => return (a - b + 4) mod 256;
        when 2 => if a >= b then return a; else return b; end if;
        when 3 => return (b mod 16) * 16 + (a mod 16);
        when 4 => return (a + 1) mod 256;
        when 6 => return (15 - a / 16) * 16 + (a mod 16);
        when 7 => return (b mod 32) * 8 + b / 32;
        when others => null; -- AND shares the table below
      end case;
    end if;

    case operation is
      when 0 => return (a + b) mod 256;
      when 1 => return (a - b) mod 256;
      when 2 => return 255 - a;
      when others => null;
    end case;
    for i in 0 to 7 loop
      av := a / (2 ** i) mod 2;
      bv := b / (2 ** i) mod 2;
      case operation is
        when 3 => bit_value := 1 - av * bv;
        when 4 => bit_value := (1 - av) * (1 - bv);
        when 5 => bit_value := av * bv;
        when 6 => bit_value := av + bv - av * bv;
        when 7 => bit_value := (av + bv) mod 2;
        when 8 => bit_value := 1 - (av + bv) mod 2;
        when others => report "oracle input out of range" severity failure;
      end case;
      answer := answer + bit_value * (2 ** i);
    end loop;
    return answer;
  end function;

  function predict(a, b, op : natural; bank : std_logic) return result_t is
    variable result : result_t := (x"00", '0', '0');
  begin
    if op < 8 or (op = 8 and bank = '0') then
      result.valid := '1';
      result.data := to_unsigned(arithmetic(a, b, op, bank), 8);
      if bank = '0' and op = 1 and (a - b) < 0 then
        result.borrow := '1';
      end if;
    end if;
    return result;
  end function;
end package body;
