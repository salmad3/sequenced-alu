library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.datapath.all;

entity sequenced_alu is
  port (
    clk, reset, enable : in std_logic;
    auto_mode, extended : in std_logic;
    code : in code_t;
    a, b : in word_t;
    issued : out code_t;
    data : out word_t;
    borrow, valid : out std_logic
  );
end entity;

architecture rtl of sequenced_alu is
  type schedule_t is array (natural range <>) of code_t;
  constant schedule : schedule_t := (x"0", x"1", x"8", x"2", x"7", x"3", x"6", x"4", x"5");
  signal position : natural range schedule'range;
begin
  process (clk)
    variable selected : code_t;
    variable result : result_t;
  begin
    if rising_edge(clk) then
      if reset = '1' then
        position <= 0;
        data <= (others => '0');
        issued <= (others => '0');
        borrow <= '0';
        valid <= '0';
      elsif enable = '1' then
        selected := code;
        if auto_mode = '1' then
          selected := schedule(position);
          if position = schedule'high then
            position <= 0;
          else
            position <= position + 1;
          end if;
        end if;

        result := evaluate(a, b, decode(selected), extended);
        issued <= selected;
        data <= result.data;
        borrow <= result.borrow;
        valid <= result.valid;
      else
        valid <= '0';
        borrow <= '0';
      end if;
    end if;
  end process;
end architecture;
