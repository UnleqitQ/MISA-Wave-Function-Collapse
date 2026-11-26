include "wave_function_collapse.asm"
include "rule_builder.asm"

bmk "Main"

def WIDTH 35
def HEIGHT 26
def CELL_COUNT (WIDTH * HEIGHT)
def TILE_COUNT 30

wfc_data: res u8t WFC_STRUCT.SIZE
grid_data: res u8t (CELL_COUNT * WFC_CELL_STRUCT.SIZE)
res u8t (16 - ($ & 0xF)) # Padding to align to 16 bytes
tiles_data: res u8t (TILE_COUNT * WFC_TILE_STRUCT.SIZE)

def IMAGE_WIDTH 9
def IMAGE_HEIGHT 9

tiles_image: emb file "assets/circuit_tiles.png"

def EDGE_TYPE_WIRE 0
def EDGE_TYPE_CHIP_LEFT 1
def EDGE_TYPE_CHIP_RIGHT 2
def EDGE_TYPE_CHIP 3
def EDGE_TYPE_EMPTY 4

def EDGE_COUNT 5

res u8t (16 - ($ & 0xF)) # Padding to align to 16 bytes
rule_tiles: res u8t (TILE_COUNT * RULE_TILE_STRUCT.SIZE)
edge_mapping: res u8t EDGE_COUNT # Mapping of edges to their mirrored counterparts
reverse_edge_mapping: res u32t (EDGE_COUNT * 4) # Reverse mapping of edges to their corresponding tile indices for each direction
rule_builder: res u8t RULE_BUILDER_STRUCT.SIZE

sbmk "Prepare Tiles"
prepare_tiles:
    # Prepare the tiles data with weights and compatibility
    # This function will be called before starting the WFC algorithm
    # Tiles:
    #  0: Empty

    #  1: N: Wire, E: Chip_Right, S: Chip, W: Chip_Left
    #  2: N: Chip_Left, E: Wire, S: Chip_Right, W: Chip
    #  3: N: Chip, E: Chip_Left, S: Wire, W: Chip_Right
    #  4: N: Chip_Right, E: Chip, S: Chip_Left, W: Wire

    #  5: N: Wire, E: Empty, S: Empty, W: Empty
    #  6: N: Empty, E: Wire, S: Empty, W: Empty
    #  7: N: Empty, E: Empty, S: Wire, W: Empty
    #  8: N: Empty, E: Empty, S: Empty, W: Wire
    #  9: N: Wire, E: Empty, S: Wire, W: Empty
    # 10: N: Empty, E: Wire, S: Empty, W: Wire

    # 11: N: Chip_Right, E: Chip_Left, S: Empty, W: Empty
    # 12: N: Empty, E: Chip_Right, S: Chip_Left, W: Empty
    # 13: N: Empty, E: Empty, S: Chip_Right, W: Chip_Left
    # 14: N: Chip_Left, E: Empty, S: Empty, W: Chip_Right

    # 15: N: Wire, E: Wire, S: Empty, W: Empty
    # 16: N: Empty, E: Wire, S: Wire, W: Empty
    # 17: N: Empty, E: Empty, S: Wire, W: Wire
    # 18: N: Wire, E: Empty, S: Empty, W: Wire
    # 19: N: Wire, E: Wire, S: Wire, W: Wire
    # 20: N: Wire, E: Wire, S: Wire, W: Wire
    # 21: N: Wire, E: Empty, S: Wire, W: Empty
    # 22: N: Empty, E: Wire, S: Empty, W: Wire

    # 23: N: Chip, E: Chip_Left, S: Empty, W: Chip_Right
    # 24: N: Chip_Right, E: Chip, S: Chip_Left, W: Empty
    # 25: N: Empty, E: Chip_Right, S: Chip, W: Chip_Left
    # 26: N: Chip_Left, E: Empty, S: Chip_Right, W: Chip

    # 27: N: Chip, E: Chip, S: Chip, W: Chip
    # 28: N: Chip_Left, E: Chip_Right, S: Chip_Left, W: Chip_Right
    # 29: N: Chip_Right, E: Chip_Left, S: Chip_Right, W: Chip_Left

    # Set tiles
    mov s0, 0 # Tile index
    @loop_tiles:
        cmp gte, s0, TILE_COUNT
        jtr @done_res+

        mov a0, wfc_data
        mov a1, s0 # Tile index
        mov a2, 1.0 # Weight
        mov a3, 0
        mov a4, 0
        mov a5, 0
        mov a6, 0
        cal WFC.set_tile
        inc s0
        jmp @loop_tiles-

    @done_res:

    # Initialize rule builder
    mov a0, rule_builder
    mov a1, TILE_COUNT
    mov a2, rule_tiles
    mov a3, EDGE_COUNT
    mov a4, edge_mapping
    mov a5, reverse_edge_mapping
    cal RULE_BUILDER.create

    # Initialize edge mapping (mirrored edges) to identity mapping
    mov a0, rule_builder
    cal RULE_BUILDER.initialize_mapping_identity

    # Mirror special edges
    mov a0, rule_builder
    mov a1, EDGE_TYPE_CHIP_LEFT
    mov a2, EDGE_TYPE_CHIP_RIGHT
    mov a3, 1 # Bidirectional mapping
    cal RULE_BUILDER.set_edge_type_mapping

    # Set up tiles
    mov a0, rule_builder

    mov a1, 0
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 1
    mov a2, EDGE_TYPE_WIRE
    mov a3, EDGE_TYPE_CHIP_RIGHT
    mov a4, EDGE_TYPE_CHIP
    mov a5, EDGE_TYPE_CHIP_LEFT
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 2
    mov a2, EDGE_TYPE_CHIP_LEFT
    mov a3, EDGE_TYPE_WIRE
    mov a4, EDGE_TYPE_CHIP_RIGHT
    mov a5, EDGE_TYPE_CHIP
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 3
    mov a2, EDGE_TYPE_CHIP
    mov a3, EDGE_TYPE_CHIP_LEFT
    mov a4, EDGE_TYPE_WIRE
    mov a5, EDGE_TYPE_CHIP_RIGHT
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 4
    mov a2, EDGE_TYPE_CHIP_RIGHT
    mov a3, EDGE_TYPE_CHIP
    mov a4, EDGE_TYPE_CHIP_LEFT
    mov a5, EDGE_TYPE_WIRE
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 5
    mov a2, EDGE_TYPE_WIRE
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 6
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_WIRE
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 7
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_WIRE
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 8
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_WIRE
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 9
    mov a2, EDGE_TYPE_WIRE
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_WIRE
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 10
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_WIRE
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_WIRE
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 11
    mov a2, EDGE_TYPE_CHIP_RIGHT
    mov a3, EDGE_TYPE_CHIP_LEFT
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 12
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_CHIP_RIGHT
    mov a4, EDGE_TYPE_CHIP_LEFT
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 13
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_CHIP_RIGHT
    mov a5, EDGE_TYPE_CHIP_LEFT
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 14
    mov a2, EDGE_TYPE_CHIP_LEFT
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_CHIP_RIGHT
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 15
    mov a2, EDGE_TYPE_WIRE
    mov a3, EDGE_TYPE_WIRE
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 16
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_WIRE
    mov a4, EDGE_TYPE_WIRE
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 17
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_WIRE
    mov a5, EDGE_TYPE_WIRE
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 18
    mov a2, EDGE_TYPE_WIRE
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_WIRE
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 19
    mov a2, EDGE_TYPE_WIRE
    mov a3, EDGE_TYPE_WIRE
    mov a4, EDGE_TYPE_WIRE
    mov a5, EDGE_TYPE_WIRE
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 20
    mov a2, EDGE_TYPE_WIRE
    mov a3, EDGE_TYPE_WIRE
    mov a4, EDGE_TYPE_WIRE
    mov a5, EDGE_TYPE_WIRE
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 21
    mov a2, EDGE_TYPE_WIRE
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_WIRE
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 22
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_WIRE
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_WIRE
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 23
    mov a2, EDGE_TYPE_CHIP
    mov a3, EDGE_TYPE_CHIP_LEFT
    mov a4, EDGE_TYPE_EMPTY
    mov a5, EDGE_TYPE_CHIP_RIGHT
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 24
    mov a2, EDGE_TYPE_CHIP_RIGHT
    mov a3, EDGE_TYPE_CHIP
    mov a4, EDGE_TYPE_CHIP_LEFT
    mov a5, EDGE_TYPE_EMPTY
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 25
    mov a2, EDGE_TYPE_EMPTY
    mov a3, EDGE_TYPE_CHIP_RIGHT
    mov a4, EDGE_TYPE_CHIP
    mov a5, EDGE_TYPE_CHIP_LEFT
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 26
    mov a2, EDGE_TYPE_CHIP_LEFT
    mov a3, EDGE_TYPE_EMPTY
    mov a4, EDGE_TYPE_CHIP_RIGHT
    mov a5, EDGE_TYPE_CHIP
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 27
    mov a2, EDGE_TYPE_CHIP
    mov a3, EDGE_TYPE_CHIP
    mov a4, EDGE_TYPE_CHIP
    mov a5, EDGE_TYPE_CHIP
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 28
    mov a2, EDGE_TYPE_CHIP_LEFT
    mov a3, EDGE_TYPE_CHIP_RIGHT
    mov a4, EDGE_TYPE_CHIP_LEFT
    mov a5, EDGE_TYPE_CHIP_RIGHT
    cal RULE_BUILDER.set_tile_edge_types

    mov a1, 29
    mov a2, EDGE_TYPE_CHIP_RIGHT
    mov a3, EDGE_TYPE_CHIP_LEFT
    mov a4, EDGE_TYPE_CHIP_RIGHT
    mov a5, EDGE_TYPE_CHIP_LEFT
    cal RULE_BUILDER.set_tile_edge_types

    # Build reverse edge mapping for efficient constraint propagation
    mov a0, rule_builder
    cal RULE_BUILDER.build_reverse_edge_mapping

    # Apply the rules to the WFC_STRUCT
    mov a0, rule_builder
    mov a1, wfc_data
    cal RULE_BUILDER.apply

    mov a0, wfc_data
    
    mov a1, 1
    mov a3, DIRECTION_SOUTH
    mov a2, 3
    cal WFC.remove_compatibility
    mov a2, 23
    cal WFC.remove_compatibility
    
    mov a1, 2
    mov a3, DIRECTION_WEST
    mov a2, 4
    cal WFC.remove_compatibility
    mov a2, 24
    cal WFC.remove_compatibility

    mov a1, 3
    mov a3, DIRECTION_NORTH
    mov a2, 25
    cal WFC.remove_compatibility

    mov a1, 4
    mov a3, DIRECTION_EAST
    mov a2, 26
    cal WFC.remove_compatibility

    mov a1, 23
    mov a3, DIRECTION_NORTH
    mov a2, 25
    cal WFC.remove_compatibility

    mov a1, 24
    mov a3, DIRECTION_EAST
    mov a2, 26
    cal WFC.remove_compatibility

    mov a1, 11
    mov a3, DIRECTION_NORTH
    mov a2, 12
    cal WFC.remove_compatibility
    mov a2, 28
    cal WFC.remove_compatibility
    mov a3, DIRECTION_EAST
    mov a2, 13
    cal WFC.remove_compatibility
    mov a2, 28
    cal WFC.remove_compatibility

    mov a1, 12
    mov a3, DIRECTION_SOUTH
    mov a2, 29
    cal WFC.remove_compatibility
    mov a3, DIRECTION_EAST
    mov a2, 13
    cal WFC.remove_compatibility
    mov a2, 29
    cal WFC.remove_compatibility

    mov a1, 13
    mov a3, DIRECTION_SOUTH
    mov a2, 14
    cal WFC.remove_compatibility
    mov a2, 28
    cal WFC.remove_compatibility
    mov a3, DIRECTION_WEST
    mov a2, 28
    cal WFC.remove_compatibility

    mov a1, 14
    mov a3, DIRECTION_NORTH
    mov a2, 29
    cal WFC.remove_compatibility
    mov a3, DIRECTION_WEST
    mov a2, 29
    cal WFC.remove_compatibility

    mov a1, 28
    mov a2, 29
    mov a3, DIRECTION_NORTH
    cal WFC.remove_compatibility
    mov a3, DIRECTION_EAST
    cal WFC.remove_compatibility
    mov a3, DIRECTION_SOUTH
    cal WFC.remove_compatibility
    mov a3, DIRECTION_WEST
    cal WFC.remove_compatibility

    ret


sbmk "Main Entry Point"
_start:
    # Set constant seed to ensure reproducibility
    # mov a0, 123456789 # Constant seed value
    # syscall SYS_SET_RNG_SEED
    # Initialize WFC_STRUCT
    mov a0, wfc_data
    mov a1, WIDTH
    mov a2, HEIGHT
    mov a3, tiles_data
    mov a4, grid_data
    mov a5, TILE_COUNT
    cal WFC.create

    # Reset the grid
    mov a0, wfc_data
    cal WFC.reset

    # Set up tiles with weights and compatibility
    cal prepare_tiles

    exit

sbmk "Helpers"

cell_index_buffer: res u16t 16

collapse:
    # Collapse a random cell with minimal entropy
    mov a0, wfc_data
    mov a1, cell_index_buffer
    mov a2, 16 # Maximum number of cells to find
    cal WFC.find_all_cells_with_min_entropy
    # a0: Minimal entropy value
    # a1: Number of cells with minimal entropy
    cmp eq, a1, 0
    jtr @no_cells+

    mov t0, a1 # Store the number of cells with minimal entropy in t0
    min t0, 16 # Limit to 16 cells

    rnd t1, 0, t0 # Randomly select one of the cells with minimal entropy
    cea cell_index_buffer, t1, 2 # Get the selected cell index
    lde u16t, t2, 0 # Load the selected cell index
    mov a0, wfc_data
    mov a1, t2 # Cell index to collapse
    mod a1, WIDTH # Get x coordinate
    mov a2, t2 # Cell index to collapse
    div a2, WIDTH # Get y coordinate
    cal WFC.collapse_cell
    jmp @done+

    @no_cells:
    # No cells with minimal entropy found, do nothing
    @done:
    ret

propagate:
    # Propagate constraints until stable or maximum iterations reached
    mov a0, wfc_data
    mov a1, 100 # Maximum iterations
    cal WFC.propagate_until_stable

    mov a0, wfc_data
    cal WFC.quick_collapse_all
    ret

sbmk "Update Entry Point"
last_update: emb f32t 0.0
auto_update: emb u8t 0 # 1 for auto-update enabled, 0 for disabled
auto_speed: emb i16t 0 # Speed of auto-update, delay is 0.1s * 0.1 ^ (auto_speed / 5)
iterations_per_update: emb u8t 1 # Number of iterations to perform per update

_update:
    lod u8t, t0, auto_update
    cmp eq, t0, 0
    jtr @skip_update+

    syscall SYS_GET_RUNNING_TIME
    lod f32t, t2, last_update

    # Update the next update time
    lod i16t, t0, auto_speed
    div t0, 5 # Divide auto_speed by 5
    fctf t0 # Convert to floating point
    mov t1, 0.1 # Base delay of 0.1 seconds
    fpow t1, t0 # Calculate delay = 0.1 ^ (auto_speed / 5)
    fmul t1, 0.1 # Multiply by 0.1 seconds

    fadd t2, t1 # Calculate next update time = last_update + delay
    cmp fgt, t2, a0
    jtr @skip_update+

    str f32t, last_update, a0 # Update last_update

    # Collapse a single cell and propagate constraints
    lod u8t, s0, iterations_per_update
    @iteration_loop:
        cmp eq, s0, 0
        jtr @done_iterations+

        cal collapse
        cal propagate

        dec s0
        jmp @iteration_loop-
    @done_iterations:

    @skip_update:
    exit

sbmk "Draw Entry Point"
_draw:
    # Draw the grid to the screen
    # Local variables:
    #   s0: X-coordinate of the cell
    #   s1: Y-coordinate of the cell

    mov s0, 0 # Initialize X-coordinate
    mov s1, 0 # Initialize Y-coordinate

    @x_loop:
        cmp gte, s0, WIDTH
        jtr @done+

        @y_loop:
            cmp gte, s1, HEIGHT
            jtr @next_x+

            # Get the cell data
            mov a0, wfc_data
            mov a1, s0 # X-coordinate
            mov a2, s1 # Y-coordinate
            cal WFC.get_cell_data
            # a0: Collapsed state (1 if collapsed, 0 if not)
            # a1: Bitset of possible tiles
            # a2: Selected tile index (if collapsed)
            mov s2, a0
            mov s3, a1
            mov s4, a2

            # Check if the cell is collapsed
            cmp eq, s2, 1
            jtr @draw_tile+

            # If not collapsed, draw a gray square to indicate uncertainty
            mov a0, s0 # X-coordinate
            mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
            mov a1, s1 # Y-coordinate
            mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
            mov a2, IMAGE_WIDTH # Width of the square
            mov a3, IMAGE_HEIGHT # Height of the square
            mov a4, 127 # Gray color (0-255)
            syscall SYS_DRAW_RECT

            jmp @next_y+

            @draw_tile:
                # Draw the selected tile image
                mov t15, s4 # Selected tile index
                cmp gte, t15, TILE_COUNT
                jtr @out_of_bounds+
                mov a0, tiles_image # Base address of the tiles image
                mov a3, s4 # Tile index
                mod a3, 8 # Calculate column (0-7)
                mul a3, IMAGE_WIDTH # Scale column by image width
                mov a4, s4 # Tile index
                div a4, 8 # Calculate row (0-7)
                mul a4, IMAGE_HEIGHT # Scale row by image height
                mov a5, IMAGE_WIDTH # Width of the tile image
                mov a6, IMAGE_HEIGHT # Height of the tile image

                mov a1, s0 # X-coordinate
                mul a1, IMAGE_WIDTH # Scale X-coordinate by image width
                mov a2, s1 # Y-coordinate
                mul a2, IMAGE_HEIGHT # Scale Y-coordinate by image height
                mov a7, 0b00 # Flags for drawing (no flip x, no flip y)
                syscall SYS_DRAW_TEXTURE_REGION
                jmp @next_y+

            @out_of_bounds:
                # If the tile index is out of bounds, draw a black square to indicate an error
                mov a0, s0 # X-coordinate
                mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
                mov a1, s1 # Y-coordinate
                mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
                mov a2, IMAGE_WIDTH # Width of the square
                mov a3, IMAGE_HEIGHT # Height of the square
                mov a4, 1 # Black color (0-255)
                syscall SYS_DRAW_RECT
                jmp @next_y+

            @next_y:
                inc s1 # Move to the next Y-coordinate
                jmp @y_loop-

        @next_x:
            mov s1, 0 # Reset Y-coordinate to 0
            inc s0 # Move to the next X-coordinate
            jmp @x_loop-

    @done:
    exit

sbmk "Key Press Entry Point"
_keyboard_input:
    syscall SYS_GET_KEYBOARD_INPUT
    # a0: Key code of the pressed key
    # a1: event flags

    mov t0, a1 # Store event flags in t0
    and t0, KBE_PRESSED
    cmp eq, t0, 0
    jtr @not_pressed+
    # Key was pressed
    cmp eq, a0, 'R' # Check if the 'R' key was pressed
    jtr @reset+
    cmp eq, a0, 'S' # Check if the 'S' key was pressed
    jtr @single+
    cmp eq, a0, ' ' # Check if the spacebar was pressed
    jtr @toggle_auto_update+
    cmp eq, a0, '+' # Check if the '+' key was pressed
    jtr @increase_speed+
    cmp eq, a0, '-' # Check if the '-' key was pressed
    jtr @decrease_speed+

    jmp @done+

    @reset:
        # Reset the grid
        mov a0, wfc_data
        cal WFC.reset
        jmp @done+

    @single:
        # Collapse a single cell and propagate constraints
        cal collapse
        cal propagate
        jmp @done+

    @toggle_auto_update:
        # Toggle the auto-update flag
        lod u8t, t1, auto_update
        not t1
        str u8t, auto_update, t1
        jmp @done+

    @increase_speed:
        # Increase the auto-update speed (decrease delay)
        lod i16t, t1, auto_speed
        mov t0, a1 # Store event flags in t0
        and t0, KBE_SHIFT
        cmp neq, t0, 0
        mov t2, 1 # Default increment
        mvc t2, 5 # If shift is held, increment by 5
        add t1, t2
        str i16t, auto_speed, t1
        jmp @done+

    @decrease_speed:
        # Decrease the auto-update speed (increase delay)
        lod i16t, t1, auto_speed
        mov t0, a1 # Store event flags in t0
        and t0, KBE_SHIFT
        cmp neq, t0, 0
        mov t2, 1 # Default decrement
        mvc t2, 5 # If shift is held, decrement by 5
        sub t1, t2
        str i16t, auto_speed, t1
        jmp @done+

    @not_pressed:
    @done:
    exit
