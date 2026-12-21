-- Simulation model of the old arithmetic banks. A one-hot mask selects an
-- operation. Only the defined one-hot inputs enter the compatibility study.
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity baseline_alu is
  generic (extended : boolean := false);
  port (
    clk : in std_logic;
    a, b : in unsigned(7 downto 0);
    mask : in unsigned(15 downto 0);
    data : out unsigned(7 downto 0);
    borrow : out std_logic
  );
end entity;

architecture model of baseline_alu is
begin
  process (clk)
    variable index : integer range -1 to 15;
  begin
    if rising_edge(clk) then
      index := -1;
      for i in mask'range loop
        if mask = 2 ** i then
          index := i;
        end if;
      end loop;

      if extended then
        if index /= 8 then
          borrow <= '0';
        end if;
        case index is
          when 0 => data <= "00" & a(7 downto 2);
          when 1 => data <= a + 4 - b;
          when 2 => data <= a when a >= b else b;
          when 3 => data <= b(3 downto 0) & a(3 downto 0);
          when 4 => data <= a + 1;
          when 5 => data <= a and b;
          when 6 => data <= (not a(7 downto 4)) & a(3 downto 0);
          when 7 => data <= b(4 downto 0) & b(7 downto 5);
          when 8 => data <= (others => '-');
          when others => data <= (others => '0');
        end case;
      else
        -- The missing update on add is intentional. It reproduces stale borrow.
        if index /= 0 then
          borrow <= '1' when index = 1 and a < b else '0';
        end if;
        case index is
          when 0 => data <= a + b;
          when 1 => data <= a - b;
          when 2 => data <= not a;
          when 3 => data <= not (a and b);
          when 4 => data <= not (a or b);
          when 5 => data <= a and b;
          when 6 => data <= a or b;
          when 7 => data <= a xor b;
          when 8 => data <= not (a xor b);
          when others => data <= (others => '0');
        end case;
      end if;
    end if;
  end process;
end architecture;
