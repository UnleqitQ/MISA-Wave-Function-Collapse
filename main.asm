include "wave_function_collapse.asm"

bmk "Main"

def WIDTH 10
def HEIGHT 10
def CELL_COUNT (WIDTH * HEIGHT)
def TILE_COUNT 11

wfc_data: res u8t WFC_STRUCT.SIZE
grid_data: res u8t (CELL_COUNT * WFC_CELL_STRUCT.SIZE)
res u8t (16-($&0xF)) # Align to 16 bytes
tiles_data: res u8t (TILE_COUNT * WFC_TILE_STRUCT.SIZE)

res u8t (32-($&0xF)) # Align to 16 bytes with at least 16 bytes padding for error handling

def BLOCK_SIZE 7
def IMAGE_WIDTH (BLOCK_SIZE * 3)
def IMAGE_HEIGHT (BLOCK_SIZE * 3)
def IMAGE_PIXELS (IMAGE_WIDTH * IMAGE_HEIGHT)
def IMAGE_SIZE (IMAGE_PIXELS + 4) # 4 bytes for width and height

tile_images: res u8t (TILE_COUNT * IMAGE_SIZE)

sbmk "Prepare Tile Image"
prepare_tile_image:
    # Prepare the tile image for a specific tile
    # Arguments:
    #   a0: Tile index (0 to TILE_COUNT - 1)
    #   a1: Bitset of pixel data for the tile (9 bits, 1 bit per block, row-major order)
    # Each tile image is (3*block_size)x(3*block_size) pixels, with 1 byte per pixel (0 for empty, 1 for filled)

    cea tile_images, a0, IMAGE_SIZE
    ste u16t, 0, IMAGE_WIDTH # Width
    ste u16t, 2, IMAGE_HEIGHT # Height
    add ea, 4 # Move pointer to pixel data
    # Store pixel data
    mov t0, a1 # Bitset of pixel data
    mov t1, 0 # Block index (0 to 8 for 3x3 blocks)
    @loop:
        cmp gte, t1, 9
        jtr @done+
        # Extract the bit for the current pixel
        mov t4, 8
        sub t4, t1 # Get the bit index (8 - block index)
        mov t2, 1
        sll t2, t4 # Shift left to get the bit for the current pixel
        and t2, t0 # Get the bit for the current pixel
        cmp eq, t2, 0
        mov t2, 0 # Make pixel value 0 (empty)
        mvc t2, 255 # Make pixel value 1 (filled)
        mov t3, t1 # Pixel index
        mod t3, 3 # Get x coordinate of the block (0 to 2)
        mul t3, BLOCK_SIZE # Scale x coordinate by block size
        mov t4, t1 # Pixel index
        div t4, 3 # Get y coordinate of the block (0 to 2)
        mul t4, BLOCK_SIZE # Scale y coordinate by block size

        mov t5, 0 # Pixel index within the block
        @inner_loop:
            cmp gte, t5, (BLOCK_SIZE * BLOCK_SIZE)
            jtr @inner_done+
            # Calculate the pixel index in the image
            mov t6, t5 # Pixel index within the block
            mod t6, BLOCK_SIZE # Get x coordinate within the block
            add t6, t3 # Add block x offset
            mov t7, t5 # Pixel index within the block
            div t7, BLOCK_SIZE # Get y coordinate within the block
            add t7, t4 # Add block y offset
            # Calculate the pixel index in the image
            mul t7, IMAGE_WIDTH # y * image width
            add t6, t7 # x + (y * image width)
            # Store the pixel value in the image
            ste u8t, t6, t2
            inc t5 # Move to the next pixel within the block
            jmp @inner_loop-

        @inner_done:
        inc t1 # Move to the next block
        jmp @loop-

    @done:
    ret

sbmk "Prepare Tile Images"
prepare_tile_images:
    # Prepare the tile images for each tile
    # Each tile image is 3x3 pixels, with 1 byte per pixel (0 for empty, 1 for filled)
    # The first 4 bytes of each tile image will store the width and height of the image (3 and 3)
    # The remaining 9 bytes will store the pixel data for the 3x3 image in row-major order

    # Tile 0: Empty
    mov a0, 0 # Tile index
    mov a1, 0b000_000_000 # Pixel data (all empty)
    cal prepare_tile_image

    # Tile 1: NE
    mov a0, 1 # Tile index
    mov a1, 0b010_011_000 # Pixel data (NE filled)
    cal prepare_tile_image

    # Tile 2: SE
    mov a0, 2 # Tile index
    mov a1, 0b000_011_010 # Pixel data (SE filled)
    cal prepare_tile_image

    # Tile 3: SW
    mov a0, 3 # Tile index
    mov a1, 0b000_110_010 # Pixel data (SW filled)
    cal prepare_tile_image

    # Tile 4: NW
    mov a0, 4 # Tile index
    mov a1, 0b010_110_000 # Pixel data (NW filled)
    cal prepare_tile_image

    # Tile 5: NS
    mov a0, 5 # Tile index
    mov a1, 0b010_010_010 # Pixel data (NS filled)
    cal prepare_tile_image

    # Tile 6: EW
    mov a0, 6 # Tile index
    mov a1, 0b000_111_000 # Pixel data (EW filled)
    cal prepare_tile_image

    # Tile 7: NSE
    mov a0, 7 # Tile index
    mov a1, 0b010_011_010 # Pixel data (NSE filled)
    cal prepare_tile_image

    # Tile 8: SEW
    mov a0, 8 # Tile index
    mov a1, 0b000_111_010 # Pixel data (SEW filled)
    cal prepare_tile_image

    # Tile 9: NSW
    mov a0, 9 # Tile index
    mov a1, 0b010_110_010 # Pixel data (NSW filled)
    cal prepare_tile_image

    # Tile 10: NEW
    mov a0, 10 # Tile index
    mov a1, 0b010_111_000 # Pixel data (NEW filled)
    cal prepare_tile_image

    ret

sbmk "Prepare Tiles"
prepare_tiles:
    # Prepare the tiles data with weights and compatibility
    # This function will be called before starting the WFC algorithm
    # Tiles:
    #  0: Empty (weight 1.0)
    #  1: NE (weight 1.0)
    #  2: SE (weight 1.0)
    #  3: SW (weight 1.0)
    #  4: NW (weight 1.0)
    #  5: NS (weight 1.0)
    #  6: EW (weight 1.0)
    #  7: NSE (weight 1.0)
    #  8: SEW (weight 1.0)
    #  9: NSW (weight 1.0)
    #  10: NEW (weight 1.0)

    def NORTH_TRUE 0b0111_01_0110_0
    def NORTH_FALSE 0b1000_10_1001_1
    def EAST_TRUE 0b1110_10_1100_0
    def EAST_FALSE 0b0001_01_0011_1
    def SOUTH_TRUE 0b1101_01_1001_0
    def SOUTH_FALSE 0b0010_10_0110_1
    def WEST_TRUE 0b1011_10_0011_0
    def WEST_FALSE 0b0100_01_1100_1

    # Set tile 0: Empty
    mov a0, wfc_data
    mov a1, 0 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_FALSE
    mov a4, EAST_FALSE
    mov a5, SOUTH_FALSE
    mov a6, WEST_FALSE
    cal WFC.set_tile

    # Set tile 1: NE
    mov a0, wfc_data
    mov a1, 1 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_TRUE
    mov a4, EAST_TRUE
    mov a5, SOUTH_FALSE
    mov a6, WEST_FALSE
    cal WFC.set_tile

    # Set tile 2: SE
    mov a0, wfc_data
    mov a1, 2 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_FALSE
    mov a4, EAST_TRUE
    mov a5, SOUTH_TRUE
    mov a6, WEST_FALSE
    cal WFC.set_tile

    # Set tile 3: SW
    mov a0, wfc_data
    mov a1, 3 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_FALSE
    mov a4, EAST_FALSE
    mov a5, SOUTH_TRUE
    mov a6, WEST_TRUE
    cal WFC.set_tile

    # Set tile 4: NW
    mov a0, wfc_data
    mov a1, 4 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_TRUE
    mov a4, EAST_FALSE
    mov a5, SOUTH_FALSE
    mov a6, WEST_TRUE
    cal WFC.set_tile

    # Set tile 5: NS
    mov a0, wfc_data
    mov a1, 5 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_TRUE
    mov a4, EAST_FALSE
    mov a5, SOUTH_TRUE
    mov a6, WEST_FALSE
    cal WFC.set_tile

    # Set tile 6: EW
    mov a0, wfc_data
    mov a1, 6 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_FALSE
    mov a4, EAST_TRUE
    mov a5, SOUTH_FALSE
    mov a6, WEST_TRUE
    cal WFC.set_tile

    # Set tile 7: NSE
    mov a0, wfc_data
    mov a1, 7 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_TRUE
    mov a4, EAST_TRUE
    mov a5, SOUTH_TRUE
    mov a6, WEST_FALSE
    cal WFC.set_tile

    # Set tile 8: SEW
    mov a0, wfc_data
    mov a1, 8 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_FALSE
    mov a4, EAST_TRUE
    mov a5, SOUTH_TRUE
    mov a6, WEST_TRUE
    cal WFC.set_tile

    # Set tile 9: NSW
    mov a0, wfc_data
    mov a1, 9 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_TRUE
    mov a4, EAST_FALSE
    mov a5, SOUTH_TRUE
    mov a6, WEST_TRUE
    cal WFC.set_tile

    # Set tile 10: NEW
    mov a0, wfc_data
    mov a1, 10 # Tile index
    mov a2, 1.0 # Weight
    mov a3, NORTH_TRUE
    mov a4, EAST_TRUE
    mov a5, SOUTH_FALSE
    mov a6, WEST_TRUE
    cal WFC.set_tile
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

    # Prepare tile images
    cal prepare_tile_images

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
    ret

sbmk "Update Entry Point"
last_update: emb f32t 0.0
auto_update: emb u8t 0 # 1 for auto-update enabled, 0 for disabled
auto_speed: emb i16t 0 # Speed of auto-update, delay is 0.1s * 0.1 ^ (auto_speed / 5)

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
    cal collapse
    cal propagate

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
                mov a0, s4 # Tile index
                mul a0, IMAGE_SIZE # Scale tile index by image size
                add a0, tile_images # Get pointer to the tile image

                mov a1, s0 # X-coordinate
                mul a1, IMAGE_WIDTH # Scale X-coordinate by image width
                mov a2, s1 # Y-coordinate
                mul a2, IMAGE_HEIGHT # Scale Y-coordinate by image height
                mov a3, 0b00 # Flags for drawing (no flip x, no flip y)
                syscall SYS_DRAW_TEXTURE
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
