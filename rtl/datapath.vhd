library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package datapath is
  subtype word_t is unsigned(7 downto 0);
  subtype code_t is unsigned(3 downto 0);
  subtype select_t is unsigned(15 downto 0);
  type result_t is record
    data : word_t;
    borrow, valid : std_logic;
  end record;
  constant empty_result : result_t := (x"00", '0', '0');

  function decode(code : code_t) return select_t;
  function evaluate(a, b : word_t; op : select_t; extended : std_logic) return result_t;
end package;

package body datapath is
  function decode(code : code_t) return select_t is
  begin
    if is_x(code) then
      return x"0000";
    end if;
    return shift_left(to_unsigned(1, 16), to_integer(code));
  end function;

  function evaluate(a, b : word_t; op : select_t; extended : std_logic) return result_t is
    variable r : result_t := empty_result;
  begin
    case extended is
      when '0' =>
        case op is
          when x"0001" => r.data := a + b;
          when x"0002" =>
            r.data := a - b;
            if a < b then
              r.borrow := '1';
            end if;
          when x"0004" => r.data := not a;
          when x"0008" => r.data := a nand b;
          when x"0010" => r.data := a nor b;
          when x"0020" => r.data := a and b;
          when x"0040" => r.data := a or b;
          when x"0080" => r.data := a xor b;
          when x"0100" => r.data := a xnor b;
          when others => return empty_result;
        end case;
      when '1' =>
        case op is
          when x"0001" => r.data := shift_right(a, 2);
          when x"0002" => r.data := a - b + 4;
          when x"0004" => r.data := maximum(a, b);
          when x"0008" => r.data := b(3 downto 0) & a(3 downto 0);
          when x"0010" => r.data := a + 1;
          when x"0020" => r.data := a and b;
          when x"0040" => r.data := a xor x"F0";
          when x"0080" => r.data := rotate_left(b, 3);
          when others => return empty_result;
        end case;
      when others => return empty_result;
    end case;
    r.valid := '1';
    return r;
  end function;
end package body;
