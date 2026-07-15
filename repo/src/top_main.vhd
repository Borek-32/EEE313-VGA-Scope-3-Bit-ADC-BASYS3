library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity top_main is
  port (
    -- Board clock (100 MHz)
    clk_100_in : in  std_logic;

    -- Comparator output into SAR
    din        : in  std_logic;

    -- SAR control outputs (to external DAC / mux / S&H)
    hold       : out std_logic;
    sel        : out std_logic_vector(2 downto 0);

    -- Debug LEDs (optional)
    led_out    : out std_logic_vector(2 downto 0);

    -- VGA outputs
    VGA_HS     : out std_logic;
    VGA_VS     : out std_logic;
    VGA_R      : out std_logic_vector(3 downto 0);
    VGA_G      : out std_logic_vector(3 downto 0);
    VGA_B      : out std_logic_vector(3 downto 0)
  );
end entity;

architecture rtl of top_main is

  ---------------------------------------------------------------------------
  -- Clock wizard (rename clk_wiz_0 to your IP name if different)
  ---------------------------------------------------------------------------
  component clk_wiz_0 is
    port (
      clk_in1   : in  std_logic;
      reset     : in  std_logic;
      locked    : out std_logic;
      clk_25meg : out std_logic
    );
  end component;

  signal pix_clk  : std_logic := '0';
  signal locked   : std_logic := '0';

  ---------------------------------------------------------------------------
  -- ADC + trigger signals
  ---------------------------------------------------------------------------
  signal code_out_s     : std_logic_vector(2 downto 0) := (others => '0');
  signal code_valid_s   : std_logic := '0';
  signal period_valid_s : std_logic := '0';

  ---------------------------------------------------------------------------
  -- VGA reset input (active-high inside vga_adc_scope_3bit)
  ---------------------------------------------------------------------------
  signal rst_vga : std_logic := '0';

begin

  -- Hold VGA logic in reset until clock wizard locks (recommended).
  -- If you truly want "no reset at all", replace with: rst_vga <= '0';
  rst_vga <= not locked;

  ---------------------------------------------------------------------------
  -- Clocking Wizard instance
  ---------------------------------------------------------------------------
  u_clk_wiz : clk_wiz_0
    port map (
      clk_in1   => clk_100_in,
      reset     => '0',      -- no external reset used
      locked    => locked,
      clk_25meg => pix_clk
    );

  ---------------------------------------------------------------------------
  -- ADC (runs from 100 MHz input clock)
  ---------------------------------------------------------------------------
  u_adc : entity work.top_adc
    port map (
      din          => din,
      hold         => hold,
      sel          => sel,
      clk          => clk_100_in,

      code_valid   => code_valid_s,
      code_out     => code_out_s,
      period_valid => period_valid_s,
      led_out      => led_out
    );

  ---------------------------------------------------------------------------
  -- VGA scope (capture @100 MHz, render @25 MHz)
  ---------------------------------------------------------------------------
  u_scope : entity work.vga_adc_scope_3bit
    port map (
      clk_100      => clk_100_in,
      pix_clk      => pix_clk,
      reset_btn    => rst_vga,

      code_in      => code_out_s,
      code_valid   => code_valid_s,
      period_valid => period_valid_s,

      VGA_HS       => VGA_HS,
      VGA_VS       => VGA_VS,
      VGA_R        => VGA_R,
      VGA_G        => VGA_G,
      VGA_B        => VGA_B
    );

end architecture;
