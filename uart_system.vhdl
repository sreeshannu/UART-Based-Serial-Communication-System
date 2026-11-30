
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity uart_system is
    port (
        clk           : in  std_logic;
        reset         : in  std_logic;
        start         : in  std_logic;
        data_in       : in  std_logic_vector(7 downto 0);

        tx            : out std_logic;
        rx_data       : out std_logic_vector(7 downto 0);
        rx_done       : out std_logic;
        data_match    : out std_logic;
        framing_error : out std_logic
    );
end uart_system;

architecture behavioral of uart_system is

    constant BAUD_DIV : integer := 104;

    type tx_state_type is
        (TX_IDLE, TX_START, TX_DATA, TX_STOP);

    type rx_state_type is
        (RX_IDLE, RX_START, RX_RECEIVE, RX_STOP);

    signal tx_state : tx_state_type := TX_IDLE;
    signal rx_state : rx_state_type := RX_IDLE;

    signal tx_reg : std_logic := '1';

    signal tx_shift : std_logic_vector(7 downto 0)
        := (others => '0');

    signal rx_shift : std_logic_vector(7 downto 0)
        := (others => '0');

    signal rx_data_reg : std_logic_vector(7 downto 0)
        := (others => '0');

    signal tx_count : integer range 0 to 103 := 0;
    signal rx_count : integer range 0 to 103 := 0;

    signal tx_index : integer range 0 to 7 := 0;
    signal rx_index : integer range 0 to 7 := 0;

    signal rx_done_reg : std_logic := '0';
    signal framing_error_reg : std_logic := '0';

begin

    tx <= tx_reg;
    rx_data <= rx_data_reg;
    rx_done <= rx_done_reg;
    framing_error <= framing_error_reg;

    data_match <= '1'
        when rx_data_reg = data_in
        else '0';

    -- UART TRANSMITTER

    process(clk)
    begin
        if rising_edge(clk) then

            if reset = '1' then

                tx_state <= TX_IDLE;
                tx_reg <= '1';
                tx_count <= 0;
                tx_index <= 0;
                tx_shift <= (others => '0');

            else

                case tx_state is

                    when TX_IDLE =>

                        tx_reg <= '1';
                        tx_count <= 0;

                        if start = '1' then

                            tx_shift <= data_in;
                            tx_reg <= '0';
                            tx_index <= 0;
                            tx_state <= TX_START;

                        end if;

                    when TX_START =>

                        if tx_count = BAUD_DIV - 1 then

                            tx_count <= 0;
                            tx_reg <= tx_shift(0);
                            tx_shift <= '0' & tx_shift(7 downto 1);
                            tx_state <= TX_DATA;

                        else
                            tx_count <= tx_count + 1;
                        end if;

                    when TX_DATA =>

                        if tx_count = BAUD_DIV - 1 then

                            tx_count <= 0;

                            if tx_index = 7 then

                                tx_reg <= '1';
                                tx_state <= TX_STOP;

                            else

                                tx_reg <= tx_shift(0);
                                tx_shift <=
                                    '0' & tx_shift(7 downto 1);

                                tx_index <= tx_index + 1;

                            end if;

                        else
                            tx_count <= tx_count + 1;
                        end if;

                    when TX_STOP =>

                        if tx_count = BAUD_DIV - 1 then

                            tx_count <= 0;
                            tx_reg <= '1';
                            tx_state <= TX_IDLE;

                        else
                            tx_count <= tx_count + 1;
                        end if;

                end case;

            end if;
        end if;
    end process;

    -- UART RECEIVER

    process(clk)
    begin
        if rising_edge(clk) then

            if reset = '1' then

                rx_state <= RX_IDLE;
                rx_count <= 0;
                rx_index <= 0;
                rx_shift <= (others => '0');
                rx_data_reg <= (others => '0');
                rx_done_reg <= '0';
                framing_error_reg <= '0';

            else

                rx_done_reg <= '0';

                case rx_state is

                    when RX_IDLE =>

                        rx_count <= 0;

                        if tx_reg = '0' then
                            rx_state <= RX_START;
                        end if;

                    when RX_START =>

                        if rx_count = (BAUD_DIV / 2) - 1 then

                            rx_count <= 0;

                            if tx_reg = '0' then
                                rx_state <= RX_RECEIVE;
                                rx_index <= 0;
                            else
                                rx_state <= RX_IDLE;
                            end if;

                        else
                            rx_count <= rx_count + 1;
                        end if;

                    when RX_RECEIVE =>

                        if rx_count = BAUD_DIV - 1 then

                            rx_count <= 0;
                            rx_shift(rx_index) <= tx_reg;

                            if rx_index = 7 then
                                rx_state <= RX_STOP;
                            else
                                rx_index <= rx_index + 1;
                            end if;

                        else
                            rx_count <= rx_count + 1;
                        end if;

                    when RX_STOP =>

                        if rx_count = BAUD_DIV - 1 then

                            rx_count <= 0;

                            if tx_reg = '1' then

                                rx_data_reg <= rx_shift;
                                rx_done_reg <= '1';
                                framing_error_reg <= '0';

                            else

                                framing_error_reg <= '1';

                            end if;

                            rx_state <= RX_IDLE;

                        else
                            rx_count <= rx_count + 1;
                        end if;

                end case;

            end if;
        end if;
    end process;

end behavioral;
