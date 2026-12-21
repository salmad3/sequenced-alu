library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use work.datapath.all;

entity trace_tb is end;

architecture test of trace_tb is
  signal clk, reset, enable, auto_mode, extended, valid, borrow : std_logic := '0';
  signal code, issued : code_t := x"0";
  signal a, b, data : word_t := x"00";
begin
  dut: entity work.sequenced_alu port map (
    clk, reset, enable, auto_mode, extended, code, a, b, issued, data, borrow, valid
  );

  process
    file measurements : text open write_mode is "trace.csv";
    procedure step(expected_code : code_t; expected : word_t;
                   flag : std_logic := '0'; accepted : std_logic := '1') is
      variable row : line;
    begin
      wait for 5 ns;
      write(row, integer'(now / 1 ns));
      clk <= '1';
      wait for 1 ns;
      assert (issued = expected_code and data = expected and
              borrow = flag and valid = accepted)
        report "issued=" & to_hstring(issued) & " data=" & to_hstring(data)
          & " borrow=" & std_logic'image(borrow) & " valid=" & std_logic'image(valid)
        severity failure;
      write(row, "," & to_string(reset) & "," & to_string(enable) & "," &
        to_string(auto_mode) & "," & to_string(extended) & "," & to_hstring(code) &
        "," & to_hstring(a) & "," & to_hstring(b) & "," & to_hstring(issued) &
        "," & to_hstring(data) & "," & to_string(borrow) & "," & to_string(valid));
      writeline(measurements, row);
      wait for 4 ns;
      clk <= '0';
    end procedure;
    variable header : line;
  begin
    write(header, string'("edge_ns,reset,enable,auto_mode,extended,code,a,b,issued,data,borrow,valid"));
    writeline(measurements, header);
    reset <= '1'; enable <= '1'; auto_mode <= '1';
    a <= x"01"; b <= x"02";
    step(x"0", x"00", '0', '0');
    reset <= '0';
    step(x"0", x"03");
    step(x"1", x"FF", '1');
    auto_mode <= '0';
    step(x"0", x"03"); -- addition immediately after borrow
    code <= x"1";
    step(x"1", x"FF", '1');
    enable <= '0'; auto_mode <= '1'; a <= x"0F"; b <= x"33";
    step(x"1", x"FF", '0', '0'); -- stall holds data, clears flags
    enable <= '1';
    step(x"8", x"C3");
    step(x"2", x"F0");
    step(x"7", x"3C");
    step(x"3", x"FC");
    step(x"6", x"3F");
    step(x"4", x"C0");
    step(x"5", x"03");
    step(x"0", x"42"); -- wrapped schedule
    auto_mode <= '0'; code <= x"F";
    step(x"F", x"00", '0', '0');
    extended <= '1'; code <= x"7";
    step(x"7", x"99");
    reset <= '1'; enable <= '0';
    step(x"0", x"00", '0', '0');
    reset <= '0'; enable <= '1'; auto_mode <= '1';
    step(x"0", x"03");
    step(x"1", x"E0");
    step(x"8", x"00", '0', '0'); -- reserved in this bank
    step(x"2", x"33");
    std.env.finish;
  end process;
end;
