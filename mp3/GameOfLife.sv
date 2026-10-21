module GameOfLife (
    input  logic clk,   
    input  logic reset,
    output logic dout // Data out to the data input of the LED matrix 
);

// Timing constants for WS2812B
// A 12 MHz clock means 1 clock cycle = 83.33 nanoseconds (ns).

// Sending a "0" requires a ~400ns HIGH pulse followed by a ~850ns LOW pulse.
localparam T0H  = 5; // 5 cycles * 83.33 ns = ~416 ns HIGH
localparam T0L  = 10; // 10 cycles * 83.33 ns = ~833 ns LOW

// Sending a "1" requires a ~800ns HIGH pulse followed by a ~400ns LOW pulse.
localparam T1H  = 10;
localparam T1L  = 5;

//hold the data line LOW for an extended period
localparam LATCH = 4000; // 4000 cycles * 83.33 ns = 333,320 ns

// WS2812B FSM States
typedef enum logic [1:0] {
    IDLE,
    SEND_BIT,
    LATCH_DATA
} state_t;

state_t state;

// Display Counters
logic [11:0] cycle_count; //tracks how long a pulse has been held
logic [4:0] bit_count; //tracks which of the color bit is currently being sent
logic [5:0] pixel_count; //tracks which of the LEDs is currently being colored

// Grid Memory
logic [1:0] current_state [0:63];
logic [1:0] next_state [0:63];

// Debug wires to expose cell 27 to GTKWave
wire [1:0] debug_curr_27 = current_state[27];
wire [1:0] debug_next_27 = next_state[27];

logic [23:0] color_data;
logic current_bit;

// Timer Variables
logic [22:0] timer_count = 0;
logic game_tick;
logic [4:0] spawn_timer = 0; // The automatic injection timer

// Game Engine Variables
typedef enum logic [1:0] { GAME_WAIT, GAME_CALC, GAME_COPY } g_state_t;
g_state_t g_state = GAME_WAIT;
logic [5:0] calc_idx = 0;

logic [2:0] cx, cy, xm1, xp1, ym1, yp1;
assign cx = calc_idx[2:0];      
assign cy = calc_idx[5:3];      
assign xm1 = cx - 1;            
assign xp1 = cx + 1;            
assign ym1 = cy - 1;            
assign yp1 = cy + 1;            

// Neighbor Counting Variables
logic [3:0] n_red, n_yel, n_grn, total_alive;
logic [1:0] n [0:7];            

// Setup Starter Pattern
initial begin
    $readmemh("init.hex", current_state);
end

// Game Timer: Pulses 'game_tick' high every 0.5 seconds
always_ff @(posedge clk) begin
    if (timer_count == 23'd2_999_999) begin
        timer_count <= 0;
        game_tick <= 1'b1;
    end else begin
        timer_count <= timer_count + 1;
        game_tick <= 1'b0;
    end
end

// Count neighbors for current calc_idx
always_comb begin
    n[0] = current_state[{ym1, xm1}]; 
    n[1] = current_state[{ym1, cx}];  
    n[2] = current_state[{ym1, xp1}]; 
    n[3] = current_state[{cy,  xm1}]; 
    n[4] = current_state[{cy,  xp1}]; 
    n[5] = current_state[{yp1, xm1}]; 
    n[6] = current_state[{yp1, cx}];  
    n[7] = current_state[{yp1, xp1}]; 

    n_red = 0; n_yel = 0; n_grn = 0;
    
    for (int i = 0; i < 8; i = i + 1) begin
        if (n[i] == 2'b01) n_red = n_red + 1;
        if (n[i] == 2'b10) n_yel = n_yel + 1;
        if (n[i] == 2'b11) n_grn = n_grn + 1;
    end
    
    total_alive = n_red + n_yel + n_grn;
end

// Game of Life Logic FSM
always_ff @(posedge clk) begin
    case (g_state)
        GAME_WAIT: begin
            if (game_tick) begin
                spawn_timer <= spawn_timer + 1;
                
                // Drop a massive, board-wide scatter of all 3 species
                if (spawn_timer == 15) begin // Adjust this number for delay preference
                    spawn_timer <= 0;
                    
                    // Top-Left Cluster (Yellow/Green)
                    current_state[9]  <= 2'b10;
                    current_state[10] <= 2'b11;
                    current_state[18] <= 2'b10;
                    
                    // Top-Right Cluster (Red/Yellow)
                    current_state[6]  <= 2'b01;
                    current_state[14] <= 2'b01;
                    current_state[15] <= 2'b10;

                    // Center Chaos (Mixed)
                    current_state[27] <= 2'b11;
                    current_state[28] <= 2'b01;
                    current_state[35] <= 2'b10;
                    current_state[36] <= 2'b11;

                    // Bottom-Left Cluster (Red/Green)
                    current_state[48] <= 2'b01;
                    current_state[49] <= 2'b11;
                    current_state[57] <= 2'b01;

                    // Bottom-Right Cluster (Yellow/Red)
                    current_state[54] <= 2'b10;
                    current_state[55] <= 2'b01;
                    current_state[62] <= 2'b10;
                end
                
                calc_idx <= 0;
                g_state <= GAME_CALC;
            end
        end
        
        GAME_CALC: begin
            if (current_state[calc_idx] != 2'b00) begin
                // Survival & Death
                if (total_alive == 2 || total_alive == 3) begin
                    next_state[calc_idx] <= current_state[calc_idx];
                end else begin
                    next_state[calc_idx] <= 2'b00;
                end
            end else begin
                // Reproduction (Rock-Paper-Scissors)
                if (total_alive == 3) begin
                    if (n_red > 0 && n_yel > 0 && n_grn > 0) begin
                        next_state[calc_idx] <= 2'b00; // 3-way tie
                    end else if (n_red > 0 && n_yel > 0) begin
                        next_state[calc_idx] <= 2'b01; // Red beats Yellow
                    end else if (n_yel > 0 && n_grn > 0) begin
                        next_state[calc_idx] <= 2'b10; // Yellow beats Green
                    end else if (n_grn > 0 && n_red > 0) begin
                        next_state[calc_idx] <= 2'b11; // Green beats Red
                    end else if (n_red == 3) begin
                        next_state[calc_idx] <= 2'b01; 
                    end else if (n_yel == 3) begin
                        next_state[calc_idx] <= 2'b10; 
                    end else if (n_grn == 3) begin
                        next_state[calc_idx] <= 2'b11; 
                    end else begin
                        next_state[calc_idx] <= 2'b00;
                    end
                end else begin
                    next_state[calc_idx] <= 2'b00;
                end
            end
            
            if (calc_idx == 63) begin
                calc_idx <= 0;
                g_state <= GAME_COPY;
            end else begin
                calc_idx <= calc_idx + 1;
            end
        end
        
        GAME_COPY: begin
            current_state[calc_idx] <= next_state[calc_idx];
            
            if (calc_idx == 63) begin
                calc_idx <= 0;
                g_state <= GAME_WAIT;
            end else begin
                calc_idx <= calc_idx + 1;
            end
        end
    endcase
end

// Combinational logic: Map 2-bit state to 24-bit GRB color
always_comb begin
    case (current_state[pixel_count])
        2'b00: color_data = 24'b00000000_00000000_00000000; // Empty
        2'b01: color_data = 24'b00000000_00001111_00000000; // Red
        2'b10: color_data = 24'b00001111_00001111_00000000; // Yellow
        2'b11: color_data = 24'b00001111_00000000_00000000; // Green
        default: color_data = 24'b00000000_00000000_00000000;
    endcase
end

assign current_bit = color_data[23 - bit_count];

// FSM to drive the WS2812B LEDs
always_ff @(posedge clk) begin
    case (state)
        //initialization
        IDLE: begin
            dout <= 0; // Ensure data line starts LOW
            cycle_count <= 0; // Reset the nanosecond timing counter
            state <= SEND_BIT; 
        end

        //transmission
        SEND_BIT: begin
            cycle_count <= cycle_count + 1;
            
            // if sending "1" (Long HIGH pulse, short LOW pulse)
            if (current_bit == 1'b1) begin
                // Pull dout HIGH while under T1H time, then drop it LOW
                dout <= (cycle_count < T1H) ? 1'b1 : 1'b0;

                //if the total time for a "1" is finished, reset the timer for the next bit
                if (cycle_count == (T1H + T1L - 1)) begin
                    cycle_count <= 0;

                    //if all 24 color bits are sent, move to the next LED in the matrix
                    if (bit_count == 23) begin
                        bit_count <= 0;
                        pixel_count <= pixel_count + 1;

                        //If all 64 LEDs are colored, move to the latching phase
                        if (pixel_count == 63) begin
                            pixel_count <= 0;
                            state <= LATCH_DATA;
                        end
                    end else begin
                        bit_count <= bit_count + 1;
                    end
                end
            end else begin //If sending "0" (Short HIGH pulse, long LOW pulse)
                dout <= (cycle_count < T0H) ? 1'b1 : 1'b0; // Pull dout HIGH while under T0H time, then drop it LOW
                if (cycle_count == (T0H + T0L - 1)) begin
                    cycle_count <= 0;
                    if (bit_count == 23) begin
                        bit_count <= 0;
                        pixel_count <= pixel_count + 1;
                        if (pixel_count == 63) begin
                            pixel_count <= 0;
                            state <= LATCH_DATA;
                        end
                    end else begin
                        bit_count <= bit_count + 1;
                    end
                end
            end
        end

        //update display
        //The LATCH_DATA state forces the dout wire to stay LOW for 4000 clock cycles
        LATCH_DATA: begin
            dout <= 0;
            cycle_count <= cycle_count + 1;
            if (cycle_count == LATCH) begin
                cycle_count <= 0;
                state <= SEND_BIT; 
            end
        end
        
        default: state <= IDLE;
    endcase
end