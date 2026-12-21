library ieee;
use ieee.std_logic_1164.all;

entity baseline_register is
  port (
    d : in std_logic_vector(7 downto 0);
    reset_n, clk : in std_logic;
    q : out std_logic_vector(7 downto 0)
  );
end entity;

architecture model of baseline_register is
begin
  process (clk, reset_n)
  begin
    if reset_n = '0' then
      q <= (others => '0');
    elsif rising_edge(clk) then
      q <= d;
    end if;
  end process;
end architecture;
