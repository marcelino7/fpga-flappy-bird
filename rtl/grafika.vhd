library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity grafika is
 port (
   clk  : in std_logic;
   x, y : in unsigned(11 downto 0); -- trenutne koordinate piksla
   x1, y1 : in unsigned(11 downto 0); -- pozicija ptice
   lives : in unsigned(1 downto 0);   -- stevilo preostalih zivljenj (0..3)
   gameover : in std_logic;           -- '1' = igre je konec
   trk : out std_logic;               -- signal trka
   rgb  : out unsigned(5 downto 0)    -- barva piksla (R1R0 G1G0 B1B0 - 2 bita/kanal)
 );
end grafika;

architecture RTL of grafika is

----------------------------------------------------------------------------------
-- POMEMBNO O BITNIH SLICICAH (razlaga - prebri, preden dodajas nove slicice!):
--
-- Slicice spodaj so tipa std_logic_vector(0 TO N-1)  (NARASCAJOC obseg "to", ne "downto").
-- Zakaj: ce bi uporabili unsigned(N-1 DOWNTO 0), potem prvi znak v nizu ("0","1"...)
-- pristane na NAJVISJEM indeksu (MSB), zadnji znak pa na indeksu 0. Ker mi vedno
-- beremo z "adr <= vrstica*sirina + stolpec" (naraven vrstni red od zgoraj-levo),
-- bi to pomenilo, da adr=0 prebere ZADNJI znak niza (spodaj-desno) - slika bi bila
-- zasukana za 180 stopinj! To se je zgodilo pri srckih.
--
-- Z "to" (0 to N-1) pa PRVI znak niza pristane na indeksu 0 - natanko to, kar
-- "adr <= vrstica*sirina+stolpec" pricakuje. Ce dodajas novo slicico, uporabi
-- ISTO konvencijo: std_logic_vector(0 to (visina*sirina)-1).
----------------------------------------------------------------------------------

-- ptica (krog 32x32)
-- POZOR: ta slicica je bila avtorsko narisana za STARO (unsigned downto)
-- konvencijo, ki je sliko avtomatsko obrnila za 180 stopinj. Zdaj, ko
-- pravilno uporabljamo "to" konvencijo (glej razlago zgoraj), je zato
-- TA KONKRETNA slicica (samo ta, srce je bilo narisano pravilno) obrnjena
-- rocno v podatkih spodaj - ne s spreminjanjem nacina naslavljanja.
constant ptica: std_logic_vector(0 to (32*32)-1) := ( 
"00000000000000000000000000000000" &
"00000000000000000000000000000000" &
"00000000000000000000000000000000" &
"11100000000000000000000000000000" &
"11111110000000000000000000000000" &
"11111111110000000000000000000000" &
"11111111111110000000000000000000" &
"01111111111111000000000000000000" &
"00111111111111111111111000000000" &
"00011111111111111111111110000000" &
"00011111111111111111111111100000" &
"00000111111111111111110001111000" &
"00000111111111111111100000111000" &
"00000111111111111111110001111100" &
"00001111111111111111111111111100" &
"00001111111111111111111111111100" &
"01111111111111111111111111111100" &
"01111111111111111111111111111100" &
"01111111111111111111111111111100" &
"01111111111111111111111111111110" &
"01111111111111111111111111111111" &
"00000111111111111111111000000000" &
"00000111111111111111111000000000" &
"00000011111111111111111111111111" &
"00000011111111111111111111111110" &
"00000001111111111111111111111000" &
"00000000111111111111111111000000" &
"00000000011111111111111100000000" &
"00000000000011111111110000000000" &
"00000000000000000000000000000000" &
"00000000000000000000000000000000" &
"00000000000000000000000000000000" );

-- srce (16x16), za prikaz zivljenj v levem zgornjem kotu
constant srce: std_logic_vector(0 to (16*16)-1) := (
"0000000000000000" &
"0011000001100000" &
"0111100011110000" &
"1111110111111000" &
"1111111111111100" &
"1111111111111100" &
"0111111111111000" &
"0111111111111000" &
"0011111111110000" &
"0011111111110000" &
"0001111111100000" &
"0001111111100000" &
"0000111111000000" &
"0000011110000000" &
"0000001100000000" &
"0000000000000000" );

-- drevo: dve maski (krosnja=zelena, deblo=rjavo), 16x28, ozadje - staticno drevo
-- POZOR: 32 vrstic (ne 28) - namenoma podaljsano s praznimi vrsticami, da se
-- STEVILO VRSTIC natanko ujema z obsegom 5-bitnega naslova tys(4 downto 0),
-- ki gre od 0 do 31. Ce bi pustili 28 vrstic, bi "to_integer(tadr)" za
-- tys=28..31 kazal IZVEN meja polja (index out of range) - Quartus bi to
-- zavrnil ze v fazi Analysis & Synthesis. Splosno pravilo: stevilo vrstic/
-- stolpcev slicice naj bo vedno tocno 2^(stevilo naslovnih bitov).
constant drevo_krosnja: std_logic_vector(0 to (16*32)-1) := (
"0000000100000000" &
"0000000100000000" &
"0000001110000000" &
"0000001110000000" &
"0000001110000000" &
"0000011111000000" &
"0000011111000000" &
"0000011111000000" &
"0000111111100000" &
"0000111111100000" &
"0000111111100000" &
"0001111111110000" &
"0001111111110000" &
"0001111111110000" &
"0011111111111000" &
"0011111111111000" &
"0011111111111000" &
"0111111111111100" &
"0111111111111100" &
"0111111111111100" &
"1111110000111110" &
"1111110000111110" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" );

constant drevo_deblo: std_logic_vector(0 to (16*32)-1) := (
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000001111000000" &
"0000001111000000" &
"0000001111000000" &
"0000001111000000" &
"0000001111000000" &
"0000001111000000" &
"0000001111000000" &
"0000001111000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" &
"0000000000000000" );

constant OBLAK: std_logic_vector(0 to (32*16)-1) := (
"00000000000000000000000000000000" &
  "00000011110011111100001110000000" &
  "00000011111111111111111111111100" &
  "00000111111111111111111111111000" &
  "00111111111111111111111111111000" &
  "00111111111111111111111111100000" &
  "01111111111111111111111111100000" &
  "01111111111111111111111111111000" &
  "00001111111111111111111111111000" &
  "00111111111111111111111111100000" &
  "00111111111111111111111111111000" &
  "00000001111111111111111111111000" &
  "00001111111111111111111111110000" &
  "00000011110011111000110000000000" &
  "00000000000000000000000000000000" &
  "00000000000000000000000000000000"
);
constant sonce: std_logic_vector(0 to (32*32)-1) := (

"00000000000000000000000000000000" &
"00000000010000001000000100000000" &
"00000000001000001000001000000000" &
"00000000000100001000010000000000" &
"00000000000010001000100000000000" &
"00000000000001111111000000000000" &
"00000000000011111111100000000000" &
"00000000000111111111110000000000" &
"00000000001111111111111000000000" &
"00000000011111111111111100000000" &
"00000000111111111111111110000000" &
"00000000111111111111111110000000" &
"00010000111111111111111110001000" &
"00111111111111111111111111111100" &
"00010000111111111111111110001000" &
"00000000111111111111111110000000" &
"11111111111111111111111111111111" &
"00000000111111111111111110000000" &
"00010000111111111111111110001000" &
"00111111111111111111111111111100" &
"00010000111111111111111110001000" &
"00000000111111111111111110000000" &
"00000000111111111111111110000000" &
"00000000011111111111111100000000" &
"00000000001111111111111000000000" &
"00000000000111111111110000000000" &
"00000000000011111111100000000000" &
"00000000000001111111000000000000" &
"00000000000010001000100000000000" &
"00000000000100001000010000000000" &
"00000000001000001000001000000000" &
"00000000010000001000000100000000"
);

-----------------------------------------------------------------
-- Majhna 5x7 pisava za napis "YOU LOST" ob koncu igre. Vsak znak
-- je 5 stolpcev x 7 vrstic = 35 bitov, ista "0 to N-1" konvencija
-- kot ostale slicice (prvi znak niza = zgoraj-levo).
-----------------------------------------------------------------
constant GLYPH_Y  : std_logic_vector(0 to 34) := "10001100010101000100001000010000100";
constant GLYPH_O  : std_logic_vector(0 to 34) := "01110100011000110001100011000101110";
constant GLYPH_U  : std_logic_vector(0 to 34) := "10001100011000110001100011000101110";
constant GLYPH_SP : std_logic_vector(0 to 34) := "00000000000000000000000000000000000";
constant GLYPH_L  : std_logic_vector(0 to 34) := "10000100001000010000100001000011111";
constant GLYPH_S  : std_logic_vector(0 to 34) := "01111100001000001110000010000111110";
constant GLYPH_T  : std_logic_vector(0 to 34) := "11111001000010000100001000010000100";

-- "polje polj" - 8 znakov "YOU LOST", vsak kaze na svojo 5x7 pisavo
type glyph_arr_t is array(0 to 7) of std_logic_vector(0 to 34);
constant TEXT_GLYPHS : glyph_arr_t := (
  GLYPH_Y, GLYPH_O, GLYPH_U, GLYPH_SP, GLYPH_L, GLYPH_O, GLYPH_S, GLYPH_T
);

-----------------------------------------------------------------
-- Stevke 0-9 (ista 5x7 pisava) - za prikaz stevila uspesno precканih
-- cevi ob koncu igre.
-----------------------------------------------------------------
constant GLYPH_D0 : std_logic_vector(0 to 34) := "01110100011001110101110011000101110";
constant GLYPH_D1 : std_logic_vector(0 to 34) := "00100011000010000100001000010001110";
constant GLYPH_D2 : std_logic_vector(0 to 34) := "01110100010000100010001000100011111";
constant GLYPH_D3 : std_logic_vector(0 to 34) := "11111000100010000010000011000101110";
constant GLYPH_D4 : std_logic_vector(0 to 34) := "00010001100101010010111110001000010";
constant GLYPH_D5 : std_logic_vector(0 to 34) := "11111100001111000001000011000101110";
constant GLYPH_D6 : std_logic_vector(0 to 34) := "00110010001000011110100011000101110";
constant GLYPH_D7 : std_logic_vector(0 to 34) := "11111000010001000100010000100001000";
constant GLYPH_D8 : std_logic_vector(0 to 34) := "01110100011000101110100011000101110";
constant GLYPH_D9 : std_logic_vector(0 to 34) := "01110100011000101111000010001001100";
type digit_arr_t is array(0 to 9) of std_logic_vector(0 to 34);
constant DIGIT_GLYPHS : digit_arr_t := (
  GLYPH_D0, GLYPH_D1, GLYPH_D2, GLYPH_D3, GLYPH_D4,
  GLYPH_D5, GLYPH_D6, GLYPH_D7, GLYPH_D8, GLYPH_D9
);

----------------------------------------------------------------------------------
-- barvna paleta (rgb je 6-bitni: R1R0 G1G0 B1B0, torej samo 4 nivoje na kanal / 64 barv)
----------------------------------------------------------------------------------
constant COL_SKY         : unsigned(5 downto 0) := "011111"; -- svetlo modro nebo
constant COL_GRASS_LIGHT  : unsigned(5 downto 0) := "011100"; -- svetlejsa trata (rob)
constant COL_GRASS_DARK   : unsigned(5 downto 0) := "001000"; -- temnejsa trata
constant COL_DIRT         : unsigned(5 downto 0) := "100100"; -- zemlja pod travo
constant COL_TREE_LEAF    : unsigned(5 downto 0) := "001000"; -- krosnja
constant COL_TREE_TRUNK   : unsigned(5 downto 0) := "100000"; -- deblo (rjavo)
constant COL_PIPE_HI      : unsigned(5 downto 0) := "011100"; -- cev - svetla stran (odsev)
constant COL_PIPE_MID     : unsigned(5 downto 0) := "001000"; -- cev - osnovna barva
constant COL_PIPE_DARK    : unsigned(5 downto 0) := "000100"; -- cev - senca (rob)
constant COL_PIPE_CAP     : unsigned(5 downto 0) := "101100"; -- cev - rob ob odprtini
constant COL_BIRD         : unsigned(5 downto 0) := "111100"; -- ptica (rumena)
constant COL_HEART        : unsigned(5 downto 0) := "110000"; -- zivo srce (rdece)
constant COL_HEART_LOST   : unsigned(5 downto 0) := "001010"; -- izgubljeno srce (temno)
constant COL_GAMEOVER     : unsigned(5 downto 0) := "100000"; -- zatemnjeno nebo ob koncu igre
constant COL_CLOUD		  : unsigned(5 downto 0) := "111111"; -- bel oblak
constant COL_SUN         : unsigned(5 downto 0) := "111100"; -- sonce(rumena)

constant GRASS_TOP : integer := 585; -- kjer se zacne trata (spodaj na zaslonu)
constant GRASS_BLADE : integer := 6; -- visina "trave" preden pride "zemlja"

 signal adr : unsigned(9 downto 0);
 signal data : std_logic;
 signal xt, yt: unsigned(11 downto 0);
 signal obj, obj1, obj2, obj3: std_logic;
 signal d: unsigned (23 downto 0);
 signal trkn : std_logic;

 -----------------------------------------------------------------
 -- CEVI: vsaka ima svoj register za vodoravno lego (px1,px2), ki se
 -- vsak takt zmanjsa za PIPE_SPEED - to je gladek, enakomeren "trak".
 -- Ko cev odide cez levi rob (<=PIPE_SPEED), se ponastavi natanko
 -- PIPE_GAPX pikslov ZA drugo cevjo - s tem je razmik med cevmi
 -- VEDNO enak, ne glede na to, kako dolgo igra ze tece.
 -----------------------------------------------------------------
 constant PIPE_W     : integer := 60;  -- sirina cevi
 constant PIPE_SPEED_BASE : integer := 2;   -- zacetna hitrost
 constant PIPE_GAPX  : integer := 400; -- vodoravni razmik med cevmi
 signal px1 : unsigned(11 downto 0) := to_unsigned(800,12);
 signal px2 : unsigned(11 downto 0) := to_unsigned(1200,12);
 signal xrel1, xrel2 : unsigned(11 downto 0);
 signal pipe_speed : integer range 2 to 8 := 2;           -- narasca s score
 signal move_period : integer range 200000 to 1000000 := 1000000;

 -- NAKLJUCNE ODPRTINE CEVI (LFSR)
 signal lfsr : unsigned(15 downto 0) := x"ACE1";
 constant GAP_HEIGHT_BASE : integer := 180;
 constant GAP_HEIGHT_MIN  : integer := 110; -- najtezja odprtina
 constant GAP_MIN    : integer := 60;
 constant GAP_STEP   : integer := 40; -- 8 moznih leg: 60,100,...,340
 signal gap_height : integer range 110 to 180 := 180;
 signal gap1_top, gap1_bottom : unsigned(11 downto 0) := to_unsigned(180,12);
 signal gap2_top, gap2_bottom : unsigned(11 downto 0) := to_unsigned(260,12);

 -----------------------------------------------------------------
 -- STETJE PRECKANIH CEVI: ko leva stranica cevi (px1/px2) prehiti
 -- desni rob ptice (BIRD_X+BIRD_W), je ptica cev uspesno preckala -
 -- score+1. "scored1"/"scored2" preprecita, da bi eno samo cev
 -- pomotoma prestli veckrat (dokler ostaja pred pticine, dokler ni
 -- znova daleC na desni), "score" pa se ponastavi na 0 ob vsakem
 -- novem zacetku igre (padajoca fronta gameover: 1 -> 0).
 -----------------------------------------------------------------
 constant BIRD_X    : integer := 150; -- mora ustrezati BIRD_X v igra.asm
 constant BIRD_W    : integer := 32;
 constant SCORE_X   : integer := BIRD_X + BIRD_W;
 signal score        : integer range 0 to 99 := 0;
 signal scored1, scored2 : std_logic := '0';
 signal gameover_prev : std_logic := '0';
 signal score_tens, score_units : integer range 0 to 9;

 -- srcki (life indikator)
 signal hadr0, hadr1, hadr2 : unsigned(7 downto 0);
 signal hx0, hx1, hx2, hy : unsigned(11 downto 0);
 signal h0on, h1on, h2on : std_logic;

 -- drevesa (dve staticni drevesi v ozadju, ne premikata se)
 constant TX0 : integer := 40;
 constant TX1 : integer := 620;
 constant TREE_Y0 : integer := GRASS_TOP - 28;
 signal tx0s, tx1s, tys : unsigned(11 downto 0);
 signal tadr0, tadr1 : unsigned(8 downto 0);
 signal t0leaf, t0trunk, t1leaf, t1trunk : std_logic;
 -- oblaki (dva statična oblaka 32x16)
signal cx0, cy0, cx1, cy1, cxs0, cys0, cxs1, cys1 : unsigned(11 downto 0);  -- lokalne koordinate
signal cadr0, cadr1 : unsigned(8 downto 0);-- 9 bitov, 0..511
signal cloud0_on, cloud1_on : std_logic;
-- statični oblaki: levi in desni
constant OBLAK_X0 : unsigned(11 downto 0) := to_unsigned(100, 12);
constant OBLAK_Y0 : unsigned(11 downto 0) := to_unsigned(80, 12);

constant OBLAK_X1 : unsigned(11 downto 0) := to_unsigned(500, 12);
constant OBLAK_Y1 : unsigned(11 downto 0) := to_unsigned(60, 12);
 -- ptica: adr se racuna spodaj kot stalno (concurrent) prirejanje iz xt/yt,
 -- NE znotraj procesa - glej "adr <= yt(4 downto 0) & xt(4 downto 0);"
-- sonce
signal adr_sonce : unsigned(9 downto 0);
signal sonce_x, sonce_y, sys0, sxs0 : unsigned(11 downto 0);
signal sonce_on : std_logic;

constant sonce_X0 : unsigned(11 downto 0) := to_unsigned(600, 12);
constant sonce_Y0 : unsigned(11 downto 0) := to_unsigned(80, 12);

-----------------------------------------------------------------
-- "YOU LOST" napis (namesto celega rdecega zaslona)
-----------------------------------------------------------------
constant TXT_ZOOM  : integer := 4;                 -- povecava (5x7 -> 20x28 px na znak)
constant TXT_CHW   : integer := 5*TXT_ZOOM;         -- sirina znaka (20)
constant TXT_CHH   : integer := 7*TXT_ZOOM;         -- visina znaka (28)
constant TXT_GAP   : integer := 1*TXT_ZOOM;         -- razmik med znaki (4)
constant TXT_CELL  : integer := TXT_CHW + TXT_GAP;  -- 24 px na celico
constant TXT_NCHAR : integer := 8;                  -- "Y O U _ L O S T"
constant TXT_W      : integer := TXT_NCHAR*TXT_CELL - TXT_GAP; -- 188
constant TXT_X0     : integer := 400 - TXT_W/2;     -- vodoravno centrirano
constant TXT_Y0     : integer := 260;               -- navpicna lega
constant TXT_BOX_MARGIN : integer := 14;            -- rob temne podloge za citljivost

signal txt_x, txt_y   : unsigned(11 downto 0);
signal txt_localx     : unsigned(11 downto 0);
signal txt_char_idx   : integer range 0 to 7;
signal txt_col        : integer range 0 to 4;
signal txt_row        : integer range 0 to 6;
signal txt_glyph_bit  : std_logic;
signal txt_on         : std_logic;
signal box_x, box_y   : unsigned(11 downto 0);
signal box_on         : std_logic;

-----------------------------------------------------------------
-- prikaz rezultata (dve stevki), pod "YOU LOST" napisom
-----------------------------------------------------------------
constant SCR_NCHAR : integer := 2;
constant SCR_W     : integer := SCR_NCHAR*TXT_CELL - TXT_GAP; -- 44
constant SCR_X0    : integer := 400 - SCR_W/2;
constant SCR_Y0    : integer := TXT_Y0 + TXT_CHH + 16; -- malo pod napisom

signal scr_x, scr_y    : unsigned(11 downto 0);
signal scr_localx      : unsigned(11 downto 0);
signal scr_digit_idx   : integer range 0 to 1;
signal scr_col         : integer range 0 to 4;
signal scr_row         : integer range 0 to 6;
signal scr_glyph_bit   : std_logic;
signal scr_on          : std_logic;
signal scr_digit_val   : integer range 0 to 9;

-----------------------------------------------------------------
-- REZULTAT ZGORAJ DESNO (vedno viden med igro)
-----------------------------------------------------------------
constant HUD_ZOOM  : integer := 3;                 -- malo manjsi od YOU LOST
constant HUD_CHW   : integer := 5*HUD_ZOOM;         -- 15
constant HUD_CHH   : integer := 7*HUD_ZOOM;         -- 21
constant HUD_GAP   : integer := 1*HUD_ZOOM;         -- 3
constant HUD_CELL  : integer := HUD_CHW + HUD_GAP;  -- 18
constant HUD_W     : integer := 2*HUD_CELL - HUD_GAP; -- 33
constant HUD_X0    : integer := 800 - HUD_W - 20;   -- desni rob z robom 20px
constant HUD_Y0    : integer := 18;

signal hud_x, hud_y    : unsigned(11 downto 0);
signal hud_localx      : unsigned(11 downto 0);
signal hud_digit_idx   : integer range 0 to 1;
signal hud_col         : integer range 0 to 4;
signal hud_row         : integer range 0 to 6;
signal hud_glyph_bit   : std_logic;
signal hud_on          : std_logic;
signal hud_digit_val   : integer range 0 to 9;

begin

p: process(clk)
begin
if rising_edge(clk) then

	-- LFSR se vrti VSAK urin takt
	lfsr <= lfsr(14 downto 0) & (lfsr(15) xor lfsr(13) xor lfsr(12) xor lfsr(10));

	-- padajoca fronta gameover = nova igra -> reset score + tezavnost
	gameover_prev <= gameover;

	if gameover_prev = '1' and gameover = '0' then
		score <= 0;
		scored1 <= '0';
		scored2 <= '0';
		pipe_speed <= PIPE_SPEED_BASE;
		gap_height <= GAP_HEIGHT_BASE;
		move_period <= 1000000;

	elsif gameover = '1' then
		-- med gameover cevi mirujejo
		null;

	elsif d >= move_period then
		d <= (others=>'0');

		-- tezavnost: vsakih ~5 tock hitreje + manjsa odprtina
		if score >= 40 then
			pipe_speed <= 6;
			gap_height <= GAP_HEIGHT_MIN;
			move_period <= 400000;
		elsif score >= 25 then
			pipe_speed <= 5;
			gap_height <= 130;
			move_period <= 550000;
		elsif score >= 15 then
			pipe_speed <= 4;
			gap_height <= 145;
			move_period <= 700000;
		elsif score >= 8 then
			pipe_speed <= 3;
			gap_height <= 160;
			move_period <= 850000;
		else
			pipe_speed <= PIPE_SPEED_BASE;
			gap_height <= GAP_HEIGHT_BASE;
			move_period <= 1000000;
		end if;

		-- cev 1
		if px1 <= pipe_speed then
			px1 <= px2 + PIPE_GAPX;
			gap1_top <= to_unsigned(GAP_MIN + to_integer(lfsr(2 downto 0))*GAP_STEP, 12);
			scored1 <= '0';
		else
			px1 <= px1 - pipe_speed;
			if px1 < SCORE_X and scored1 = '0' then
				scored1 <= '1';
				if score < 99 then
					score <= score + 1;
				end if;
			end if;
		end if;

		-- cev 2
		if px2 <= pipe_speed then
			px2 <= px1 + PIPE_GAPX;
			gap2_top <= to_unsigned(GAP_MIN + to_integer(lfsr(9 downto 7))*GAP_STEP, 12);
			scored2 <= '0';
		else
			px2 <= px2 - pipe_speed;
			if px2 < SCORE_X and scored2 = '0' then
				scored2 <= '1';
				if score < 99 then
					score <= score + 1;
				end if;
			end if;
		end if;

	else
		d <= d + 1;
	end if;
end if;
end process;

 score_tens  <= score / 10;
 score_units <= score mod 10;

 gap1_bottom <= gap1_top + gap_height;
 gap2_bottom <= gap2_top + gap_height;
 

 xt <= x-x1;
 yt <= y-y1;
 adr <= yt(4 downto 0) & xt(4 downto 0);
 
 xrel1 <= x - px1;  -- ce x<px1, unsigned "podteka" na veliko vrednost => varno, ni vidno
 xrel2 <= x - px2;

 -- Risanje cevi (po pikslih)
 obj  <= '1' when (xrel1 < PIPE_W and y <  gap1_top)    else '0';
 obj1 <= '1' when (xrel1 < PIPE_W and y >= gap1_bottom) else '0';
 obj2 <= '1' when (xrel2 < PIPE_W and y <  gap2_top)    else '0';
 obj3 <= '1' when (xrel2 < PIPE_W and y >= gap2_bottom) else '0';

 -----------------------------------------------------------------
 -- TRK: AABB (okvir ptice x okvir cevi), neodvisno od VGA skeniranja.
 -- Ptica: [x1, x1+32) × [y1, y1+32)
 -- Cev:   [px, px+PIPE_W) × zgornji/spodnji del
 -- Tako se zazna tudi lahek dotik roba.
 -----------------------------------------------------------------
 -- AABB trk: vsak frame veljaven, tudi pri lahkem dotiku roba
 trkn <= '1' when
   (
     -- cev 1 zgoraj: vodoravni prekriv + ptica seze v [0, gap1_top)
     (x1 < px1 + PIPE_W and px1 < x1 + BIRD_W and y1 < gap1_top)
     or
     -- cev 1 spodaj: vodoravni prekriv + ptica seze v [gap1_bottom, ...)
     (x1 < px1 + PIPE_W and px1 < x1 + BIRD_W and (y1 + BIRD_W) > gap1_bottom)
     or
     -- cev 2 zgoraj
     (x1 < px2 + PIPE_W and px2 < x1 + BIRD_W and y1 < gap2_top)
     or
     -- cev 2 spodaj
     (x1 < px2 + PIPE_W and px2 < x1 + BIRD_W and (y1 + BIRD_W) > gap2_bottom)
   )
 else '0';
 trk <= trkn;

 -----------------------------------------------------------------
 -- srcki v levem zgornjem kotu zaslona (fiksna pozicija)
 -----------------------------------------------------------------
 hx0 <= x - 20;
 hx1 <= x - 44;
 hx2 <= x - 68;
 hy  <= y - 20;

 hadr0 <= hy(3 downto 0) & hx0(3 downto 0);
 hadr1 <= hy(3 downto 0) & hx1(3 downto 0);
 hadr2 <= hy(3 downto 0) & hx2(3 downto 0);

 h0on <= '1' when (hx0<16 and hy<16 and srce(to_integer(hadr0))='1') else '0';
 h1on <= '1' when (hx1<16 and hy<16 and srce(to_integer(hadr1))='1') else '0';
 h2on <= '1' when (hx2<16 and hy<16 and srce(to_integer(hadr2))='1') else '0';

 -----------------------------------------------------------------
 -- drevesa (staticna, v ozadju)
 -----------------------------------------------------------------
 tx0s <= x - TX0;
 tx1s <= x - TX1;
 tys  <= y - TREE_Y0;
 tadr0 <= tys(4 downto 0) & tx0s(3 downto 0);
 tadr1 <= tys(4 downto 0) & tx1s(3 downto 0);

 t0leaf  <= '1' when (tx0s<16 and tys<32 and drevo_krosnja(to_integer(tadr0))='1') else '0';
 t0trunk <= '1' when (tx0s<16 and tys<32 and drevo_deblo(to_integer(tadr0))='1')   else '0';
 t1leaf  <= '1' when (tx1s<16 and tys<32 and drevo_krosnja(to_integer(tadr1))='1') else '0';
 t1trunk <= '1' when (tx1s<16 and tys<32 and drevo_deblo(to_integer(tadr1))='1')   else '0';

  -----------------------------------------------------------------
-- oblaki (dva statična oblaka v ozadju)
-----------------------------------------------------------------
cx0 <= x - OBLAK_X0;
cy0 <= y - OBLAK_Y0;
cx1 <= x - OBLAK_X1;
cy1 <= y - OBLAK_Y1;

cxs0 <= shift_right(cx0,1);
cys0 <= shift_right(cy0,1);

cxs1 <= shift_right(cx1,1);
cys1 <= shift_right(cy1,1);

-- 32x16: 5 bitov za x (0..31), 4 za y (0..15), skupaj 9 bitov naslova
cadr0 <= cys0(3 downto 0) & cxs0(4 downto 0);
cadr1 <= cys1(3 downto 0) & cxs1(4 downto 0);

cloud0_on <= '1' when (cx0 < 64 and cy0 < 32 and OBLAK(to_integer(cadr0)) = '1') else '0';
cloud1_on <= '1' when (cx1 < 64 and cy1 < 32 and OBLAK(to_integer(cadr1)) = '1') else '0';

--sonce
sonce_x <= x - sonce_X0;
sonce_y <= y - sonce_Y0;

sxs0 <= shift_right(sonce_x,1);
sys0 <= shift_right(sonce_y,1);

adr_sonce <= sys0(4 downto 0) & sxs0(4 downto 0);
sonce_on <= '1' when (sonce_x < 64 and sonce_y < 64 and sonce(to_integer(adr_sonce)) = '1') else '0';

-----------------------------------------------------------------
-- "YOU LOST": dolocimo v katero celico (0..7) trenutna tocka pade,
-- in lokalno x znotraj te celice. Ker je znakov malo (8), namesto
-- deljenja uporabimo eksplicitno primerjavo obmocij - preprosto in
-- ucinkovito za strojno opremo.
-----------------------------------------------------------------
txt_x <= x - TXT_X0;
txt_y <= y - TXT_Y0;

process(txt_x)
begin
  if    txt_x < 1*TXT_CELL-TXT_GAP                      then txt_char_idx<=0; txt_localx<=txt_x;
  elsif txt_x>=1*TXT_CELL and txt_x<2*TXT_CELL-TXT_GAP   then txt_char_idx<=1; txt_localx<=txt_x-1*TXT_CELL;
  elsif txt_x>=2*TXT_CELL and txt_x<3*TXT_CELL-TXT_GAP   then txt_char_idx<=2; txt_localx<=txt_x-2*TXT_CELL;
  elsif txt_x>=3*TXT_CELL and txt_x<4*TXT_CELL-TXT_GAP   then txt_char_idx<=3; txt_localx<=txt_x-3*TXT_CELL;
  elsif txt_x>=4*TXT_CELL and txt_x<5*TXT_CELL-TXT_GAP   then txt_char_idx<=4; txt_localx<=txt_x-4*TXT_CELL;
  elsif txt_x>=5*TXT_CELL and txt_x<6*TXT_CELL-TXT_GAP   then txt_char_idx<=5; txt_localx<=txt_x-5*TXT_CELL;
  elsif txt_x>=6*TXT_CELL and txt_x<7*TXT_CELL-TXT_GAP   then txt_char_idx<=6; txt_localx<=txt_x-6*TXT_CELL;
  elsif txt_x>=7*TXT_CELL and txt_x<8*TXT_CELL-TXT_GAP   then txt_char_idx<=7; txt_localx<=txt_x-7*TXT_CELL;
  else  txt_char_idx<=0; txt_localx<=to_unsigned(999,12); -- izven napisa - localx namerno prevelik
  end if;
end process;

-- TXT_ZOOM=4=2^2, zato je deljenje z 4 samo premik za 2 bita (poceni v strojni opremi).
-- Obseg je EKSPLICITNO omejen (privzeto 0), da je "txt_row*5+txt_col" spodaj
-- staticno dokazano znotraj mej polja TEXT_GLYPHS (0..34) - brez tega bi
-- Quartus lahko zavrnil indeksiranje ze v fazi analize.
txt_col <= to_integer(txt_localx(4 downto 2)) when txt_localx < TXT_CHW else 0;
txt_row <= to_integer(txt_y(4 downto 2))      when txt_y < TXT_CHH      else 0;

txt_glyph_bit <= TEXT_GLYPHS(txt_char_idx)(txt_row*5 + txt_col)
                 when (txt_localx < TXT_CHW and txt_y < TXT_CHH) else '0';

txt_on <= '1' when (gameover='1' and txt_glyph_bit='1') else '0';

-- temna podloga za citljivost, malo vecja od samega napisa
box_x <= x - (TXT_X0 - TXT_BOX_MARGIN);
box_y <= y - (TXT_Y0 - TXT_BOX_MARGIN);
box_on <= '1' when (gameover='1' and box_x < TXT_W+2*TXT_BOX_MARGIN
                     and box_y < (SCR_Y0-TXT_Y0)+TXT_CHH+2*TXT_BOX_MARGIN) else '0';

-----------------------------------------------------------------
-- prikaz rezultata: dve celici (desetice, enice), isti princip kot
-- "YOU LOST" zgoraj, samo z 2 celicama namesto 8.
-----------------------------------------------------------------
scr_x <= x - SCR_X0;
scr_y <= y - SCR_Y0;

scr_digit_idx <= 0 when scr_x < TXT_CELL-TXT_GAP else 1;
scr_localx    <= scr_x when scr_x < TXT_CELL-TXT_GAP else scr_x - TXT_CELL;
scr_digit_val <= score_tens when scr_digit_idx=0 else score_units;

scr_col <= to_integer(scr_localx(4 downto 2)) when scr_localx < TXT_CHW else 0;
scr_row <= to_integer(scr_y(4 downto 2))       when scr_y < TXT_CHH      else 0;

scr_glyph_bit <= DIGIT_GLYPHS(scr_digit_val)(scr_row*5 + scr_col)
                 when (scr_localx < TXT_CHW and scr_y < TXT_CHH and scr_x < SCR_W) else '0';

scr_on <= '1' when (gameover='1' and scr_glyph_bit='1') else '0';

-----------------------------------------------------------------
-- HUD rezultat zgoraj desno (vedno, tudi med igro)
-----------------------------------------------------------------
hud_x <= x - HUD_X0;
hud_y <= y - HUD_Y0;

hud_digit_idx <= 0 when hud_x < HUD_CELL-HUD_GAP else 1;
hud_localx    <= hud_x when hud_x < HUD_CELL-HUD_GAP else hud_x - HUD_CELL;
hud_digit_val <= score_tens when hud_digit_idx=0 else score_units;

-- HUD_ZOOM=3 ni potenca 2, zato delimo z 3 (to_integer)
hud_col <= to_integer(hud_localx) / HUD_ZOOM when hud_localx < HUD_CHW else 0;
hud_row <= to_integer(hud_y) / HUD_ZOOM      when hud_y < HUD_CHH      else 0;

hud_glyph_bit <= DIGIT_GLYPHS(hud_digit_val)(hud_row*5 + hud_col)
                 when (hud_localx < HUD_CHW and hud_y < HUD_CHH and hud_x < HUD_W
                       and hud_col <= 4 and hud_row <= 6) else '0';

hud_on <= '1' when hud_glyph_bit = '1' else '0';

 process(clk) -- doloci izhodno barvo
 begin
  if rising_edge(clk) then
   if x<800 and y<600 then  -- vidni del slike
			data <= ptica(to_integer(adr));

			---------------------------------------------------------
			-- 1) OZADJE: nebo (vedno - rdeci zaslon zamenjan z "YOU LOST" napisom spodaj)
			---------------------------------------------------------
			rgb <= COL_SKY;

			---------------------------------------------------------
			-- 2) TRAVA (spodnji rob zaslona)
			---------------------------------------------------------
			if y >= GRASS_TOP then
				if y < GRASS_TOP + GRASS_BLADE then
					if x(2 downto 0) < 3 then
						rgb <= COL_GRASS_LIGHT;
					else
						rgb <= COL_GRASS_DARK;
					end if;
				else
					rgb <= COL_DIRT;
				end if;
			end if;

			---------------------------------------------------------
			-- 3) DREVESA (ozadje, pod cevmi in ptico)
			---------------------------------------------------------
			if t0trunk = '1' or t1trunk = '1' then
				rgb <= COL_TREE_TRUNK;
			end if;
			if t0leaf = '1' or t1leaf = '1' then
				rgb <= COL_TREE_LEAF;
			end if;

			---------------------------------------------------------
			-- 3.5) OBLAKI (ozadje, nad nebom, pod cevmi in ptico)
			---------------------------------------------------------
			if cloud0_on = '1' then
			rgb <= COL_CLOUD;  -- ali kakšna svetlejša barva oblaka, če jo definiraš
			end if;
			if cloud1_on = '1' then
			rgb <= COL_CLOUD;  -- isti ali drugačen odtenek
			end if;
			
				--3.7) sonce
			if sonce_on = '1' then
			rgb <= COL_SUN;
			end if;
			---------------------------------------------------------
			-- 4) CEVI - osnovna barva + odsev (levo) + senca (desno) + rob ob odprtini
			---------------------------------------------------------
			if obj = '1' then
				if xrel1 < 6 then rgb <= COL_PIPE_HI;
				elsif xrel1 >= PIPE_W-4 then rgb <= COL_PIPE_DARK;
				elsif y + 16 >= gap1_top then rgb <= COL_PIPE_CAP;
				else rgb <= COL_PIPE_MID;
				end if;
			end if;
			if obj1 = '1' then
				if xrel1 < 6 then rgb <= COL_PIPE_HI;
				elsif xrel1 >= PIPE_W-4 then rgb <= COL_PIPE_DARK;
				elsif y < gap1_bottom + 16 then rgb <= COL_PIPE_CAP;
				else rgb <= COL_PIPE_MID;
				end if;
			end if;
			if obj2 = '1' then
				if xrel2 < 6 then rgb <= COL_PIPE_HI;
				elsif xrel2 >= PIPE_W-4 then rgb <= COL_PIPE_DARK;
				elsif y + 16 >= gap2_top then rgb <= COL_PIPE_CAP;
				else rgb <= COL_PIPE_MID;
				end if;
			end if;
			if obj3 = '1' then
				if xrel2 < 6 then rgb <= COL_PIPE_HI;
				elsif xrel2 >= PIPE_W-4 then rgb <= COL_PIPE_DARK;
				elsif y < gap2_bottom + 16 then rgb <= COL_PIPE_CAP;
				else rgb <= COL_PIPE_MID;
				end if;
			end if;

			---------------------------------------------------------
			-- 5) PTICA
			---------------------------------------------------------
			if xt<32 and yt<32 and data = '1' then
			  rgb <= COL_BIRD;
			end if;

			---------------------------------------------------------
			-- 6) SRCKI (vedno na vrhu, uporabniski vmesnik)
			---------------------------------------------------------
			if h0on = '1' then
				if lives > 0 then rgb <= COL_HEART; else rgb <= COL_HEART_LOST; end if;
			end if;
			if h1on = '1' then
				if lives > 1 then rgb <= COL_HEART; else rgb <= COL_HEART_LOST; end if;
			end if;
			if h2on = '1' then
				if lives > 2 then rgb <= COL_HEART; else rgb <= COL_HEART_LOST; end if;
			end if;

			---------------------------------------------------------
			-- 6.5) REZULTAT zgoraj desno (vedno)
			---------------------------------------------------------
			if hud_on = '1' then
				rgb <= "111111"; -- bel
			end if;

			---------------------------------------------------------
			-- 7) "YOU LOST" (cisto na vrhu vsega, samo ko gameover='1')
			---------------------------------------------------------
			if box_on = '1' then
				rgb <= "000001"; -- skoraj crna podloga za citljivost
			end if;
			if txt_on = '1' then
				rgb <= "110000"; -- rdec napis
			end if;
			if scr_on = '1' then
				rgb <= "111111"; -- bel rezultat, pod napisom
			end if;
			
		

	else -- zatemnjen del slike (izven vidnega obmocja)
		rgb <= "000000";
	end if;
  end if;
 end process;
end RTL;