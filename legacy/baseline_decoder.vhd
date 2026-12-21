library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity baseline_decoder is
  port (
    code : in std_logic_vector(3 downto 0);
    enabled : in std_logic;
    mask : out std_logic_vector(15 downto 0)
  );
end entity;

architecture model of baseline_decoder is
begin
  process (all)
    variable k : natural range 0 to 15;
    variable bits : std_logic_vector(mask'range);
  begin
    bits := (others => '0');
    if enabled = '1' and not is_x(code) then
      k := to_integer(unsigned(code));
      if k < 5 then
        bits(15 - k) := '1';
      elsif k > 5 then
        bits(16 - k) := '1';
      end if;
    end if;
    mask <= bits;
  end process;
end architecture;
