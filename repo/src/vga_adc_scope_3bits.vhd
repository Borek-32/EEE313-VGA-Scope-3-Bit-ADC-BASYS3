library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity vga_adc_scope_3bit is
  port (
    clk_100      : in  std_logic;
    pix_clk      : in  std_logic;
    reset_btn    : in  std_logic;

    code_in      : in  std_logic_vector(2 downto 0);
    code_valid   : in  std_logic;
    period_valid : in  std_logic;

    VGA_HS       : out std_logic;
    VGA_VS       : out std_logic;
    VGA_R        : out std_logic_vector(3 downto 0);
    VGA_G        : out std_logic_vector(3 downto 0);
    VGA_B        : out std_logic_vector(3 downto 0)
  );
end entity;

architecture rtl of vga_adc_scope_3bit is


  -- VGA 640x480 @ 60 Hz timing
  --------------------------------------------------------------------------
  constant H_VISIBLE : integer := 640;
  constant H_FP      : integer := 640 + 16;
  constant H_SYNC    : integer := 640 + 16 + 96;
  constant H_BP      : integer := 640 + 16 + 96 + 48;
  constant H_TOTAL   : integer := 800;

  constant V_VISIBLE : integer := 480;
  constant V_FP      : integer := 480 + 10;
  constant V_SYNC    : integer := 480 + 10 + 2;
  constant V_BP      : integer := 480 + 10 + 2 + 33;
  constant V_TOTAL   : integer := 525;

  signal h_count      : integer range 0 to H_TOTAL-1 := 0;
  signal v_count      : integer range 0 to V_TOTAL-1 := 0;
  signal video_active : std_logic := '0';
  signal pixel_x      : integer range 0 to H_VISIBLE-1 := 0;
  signal pixel_y      : integer range 0 to V_VISIBLE-1 := 0;

  -- Plot geometry
  --------------------------------------------------------------------------
  constant X_START  : integer := 50;
  constant X_END    : integer := 589;
  constant Y_TOP    : integer := 100;
  constant Y_BOTTOM : integer := 380;

  constant PLOT_W   : integer := (X_END - X_START + 1); -- 540
  constant STEP_Y   : integer := 40; -- 8 levels

  -- Colors (12-bit internal RGB)
  --------------------------------------------------------------------------
  constant COLOR_BG       : std_logic_vector(11 downto 0) := x"FFF";
  constant COLOR_WAVEFORM : std_logic_vector(11 downto 0) := x"000";
  constant COLOR_AXES     : std_logic_vector(11 downto 0) := x"000";

  signal rgb : std_logic_vector(11 downto 0) := COLOR_BG;

  -- Sample storage: store 3-bit codes
  --------------------------------------------------------------------------
  constant MAX_SAMPLES : integer := 256;

  type sample_array_t is array (0 to MAX_SAMPLES-1) of unsigned(2 downto 0);
  signal disp0 : sample_array_t := (others => (others => '0'));
  signal disp1 : sample_array_t := (others => (others => '0'));

  signal disp_sel_100 : std_logic := '0';  -- in clk_100 domain
  signal n_samples_100 : unsigned(8 downto 0) := to_unsigned(1, 9);


  signal disp_sel_p1, disp_sel_p2 : std_logic := '0';-- in pix_clk domain
  signal n_samples_p1, n_samples_p2 : unsigned(8 downto 0) := to_unsigned(1, 9);

  -- Sync + edge detect for code_valid/period_valid into clk_100 domain
  --------------------------------------------------------------------------
  signal cv_m, cv_s, cv_z : std_logic := '0';
  signal pv_m, pv_s, pv_z : std_logic := '0';

  signal code_pulse   : std_logic := '0';
  signal period_pulse : std_logic := '0';

  -- Capture controller in clk_100 domain
  --------------------------------------------------------------------------
  type cap_state_t is (ARMED, CAPTURING);
  signal cap_state : cap_state_t := ARMED;

  signal cap_idx    : unsigned(8 downto 0) := (others => '0');
  signal pv_count   : unsigned(1 downto 0) := (others => '0');
  signal write_sel  : std_logic := '1'; -- inactive buffer selector during capture
  signal code_m, code_s : std_logic_vector(2 downto 0) := (others => '0');

begin
  -- VGA outputs
  VGA_R <= rgb(11 downto 8);
  VGA_G <= rgb(7 downto 4);
  VGA_B <= rgb(3 downto 0);

  -- VGA timing (pix_clk)
  process(pix_clk)
  begin
    if rising_edge(pix_clk) then
      if reset_btn = '1' then
        h_count      <= 0;
        v_count      <= 0;
        VGA_HS       <= '1';
        VGA_VS       <= '1';
        video_active <= '0';
        pixel_x      <= 0;
        pixel_y      <= 0;
      else
        -- counters
        if h_count = H_TOTAL-1 then
          h_count <= 0;
          if v_count = V_TOTAL-1 then
            v_count <= 0;
          else
            v_count <= v_count + 1;
          end if;
        else
          h_count <= h_count + 1;
        end if;

        -- HSYNC
        if (h_count >= H_FP) and (h_count < H_SYNC) then
          VGA_HS <= '0';
        else
          VGA_HS <= '1';
        end if;

        -- VSYNC
        if (v_count >= V_FP) and (v_count < V_SYNC) then
          VGA_VS <= '0';
        else
          VGA_VS <= '1';
        end if;

        -- visible region
        if (h_count < H_VISIBLE) and (v_count < V_VISIBLE) then
          video_active <= '1';
          pixel_x      <= h_count;
          pixel_y      <= v_count;
        else
          video_active <= '0';
        end if;
      end if;
    end if;
  end process;

  -- Sync display select + sample count
  process(pix_clk) --in pix_clk domain
  begin
    if rising_edge(pix_clk) then
      if reset_btn = '1' then
        disp_sel_p1  <= '0';
        disp_sel_p2  <= '0';
        n_samples_p1 <= to_unsigned(1, 9);
        n_samples_p2 <= to_unsigned(1, 9);
      else
        disp_sel_p1  <= disp_sel_100;
        disp_sel_p2  <= disp_sel_p1;
        n_samples_p1 <= n_samples_100;
        n_samples_p2 <= n_samples_p1;
      end if;
    end if;
  end process;

  -- Sync + edge detect code_valid / period_valid into clk_100
  process(clk_100)
  begin
    if rising_edge(clk_100) then
      if reset_btn = '1' then
        cv_m <= '0'; cv_s <= '0'; cv_z <= '0';
        pv_m <= '0'; pv_s <= '0'; pv_z <= '0';
      else
        cv_m <= code_valid;
        cv_s <= cv_m;
        cv_z <= cv_s;

        pv_m <= period_valid;
        pv_s <= pv_m;
        pv_z <= pv_s;
      end if;
    end if;
  end process;

  code_pulse   <= cv_s and not cv_z;
  period_pulse <= pv_s and not pv_z;

  -- Capture controller (clk_100)
process(clk_100)
  variable code_u         : unsigned(2 downto 0);
  variable next_write_sel : std_logic;
  variable cap_idx_next   : unsigned(cap_idx'range);
begin
  if rising_edge(clk_100) then
    if reset_btn = '1' then
      cap_state     <= ARMED;
      cap_idx       <= (others => '0');
      pv_count      <= (others => '0');
      disp_sel_100  <= '0';
      n_samples_100 <= to_unsigned(1, n_samples_100'length);
      write_sel     <= '1';
    else
      code_u := unsigned(code_s);
      next_write_sel := write_sel;
      cap_idx_next := cap_idx;

      case cap_state is

        when ARMED =>
          if period_pulse = '1' then
            cap_state <= CAPTURING;
            pv_count  <= (others => '0');

            next_write_sel := not disp_sel_100;
            write_sel      <= next_write_sel;

            cap_idx_next := (others => '0');

            if code_pulse = '1' then
              if next_write_sel = '0' then
                disp0(0) <= code_u;
              else
                disp1(0) <= code_u;
              end if;
              cap_idx_next := to_unsigned(1, cap_idx_next'length);
            end if;
          end if;

        when CAPTURING =>
          -- sample write
          if code_pulse = '1' then
            if cap_idx_next < to_unsigned(MAX_SAMPLES, cap_idx_next'length) then
              if write_sel = '0' then
                disp0(to_integer(cap_idx_next)) <= code_u;
              else
                disp1(to_integer(cap_idx_next)) <= code_u;
              end if;
              cap_idx_next := cap_idx_next + 1;
            end if;
          end if;

          -- period counting (2 periods)
          if period_pulse = '1' then
            if pv_count = to_unsigned(1, pv_count'length) then
              cap_state <= ARMED;

              if cap_idx_next = to_unsigned(0, cap_idx_next'length) then
                n_samples_100 <= to_unsigned(1, n_samples_100'length);
              else
                n_samples_100 <= cap_idx_next;
              end if;

              disp_sel_100 <= write_sel;
              pv_count     <= (others => '0');
            else
              pv_count <= pv_count + 1;
            end if;
          end if;

          -- overflow stop
          if cap_idx_next >= to_unsigned(MAX_SAMPLES, cap_idx_next'length) then
            cap_state     <= ARMED;
            n_samples_100 <= to_unsigned(MAX_SAMPLES, n_samples_100'length);
            disp_sel_100  <= write_sel;
            pv_count      <= (others => '0');
          end if;

      end case;

      cap_idx <= cap_idx_next;
    end if;
  end if;
end process;

	-- troubleshooting for metastablity
process(clk_100)
begin
  if rising_edge(clk_100) then
    if reset_btn = '1' then
      code_m <= (others => '0');
      code_s <= (others => '0');
    else
      code_m <= code_in;
      code_s <= code_m;
    end if;
  end if;
end process;

  -- Renderer (pix_clk): axes + stretched 2-period waveform
  process(pix_clk)
    variable xi, yi   : integer;
    variable code_x   : unsigned(2 downto 0);
    variable level_y  : integer;
    variable idx      : integer;
    variable ns       : integer;
    variable plot_wm1 : integer;
  begin
    if rising_edge(pix_clk) then
      if reset_btn = '1' then
        rgb <= COLOR_BG;
      else
        rgb <= (others => '0'); -- blank outside active

        if video_active = '1' then
          rgb <= COLOR_BG;

          xi := pixel_x;
          yi := pixel_y;

          -- axes
          if (yi = Y_BOTTOM) and (xi >= X_START-10) and (xi <= X_END+10) then
            rgb <= COLOR_AXES;
          end if;

          if (xi = X_START) and (yi >= Y_TOP-10) and (yi <= Y_BOTTOM) then
            rgb <= COLOR_AXES;
          end if;

          -- waveform inside plot box
          if (xi >= X_START) and (xi <= X_END) and (yi >= Y_TOP) and (yi <= Y_BOTTOM) then

			ns := to_integer(n_samples_p2);
			if ns < 1 then
				ns := 1;
			end if;
			if ns > MAX_SAMPLES then
				ns := MAX_SAMPLES;
			end if;

            plot_wm1 := (PLOT_W - 1);

            -- map x -> sample index (stretched)
            if ns = 1 then
              idx := 0;
            else
              idx := ((xi - X_START) * (ns - 1)) / plot_wm1;
              if idx < 0 then idx := 0; end if;
              if idx > (ns - 1) then idx := (ns - 1); end if;
            end if;

            -- fetch sample from active display buffer
            if disp_sel_p2 = '0' then
              code_x := disp0(idx);
            else
              code_x := disp1(idx);
            end if;

            -- code 0..7 -> y level (0 bottom, 7 top)
            level_y := Y_BOTTOM - (to_integer(code_x) * STEP_Y);

            -- draw 3px thick horizontal segment
            if (yi >= level_y-1) and (yi <= level_y+1) then
              rgb <= COLOR_WAVEFORM;
            end if;

          end if;
        end if;
      end if;
    end if;
  end process;


end architecture;