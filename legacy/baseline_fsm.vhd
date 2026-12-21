-- Simulation only. The old state machine reacted to events on *both*
-- inputs in the sensitivity list, including the release of hold.
library ieee;
use ieee.std_logic_1164.all;

entity baseline_fsm is
  port (
    clk, advance, hold : in std_logic;
    state : out std_logic_vector(3 downto 0)
  );
end entity;

architecture model of baseline_fsm is
  type codes is array (0 to 8) of std_logic_vector(3 downto 0);
  constant cycle : codes := (x"0", x"1", x"8", x"2", x"7", x"3", x"6", x"4", x"5");
begin
  process
    variable phase : natural range cycle'range := 0;
  begin
    if hold = '0' and advance = '1' then
      phase := (phase + 1) mod cycle'length;
    end if;
    state <= cycle(phase);
    wait on clk, hold;
  end process;
end architecture;
