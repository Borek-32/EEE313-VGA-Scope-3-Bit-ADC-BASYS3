library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity top_adc is
    Port (
        din        : in  STD_LOGIC;
        hold       : out STD_LOGIC;
        sel        : out STD_LOGIC_VECTOR (2 downto 0);
        clk        : in  STD_LOGIC;

        code_valid : out STD_LOGIC;
        code_out   : out STD_LOGIC_VECTOR (2 downto 0);
		period_valid : out STD_LOGIC;
        led_out    : out STD_LOGIC_VECTOR (2 downto 0)
    );
end top_adc;

architecture Behavioral of top_adc is
    signal cnt     : integer := 0;
    signal counter1 : integer := 0;

	signal code_valid_i : std_logic := '0';
    type fsm is (idle, bit0, bit1, bit2);
    signal state : fsm := idle;

    signal dout_b : std_logic_vector(2 downto 0) := (others => '0');
    signal dclk   : std_logic := '0';
	signal done : std_logic := '0';
	-- period process
	type trig_fsm_t is (WAIT_LOW, WAIT_RISE_1, MEASURE, WAIT_RISE_2, HOLDOFF);
	signal tstate : trig_fsm_t := WAIT_LOW;

	signal prev_code : unsigned(2 downto 0) := (others => '0');
	signal holdoff_cnt : unsigned(7 downto 0) := (others => '0');
	signal period_cnt  : unsigned(15 downto 0) := (others => '0');

	constant TRIG_HIGH : unsigned(2 downto 0) := "100";
	constant TRIG_LOW  : unsigned(2 downto 0) := "011";
	constant HOLDOFF_S : unsigned(7 downto 0) := to_unsigned(8, 8);

	signal period_valid_i : std_logic := '0';
begin
period_valid <= period_valid_i;
code_out <= dout_b;
led_out  <= dout_b;
code_valid <= code_valid_i;
done <= '1' when (state = bit2 and cnt = 2) else '0';

    process(clk)
    begin
        if rising_edge(clk) then
            if counter1 = 199 then
                dclk <= not dclk;
                counter1 <= 0;
            else
                counter1 <= counter1 + 1;
            end if;
        end if;
    end process;


    process(dclk)
    begin
        if rising_edge(dclk) then

            case state is
                when idle =>
					code_valid_i <= '0';  -- active high
                    if cnt = 2 then
                        cnt   <= 0;
                        hold  <= '1';
                        state <= bit0;
                    else
                        sel   <= "000";
                        hold  <= '0';
                        cnt   <= cnt + 1;
                    end if;

                when bit0 =>
					code_valid_i <= '0';  -- active high
                    hold <= '1';
                    if cnt = 2 then
                        cnt   <= 0;
                        state <= bit1;
                        dout_b(2) <= din; -- MSB
                    else
                        sel <= "100";
                        cnt <= cnt + 1;
                    end if;

                when bit1 =>
					code_valid_i <= '0';  -- active high
                    hold <= '1';
                    if cnt = 2 then
                        cnt   <= 0;
                        state <= bit2;
                        dout_b(1) <= din; -- MB
                    else
                        sel <= dout_b(2) & "10";
                        cnt <= cnt + 1;
                    end if;

                when bit2 =>
                    hold <= '1';
                    if cnt = 2 then
                        cnt   <= 0;
                        state <= idle;
                        dout_b(0) <= din; -- LSB
                        code_valid_i <= '1';
                    else
                        sel <= dout_b(2) & dout_b(1) & '1';
                        cnt <= cnt + 1;
                    end if;


            end case;
        end if;
    end process;

	process(dclk)
	  variable c : unsigned(2 downto 0);
	begin
	  if rising_edge(dclk) then
		-- default: 1-pulse when a period completes
		period_valid_i <= '0';

		-- advance trigger FSM ONLY when a conversion is completed
		if done = '1' then
		  -- complete code at the exact completion moment:
		  -- MSBs already stored, LSB is the current comparator output (din)
		  c := unsigned(dout_b(2 downto 1) & din);

		  case tstate is
			when WAIT_LOW =>
			  period_cnt <= (others => '0');
			  if c <= TRIG_LOW then
				tstate <= WAIT_RISE_1;
			  end if;

			when WAIT_RISE_1 =>
			  -- first rising crossing -> start measuring
			  if (prev_code < TRIG_HIGH) and (c >= TRIG_HIGH) then
				period_cnt <= (others => '0');
				tstate <= MEASURE;
			  end if;

			when MEASURE =>
			  period_cnt <= period_cnt + 1;
			  -- re-arm only after going low enough
			  if c <= TRIG_LOW then
				tstate <= WAIT_RISE_2;
			  end if;

			when WAIT_RISE_2 =>
			  period_cnt <= period_cnt + 1;
			  -- second rising crossing -> one full period done
			  if (prev_code < TRIG_HIGH) and (c >= TRIG_HIGH) then
				period_valid_i <= '1';
				holdoff_cnt <= HOLDOFF_S;
				tstate <= HOLDOFF;
				-- optional cleanup:
				-- period_cnt <= (others => '0');
			  end if;

			when HOLDOFF =>
				-- end holdoff exactly after HOLDOFF_S samples
				if holdoff_cnt <= 1 then
					holdoff_cnt <= (others => '0');
					tstate <= WAIT_LOW;
				else
					holdoff_cnt <= holdoff_cnt - 1;
				end if;

		  end case;

		  -- always update last sample for edge detection
		  prev_code <= c;
		end if;
	  end if;
	end process;


end Behavioral;
