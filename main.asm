# Wave Function Collapse Algorithm
bmk "Constants"

def TILE_COUNT 11

def DIRECTION_NORTH 0
def DIRECTION_EAST 1
def DIRECTION_SOUTH 2
def DIRECTION_WEST 3

bmk "Structure"

sbmk "Tile"

WFC_TILE_STRUCT:
    # Members
    .weight: emb f32t 0.0 # Weight of the tile
    .compatible: # Bitset for compatible tiles in all directions
    .compatible_north: emb u32t 0 # Bitset for compatible tiles in the north direction
    .compatible_east: emb u32t 0 # Bitset for compatible tiles in the east direction
    .compatible_south: emb u32t 0 # Bitset for compatible tiles in the south direction
    .compatible_west: emb u32t 0 # Bitset for compatible tiles in the west direction

    # Offsets
    def ._WEIGHT (.weight - WFC_TILE_STRUCT)
    def ._COMPATIBLE (.compatible - WFC_TILE_STRUCT)
    def ._COMPATIBLE_NORTH (.compatible_north - WFC_TILE_STRUCT)
    def ._COMPATIBLE_EAST (.compatible_east - WFC_TILE_STRUCT)
    def ._COMPATIBLE_SOUTH (.compatible_south - WFC_TILE_STRUCT)
    def ._COMPATIBLE_WEST (.compatible_west - WFC_TILE_STRUCT)

    def .SIZE ($ - WFC_TILE_STRUCT)

sbmk "Cell"

WFC_CELL_STRUCT:
    # Members
    .collapsed: emb u8t 0 # Flag indicating if the cell is collapsed (1) or not (0)
    .tile: emb u8t 0 # Index of the selected tile if the cell is collapsed
    .possible_tiles: emb u32t 0 # Bitset representing possible tiles for the cell

    # Offsets
    def ._COLLAPSED (.collapsed - WFC_CELL_STRUCT)
    def ._TILE (.tile - WFC_CELL_STRUCT)
    def ._POSSIBLE_TILES (.possible_tiles - WFC_CELL_STRUCT)

    def .SIZE ($ - WFC_CELL_STRUCT)

sbmk "Wave Function Collapse"

WFC_STRUCT:
    # Members
    .width: emb u32t 0 # Width of the grid
    .height: emb u32t 0 # Height of the grid
    .data_ptr: emb u32t 0 # Pointer to the grid data (array of WFC_CELL_STRUCT)
    .tiles_ptr: emb u32t 0 # Pointer to the tiles data (array of WFC_TILE_STRUCT)

    # Offsets
    def ._WIDTH (.width - WFC_STRUCT)
    def ._HEIGHT (.height - WFC_STRUCT)
    def ._DATA_PTR (.data_ptr - WFC_STRUCT)
    def ._TILES_PTR (.tiles_ptr - WFC_STRUCT)

    def .SIZE ($ - WFC_STRUCT)

bmk "Functions"

# Namespace
WFC:

sbmk "Initialization"

.create:
    # Arguments:
    #   a0: Pointer to uninitialized WFC_STRUCT
    #   a1: Width of the grid
    #   a2: Height of the grid
    #   a3: Pointer to array of WFC_TILE_STRUCT (tiles)
    #   a4: Pointer to array of WFC_CELL_STRUCT (cells)

    cea a0, 0, WFC_STRUCT.SIZE
    ste u32t, WFC_STRUCT._WIDTH, a1
    ste u32t, WFC_STRUCT._HEIGHT, a2
    ste u32t, WFC_STRUCT._TILES_PTR, a3
    ste u32t, WFC_STRUCT._DATA_PTR, a4

    ret

sbmk "Reset"

.reset:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    # Resets all cells in the grid to their initial state (not collapsed, all tiles possible)

    # Generate bitset with all tiles possible
    mov t0, 0 # Initialize bitset
    not t0 # Set all bits to 1 (all tiles possible)
    sll t0, TILE_COUNT # Shift left to clear bits beyond TILE_COUNT
    not t0 # Invert to get the correct bitset for TILE_COUNT

    # Load grid dimensions and data pointer
    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t1, WFC_STRUCT._DATA_PTR
    lde u32t, t2, WFC_STRUCT._WIDTH
    lde u32t, t3, WFC_STRUCT._HEIGHT

    # Calculate total number of cells
    mul t2, t3 # width * height = total cells

    # Reset each cell
    mov t3, 0 # Cell index
    @loop:
        cmp gte, t3, t2
        jtr @done+

        # Calculate pointer to the current cell
        cea t1, t3, WFC_CELL_STRUCT.SIZE
        # Reset cell properties
        ste u8t, WFC_CELL_STRUCT._COLLAPSED, 0 # Not collapsed
        ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t0 # All tiles possible
        ste u8t, WFC_CELL_STRUCT._TILE, 0 # Reset selected tile index
        inc t3 # Move to the next cell
        jmp @loop-

    @done:
    ret

sbmk "Set Tile"

.set_tile:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Index of the tile
    #   a2: Weight of the tile (float)
    #   a3: Bitset of compatible tiles in the north direction
    #   a4: Bitset of compatible tiles in the east direction
    #   a5: Bitset of compatible tiles in the south direction
    #   a6: Bitset of compatible tiles in the west direction

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._TILES_PTR
    cea t0, a1, WFC_TILE_STRUCT.SIZE
    ste f32t, WFC_TILE_STRUCT._WEIGHT, a2
    ste u32t, WFC_TILE_STRUCT._COMPATIBLE_NORTH, a3
    ste u32t, WFC_TILE_STRUCT._COMPATIBLE_EAST, a4
    ste u32t, WFC_TILE_STRUCT._COMPATIBLE_SOUTH, a5
    ste u32t, WFC_TILE_STRUCT._COMPATIBLE_WEST, a6

    ret

sbmk "Get Cell Data"

.get_cell_data:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: x coordinate of the cell
    #   a2: y coordinate of the cell
    # Returns:
    #   a0: Collapsed flag (1 if collapsed, 0 if not)
    #   a1: Possible tiles bitset
    #   a2: Selected tile index (if collapsed)

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._WIDTH
    lde u32t, t1, WFC_STRUCT._DATA_PTR
    mul t0, a2 # y * width
    add t0, a1 # y * width + x
    mul t0, WFC_CELL_STRUCT.SIZE # index * size of cell struct
    add t0, t1 # pointer to the cell
    cea t0, 0, WFC_CELL_STRUCT.SIZE
    lde u8t, a0, WFC_CELL_STRUCT._COLLAPSED
    lde u32t, a1, WFC_CELL_STRUCT._POSSIBLE_TILES
    lde u8t, a2, WFC_CELL_STRUCT._TILE

    ret

sbmk "Get Cell"

.get_cell:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: x coordinate of the cell
    #   a2: y coordinate of the cell
    # Returns:
    #   a0: Pointer to the WFC_CELL_STRUCT at (x, y)

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._WIDTH
    lde u32t, t1, WFC_STRUCT._DATA_PTR

    # Calculate index and pointer to the cell
    mov t2, a2 # y coordinate
    mul t2, t0 # y * width
    add t2, a1 # y * width + x
    mul t2, WFC_CELL_STRUCT.SIZE # index * size of cell struct
    add t2, t1 # pointer to the cell
    mov a0, t2 # return pointer to the cell
    jmp @done+

    @out_of_bounds:
    # Return null pointer if out of bounds
    mov a0, 0

    @done:

    ret

sbmk "Get Tile"

.get_tile:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Index of the tile
    # Returns:
    #   a0: Pointer to the WFC_TILE_STRUCT at the given index

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._TILES_PTR

    # Calculate pointer to the tile
    mul a1, WFC_TILE_STRUCT.SIZE # index * size of tile struct
    add a1, t0 # pointer to the tile
    mov a0, a1 # return pointer to the tile

    ret

sbmk "Collapse Cell"

.collapse_cell:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: x coordinate of the cell
    #   a2: y coordinate of the cell
    # Returns:
    #   a0: 1 if the cell was successfully collapsed, 0 if it was already collapsed or out of bounds

    # Local variables:
    #   s0: Pointer to WFC_STRUCT
    #   s1: Pointer to the grid data (array of WFC_CELL_STRUCT)
    #   s2: Pointer to the tiles data (array of WFC_TILE_STRUCT)
    #   s3: Pointer to the cell
    #   s4: Number of possible tiles
    #   s5: Randomly selected tile index

    vpsh s0..s5 # Save registers

    cea a0, 0, WFC_STRUCT.SIZE
    mov s0, a0 # Pointer to WFC_STRUCT
    lde u32t, t0, WFC_STRUCT._WIDTH
    lde u32t, s1, WFC_STRUCT._DATA_PTR
    lde u32t, s2, WFC_STRUCT._TILES_PTR

    # Get pointer to the cell
    mov t1, a2 # y coordinate
    mul t1, t0 # y * width
    add t1, a1 # y * width + x
    mul t1, WFC_CELL_STRUCT.SIZE # index * size of cell struct
    add t1, s1 # pointer to the cell
    mov s3, t1 # Pointer to the cell
    cea s3, 0, WFC_CELL_STRUCT.SIZE # pointer to the cell struct
    lde u8t, t0, WFC_CELL_STRUCT._COLLAPSED # Check if the cell is already collapsed
    cmp eq, t0, 1
    jtr @already_collapsed+

    # Count the number of possible tiles
    lde u32t, t0, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset
    ppc s4, t0 # Count the number of set bits in the bitset

    # If there are no possible tiles, return 0
    cmp eq, s4, 0
    jtr @no_possible_tiles+

    # Randomly select a tile index from the possible tiles
    rnd t1, 0, s4 # Random number in [0, s4)

    # Find the t0-th set bit in the possible tiles bitset
    mov t2, 1 # Bit mask
    sll t2, t1 # Shift left to get the t1-th bit
    pbd t3, t2, t0 # t3 now contains a bitmask with only the t1-th set bit of possible tiles
    # Count the trailing zeros to find the index of the selected tile
    ctz s5, t3 # s5 now contains the index of the selected tile

    # Store the updated bitset with only the selected tile
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t3 # Update possible tiles to only the selected tile
    ste u8t, WFC_CELL_STRUCT._TILE, s5 # Store the selected tile index
    ste u8t, WFC_CELL_STRUCT._COLLAPSED, 1 # Mark the cell as collapsed
    mov a0, 1 # Return 1 to indicate successful collapse
    jmp @done+

    @already_collapsed:
    mov a0, 0 # Return 0 to indicate the cell was already collapsed
    jmp @done+

    @no_possible_tiles:
    mov a0, 0 # Return 0 to indicate no possible tiles
    jmp @done+

    @done:
    vpop s0..s5 # Restore registers
    ret

sbmk "Build Combined Bitset"

.combine_bitsets:
    # Arguments:
    #   a0: Pointer to WFC_TILE_STRUCT array
    #   a1: Bitset of possible tiles for the cell
    # Returns:
    #   a0: Combined bitset of possible tiles for the cell in direction NORTH
    #   a1: Combined bitset of possible tiles for the cell in direction EAST
    #   a2: Combined bitset of possible tiles for the cell in direction SOUTH
    #   a3: Combined bitset of possible tiles for the cell in direction WEST

    mov t0, 0 # Initialize combined bitset for NORTH
    mov t1, 0 # Initialize combined bitset for EAST
    mov t2, 0 # Initialize combined bitset for SOUTH
    mov t3, 0 # Initialize combined bitset for WEST
    mov t4, 0 # Initialize tile index to 0

    # Loop through all tiles
    @loop:
        cmp gte, t4, TILE_COUNT
        jtr @done+

        # Check if the tile is in the possible tiles bitset
        mov t5, 1
        sll t5, t4
        and t5, a1
        cmp eq, t5, 0
        jtr @next_tile+

        # If the tile is in the possible tiles bitset, add it to the combined bitset
        cea a0, t4, WFC_TILE_STRUCT.SIZE
        lde u32t, t6, WFC_TILE_STRUCT._COMPATIBLE_NORTH
        orr t0, t6 # Add to combined bitset for NORTH
        lde u32t, t6, WFC_TILE_STRUCT._COMPATIBLE_EAST
        orr t1, t6 # Add to combined bitset for EAST
        lde u32t, t6, WFC_TILE_STRUCT._COMPATIBLE_SOUTH
        orr t2, t6 # Add to combined bitset for SOUTH
        lde u32t, t6, WFC_TILE_STRUCT._COMPATIBLE_WEST
        orr t3, t6 # Add to combined bitset for WEST

        @next_tile:
            inc t4 # Move to the next tile index
            jmp @loop-

    @done:
    mov a0, t0 # Return combined bitset for NORTH
    mov a1, t1 # Return combined bitset for EAST
    mov a2, t2 # Return combined bitset for SOUTH
    mov a3, t3 # Return combined bitset for WEST
    ret

sbmk "Propagate Constraints"

.propagate_constraints:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: x coordinate of the cell
    #   a2: y coordinate of the cell
    # Returns:
    #   a0: 1 if any neighboring cell's possible tiles were updated, 0 otherwise

    # Local variables:
    #   s0: Pointer to WFC_STRUCT
    #   s1: X coordinate of the cell
    #   s2: Y coordinate of the cell
    #   s3: Width of the grid
    #   s4: Height of the grid
    #   s5: Pointer to the grid data (array of WFC_CELL_STRUCT)
    #   s6: Pointer to the tiles data (array of WFC_TILE_STRUCT)
    #   s7: Pointer to the cell
    #   s8: Bitset of possible tiles for the cell
    #   s9: Combined bitset of possible tiles for the cell to the north
    #   s10: Combined bitset of possible tiles for the cell to the east
    #   s11: Combined bitset of possible tiles for the cell to the south
    #   s12: Combined bitset of possible tiles for the cell to the west

    vpsh s0..s12 # Save registers

    cea a0, 0, WFC_STRUCT.SIZE
    mov s0, a0 # Pointer to WFC_STRUCT
    mov s1, a1 # X coordinate of the cell
    mov s2, a2 # Y coordinate of the cell
    lde u32t, s3, WFC_STRUCT._WIDTH
    lde u32t, s4, WFC_STRUCT._HEIGHT
    lde u32t, s5, WFC_STRUCT._DATA_PTR
    lde u32t, s6, WFC_STRUCT._TILES_PTR

    # Get pointer to the cell
    mov t1, a2 # y coordinate
    mul t1, s3 # y * width
    add t1, a1 # y * width + x
    mul t1, WFC_CELL_STRUCT.SIZE # index * size of cell struct
    add t1, s5 # pointer to the cell
    mov s7, t1 # Pointer to the cell
    cea s7, 0, WFC_CELL_STRUCT.SIZE # pointer to the cell struct

    lde u32t, s8, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset
    mov a0, s6 # Pointer to tiles data
    mov a1, s8 # Bitset of possible tiles for the cell
    cal .combine_bitsets # Call combine_bitsets to get combined bitsets for all directions
    mov s9, a0 # Combined bitset for NORTH
    mov s10, a1 # Combined bitset for EAST
    mov s11, a2 # Combined bitset for SOUTH
    mov s12, a3 # Combined bitset for WEST

    # Propagate constraints to neighboring cells
    mov a0, 0 # Initialize return value to 0 (no updates)

    # North neighbor
    cmp lt, s2, 1 # y < 1
    jtr @skip_north+
    
    # Get pointer to the north neighbor cell
    mov t0, s2 # y coordinate
    dec t0 # y - 1
    mul t0, s3 # (y - 1) * width
    add t0, s1 # (y - 1) * width + x
    cea s5, t0, WFC_CELL_STRUCT.SIZE # pointer to the north neighbor cell struct
    lde u8t, t1, WFC_CELL_STRUCT._COLLAPSED # Check if the north neighbor is collapsed
    cmp eq, t1, 1
    jtr @skip_north+
    lde u32t, t1, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset of the north neighbor
    mov t2, t1 # Store original possible tiles bitset
    and t1, s9 # Apply the combined bitset for NORTH
    cmp neq, t1, t2 # Check if the possible tiles bitset has changed
    mvc a0, 1 # If changed, set return value to 1 (update occurred)
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t1
    @skip_north:

    # East neighbor
    mov t0, s1 # x coordinate
    inc t0 # x + 1
    cmp gte, t0, s3 # x + 1 >= width
    jtr @skip_east+

    # Get pointer to the east neighbor cell
    mov t0, s2 # y coordinate
    mul t0, s3 # y * width
    add t0, s1 # y * width + x
    inc t0 # y * width + (x + 1)
    cea s5, t0, WFC_CELL_STRUCT.SIZE # pointer to the east neighbor cell struct
    lde u8t, t1, WFC_CELL_STRUCT._COLLAPSED # Check if the east neighbor is collapsed
    cmp eq, t1, 1
    jtr @skip_east+
    lde u32t, t1, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset of the east neighbor
    mov t2, t1 # Store original possible tiles bitset
    and t1, s10 # Apply the combined bitset for EAST
    cmp neq, t1, t2 # Check if the possible tiles bitset has changed
    mvc a0, 1 # If changed, set return value to 1 (update occurred)
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t1
    @skip_east:

    # South neighbor
    mov t0, s2 # y coordinate
    inc t0 # y + 1
    cmp gte, t0, s4 # y + 1 >= height
    jtr @skip_south+

    # Get pointer to the south neighbor cell
    mov t0, s2 # y coordinate
    inc t0 # y + 1
    mul t0, s3 # (y + 1) * width
    add t0, s1 # (y + 1) * width + x
    cea s5, t0, WFC_CELL_STRUCT.SIZE # pointer to the south neighbor cell struct
    lde u8t, t1, WFC_CELL_STRUCT._COLLAPSED # Check if the south neighbor is collapsed
    cmp eq, t1, 1
    jtr @skip_south+
    lde u32t, t1, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset of the south neighbor
    mov t2, t1 # Store original possible tiles bitset
    and t1, s11 # Apply the combined bitset for SOUTH
    cmp neq, t1, t2 # Check if the possible tiles bitset has changed
    mvc a0, 1 # If changed, set return value to 1 (update occurred)
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t1
    @skip_south:

    # West neighbor
    cmp lt, s1, 1 # x < 1
    jtr @skip_west+

    # Get pointer to the west neighbor cell
    mov t0, s2 # y coordinate
    mul t0, s3 # y * width
    add t0, s1 # y * width + x
    dec t0 # y * width + (x - 1)
    cea s5, t0, WFC_CELL_STRUCT.SIZE # pointer to the west neighbor cell struct
    lde u8t, t1, WFC_CELL_STRUCT._COLLAPSED # Check if the west neighbor is collapsed
    cmp eq, t1, 1
    jtr @skip_west+
    lde u32t, t1, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset of the west neighbor
    mov t2, t1 # Store original possible tiles bitset
    and t1, s12 # Apply the combined bitset for WEST
    cmp neq, t1, t2 # Check if the possible tiles bitset has changed
    mvc a0, 1 # If changed, set return value to 1 (update occurred)
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t1

    @skip_west:
    vpop s0..s12 # Restore registers
    ret

sbmk "Propagate All"

.propagate_all:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    # Returns:
    #   a0: 1 if any neighboring cell's possible tiles were updated, 0 otherwise

    # Local variables:
    #   s0: Pointer to WFC_STRUCT
    #   s1: Width of the grid
    #   s2: Height of the grid
    #   s3: Current x coordinate
    #   s4: Current y coordinate
    #   s5: Flag indicating if any updates occurred

    vpsh s0..s5 # Save registers

    cea a0, 0, WFC_STRUCT.SIZE
    mov s0, a0 # Pointer to WFC_STRUCT
    lde u32t, s1, WFC_STRUCT._WIDTH
    lde u32t, s2, WFC_STRUCT._HEIGHT
    mov s3, 0 # Initialize current x coordinate
    mov s4, 0 # Initialize current y coordinate
    mov s5, 0 # Initialize flag indicating if any updates occurred

    @y_loop:
        cmp gte, s4, s2
        jtr @done+

        @x_loop:
            cmp gte, s3, s1
            jtr @next_row+

            # Call propagate_constraints for the current cell
            mov a0, s0 # Pointer to WFC_STRUCT
            mov a1, s3 # Current x coordinate
            mov a2, s4 # Current y coordinate
            cal .propagate_constraints
            cmp eq, a0, 1
            mvc s5, 1 # If any updates occurred, set flag to 1

            inc s3 # Move to the next x coordinate
            jmp @x_loop-

        @next_row:
            mov s3, 0 # Reset x coordinate to 0
            inc s4 # Move to the next y coordinate
            jmp @y_loop-
        
    @done:
    mov a0, s5 # Return 1 if any updates occurred, 0 otherwise
    vpop s0..s5 # Restore registers
    ret

sbmk "Propagate Until Stable"

.propagate_until_stable:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Maximum number of iterations to prevent infinite loops
    # Returns:
    #   a0: 1 if any neighboring cell's possible tiles were updated, 0 otherwise

    # Local variables:
    #   s0: Pointer to WFC_STRUCT
    #   s1: Maximum number of iterations
    #   s2: Iteration counter
    #   s3: Flag indicating if any updates occurred in the last iteration

    vpsh s0..s3 # Save registers

    # Initialize local variables
    cea a0, 0, WFC_STRUCT.SIZE
    mov s0, a0 # Pointer to WFC_STRUCT
    mov s1, a1 # Maximum number of iterations
    mov s2, 0 # Initialize iteration counter
    mov s3, 0 # Initialize flag indicating if any updates occurred in the last iteration

    @loop:
        cmp gte, s2, s1
        jtr @done+

        # Call propagate_all to propagate constraints for all cells
        mov a0, s0 # Pointer to WFC_STRUCT
        cal .propagate_all
        mov s3, a0 # Store the result (1 if any updates occurred, 0 otherwise)

        cmp eq, s3, 0
        jtr @done+ # If no updates occurred, exit the loop

        inc s2 # Increment iteration counter
        jmp @loop-

    @done:
    mov a0, s3 # Return 1 if any updates occurred, 0 otherwise
    vpop s0..s3 # Restore registers
    ret

sbmk "Get Min Entropy Cell"

.get_min_entropy_cell:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    # Returns:
    #   a0: x coordinate of the cell with minimum entropy
    #   a1: y coordinate of the cell with minimum entropy
    #   a2: Minimum entropy value (number of possible tiles)
    #   a3: Number of cells with the same minimum entropy (for tie-breaking)

    # Local variables:
    #   s0: Pointer to grid data (array of WFC_CELL_STRUCT)
    #   s1: Width of the grid
    #   s2: Height of the grid
    #   s3: Number of cells in the grid
    #   s4: Current index
    #   s5: Minimum entropy value found so far
    #   s6: Index of the cell with minimum entropy
    #   s7: Count of cells with the same minimum entropy (for tie-breaking)

    vpsh s0..s7 # Save registers

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, s0, WFC_STRUCT._DATA_PTR
    lde u32t, s1, WFC_STRUCT._WIDTH
    lde u32t, s2, WFC_STRUCT._HEIGHT
    mov s3, s1 # Number of cells in the grid
    mul s3, s2 # width * height = total cells
    mov s4, 0 # Initialize current index
    mov s5, 0xFFFF # That is way more than anything possible
    mov s6, -1 # Initialize index of the cell with minimum entropy
    mov s7, 0 # Initialize count of cells with the same minimum entropy

    @loop:
        cmp gte, s4, s3
        jtr @done+

        # Get pointer to the current cell
        cea s0, s4, WFC_CELL_STRUCT.SIZE

        # Check if the cell is collapsed
        lde u8t, t1, WFC_CELL_STRUCT._COLLAPSED
        cmp eq, t1, 1
        jtr @next_cell+ # Skip if the cell is collapsed

        # Count the number of possible tiles (entropy)
        lde u32t, t2, WFC_CELL_STRUCT._POSSIBLE_TILES
        ppc t3, t2 # Count the number of set bits in the bitset

        # Update minimum entropy and index if necessary
        cmp eq, t3, s5
        mov t0, 0 # If not equal, do not increment count of cells with the same minimum entropy
        mvc t0, 1 # If equal, increment count of cells with the same minimum entropy
        add s7, t0 # Update count of cells with the same minimum entropy
        cmp gte, t3, s5
        jtr @next_cell+ # Skip if current entropy is not less than minimum found so far

        # Update minimum entropy and index
        mov s5, t3 # Update minimum entropy
        mov s6, s4 # Update index of the cell with minimum entropy
        mov s7, 1 # Update count of cells with the same minimum entropy

        @next_cell:
            inc s4 # Increment current index
            jmp @loop-

    @done:
    mov a2, s5 # Return minimum entropy value
    cmp eq, s6, -1
    jtr @no_cell_found+
    # Calculate x and y coordinates of the cell with minimum entropy
    mov a0, s6 # Index of the cell with minimum entropy
    mod a0, s1 # x coordinate = index % width
    mov a1, s6 # Index of the cell with minimum entropy
    div a1, s1 # y coordinate = index / width
    jmp @done_return+

    @no_cell_found:
    # If no cell found, return -1 for x and y coordinates
    mov a0, -1 # x coordinate
    mov a1, -1 # y coordinate
    mov a3, 0 # No cells with minimum entropy

    @done_return:
    vpop s0..s7 # Restore registers
    ret

sbmk "Select Cell With Entropy"

.select_cell_with_entropy:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Entropy value to match
    #   a2: Offset for tie-breaking (0 for first match, 1 for second match, etc.)
    # Returns:
    #   a0: x coordinate of the selected cell
    #   a1: y coordinate of the selected cell

    # Local variables:
    #   s0: Pointer to grid data (array of WFC_CELL_STRUCT)
    #   s1: Width of the grid
    #   s2: Height of the grid
    #   s3: Number of cells in the grid
    #   s4: Current index
    #   s5: Entropy value to match
    #   s6: Skip count left for tie-breaking

    vpsh s0..s6 # Save registers

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, s0, WFC_STRUCT._DATA_PTR
    lde u32t, s1, WFC_STRUCT._WIDTH
    lde u32t, s2, WFC_STRUCT._HEIGHT
    mov s3, s1 # Number of cells in the grid
    mul s3, s2 # width * height = total cells
    mov s4, 0 # Initialize current index
    mov s5, a1 # Entropy value to match
    mov s6, a2 # Initialize skip count left for tie-breaking

    # Loop through all cells to find the one with the specified entropy
    @loop:
        cmp gte, s4, s3
        jtr @not_found+

        # Get pointer to the current cell
        cea s0, s4, WFC_CELL_STRUCT.SIZE
        # Check if the cell is collapsed
        lde u8t, t1, WFC_CELL_STRUCT._COLLAPSED
        cmp eq, t1, 1
        jtr @next_cell+ # Skip if the cell is collapsed

        # Count the number of possible tiles (entropy)
        lde u32t, t2, WFC_CELL_STRUCT._POSSIBLE_TILES
        ppc t3, t2 # Count the number of set bits in the bitset
        cmp neq, t3, s5
        jtr @next_cell+ # Skip if the entropy does not match

        # If the entropy matches, check if we need to skip this cell for tie-breaking
        cmp eq, s6, 0
        jtr @found_cell+ # If no skips left, we found the cell
        dec s6 # Decrement skip count
        jmp @next_cell+

        @next_cell:
            inc s4 # Increment current index
            jmp @loop-

    @found_cell:
    # Calculate x and y coordinates of the selected cell
    mov a0, s4 # Index of the selected cell
    mod a0, s1 # x coordinate = index % width
    mov a1, s4 # Index of the selected cell
    div a1, s1 # y coordinate = index / width
    jmp @done_return+

    @not_found:
    # If no cell found, return -1 for x and y coordinates
    mov a0, -1 # x coordinate
    mov a1, -1 # y coordinate
    
    @done_return:
    vpop s0..s6 # Restore registers
    ret

sbmk "Find All Cells With Minimum Entropy"

.find_all_cells_with_min_entropy:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Pointer to an array to store the indices of cells with minimum entropy
    #   a2: Maximum number of indices to store in the array
    # Returns:
    #   a0: Minimum entropy value (number of possible tiles)
    #   a1: Number of cells with the same minimum entropy

    # Local variables:
    #   s0: Pointer to grid data (array of WFC_CELL_STRUCT)
    #   s1: Width of the grid
    #   s2: Height of the grid
    #   s3: Number of cells in the grid
    #   s4: Current index
    #   s5: Minimum entropy value found so far
    #   s6: Count of cells with the same minimum entropy
    #   s7: Pointer to the output array for storing indices of cells with minimum entropy
    #   s8: Maximum number of indices to store in the output array

    vpsh s0..s8 # Save registers

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, s0, WFC_STRUCT._DATA_PTR
    lde u32t, s1, WFC_STRUCT._WIDTH
    lde u32t, s2, WFC_STRUCT._HEIGHT
    mov s3, s1 # Number of cells in the grid
    mul s3, s2 # width * height = total cells
    mov s4, 0 # Initialize current index
    mov s5, 0xFFFF # That is way more than anything possible
    mov s6, 0 # Initialize count of cells with the same minimum entropy
    mov s7, a1 # Load pointer to the output array
    mov s8, a2 # Load maximum number of indices to store

    @loop:
        cmp gte, s4, s3
        jtr @done+

        # Get pointer to the current cell
        cea s0, s4, WFC_CELL_STRUCT.SIZE

        # Check if the cell is collapsed
        lde u8t, t1, WFC_CELL_STRUCT._COLLAPSED
        cmp eq, t1, 1
        jtr @next_cell+ # Skip if the cell is collapsed

        # Count the number of possible tiles (entropy)
        lde u32t, t2, WFC_CELL_STRUCT._POSSIBLE_TILES
        ppc t3, t2 # Count the number of set bits in the bitset

        # Update minimum entropy and index if necessary
        cmp eq, t3, s5
        jtr @store_index+ # If equal, store the index of the cell with the same minimum entropy
        cmp gte, t3, s5
        jtr @next_cell+ # Skip if current entropy is not less than minimum found so far

        # Update minimum entropy and index
        mov s5, t3 # Update minimum entropy
        mov s6, 0 # Reset count of cells with the same minimum entropy

        @store_index:
            mov t0, s6 # Index of the next cell with minimum entropy to store
            inc s6 # Increment count of cells with the same minimum entropy
            cmp gte, t0, s8
            jtr @next_cell+ # Skip if we have reached the maximum number of indices to store
            # Store the index of the cell with minimum entropy in the output array
            cea s7, t0, 2 # Each index is 2 bytes (u16)
            ste u16t, 0, s4 # Store the current index in the output

        @next_cell:
            inc s4 # Increment current index
            jmp @loop-

    @done:
    mov a0, s5 # Return minimum entropy value
    mov a1, s6 # Return number of cells with the same minimum entropy

    vpop s0..s8 # Restore registers
    ret

bmk "Main"

Main:
    # Main entry point for the program
    # Initialize WFC_STRUCT and start the WFC algorithm

def WIDTH 10
def HEIGHT 10
def CELL_COUNT (WIDTH * HEIGHT)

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

sbmk "Draw Cell Options"

def LINE_WIDTH 3
def BORDER_WIDTH 2

draw_cell_options:
    # Arguments:
    #   a0: X-coordinate of the cell
    #   a1: Y-coordinate of the cell
    #   a2: Bitset of possible tiles for the cell
    # Draw a pattern based on the possible tiles for the cell
    # Corners tiles color in their respective corners
    # 3-way tiles color in the center of their respective sides
    # Vertical and horizontal tiles color in a horizontal or vertical line in the center of the cell
    # Empty tiles add a gray border around the cell

    # Local variables:
    #   s0: X-coordinate of the cell
    #   s1: Y-coordinate of the cell
    #   s2: Bitset of possible tiles for the cell
    vpsh s0..s2 # Save registers

    mov s0, a0 # X-coordinate of the cell
    mov s1, a1 # Y-coordinate of the cell
    mov s2, a2 # Bitset of possible tiles for the cell
    mov t15, 1<<1 # Bitmask for tile 1 (NE) (empty is done at the end)
    mov a2, BLOCK_SIZE # Width of the square
    mov a3, BLOCK_SIZE # Height of the square
    mov a4, 255 # Filled color (1)

    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw NE tile in the top-right corner
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    add a0, (2 * BLOCK_SIZE) # Move to the right corner
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    syscall SYS_DRAW_RECT

    @next_tile:
    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw SE tile in the bottom-right corner
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    add a0, (2 * BLOCK_SIZE) # Move to the right corner
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    add a1, (2 * BLOCK_SIZE) # Move to the bottom corner
    syscall SYS_DRAW_RECT

    @next_tile:
    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw SW tile in the bottom-left corner
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    add a1, (2 * BLOCK_SIZE) # Move to the bottom corner
    syscall SYS_DRAW_RECT

    @next_tile:
    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw NW tile in the top-left corner
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    syscall SYS_DRAW_RECT

    @next_tile:
    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw NS line in the center of the cell
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    add a0, BLOCK_SIZE # Move to the center of the cell
    add a0, ((BLOCK_SIZE - LINE_WIDTH) / 2) # Center the line horizontally
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    add a1, BLOCK_SIZE # Move to the center of the cell
    mov a2, LINE_WIDTH # Width of the line
    mov a3, BLOCK_SIZE # Height of the line
    syscall SYS_DRAW_RECT
    
    @next_tile:
    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw EW line in the center of the cell
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    add a0, BLOCK_SIZE # Move to the center of the cell
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    add a1, BLOCK_SIZE # Move to the center of the cell
    add a1, ((BLOCK_SIZE - LINE_WIDTH) / 2) # Center the line vertically
    mov a2, BLOCK_SIZE # Width of the line
    mov a3, LINE_WIDTH # Height of the line
    syscall SYS_DRAW_RECT

    @next_tile:
    mov a2, BLOCK_SIZE # Width of the square
    mov a3, BLOCK_SIZE # Height of the square

    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw NSE tile in the right center of the cell
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    add a0, (2 * BLOCK_SIZE) # Move to the right center of the cell
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    add a1, BLOCK_SIZE # Move to the center of the cell
    syscall SYS_DRAW_RECT

    @next_tile:
    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw SEW tile in the bottom center of the cell
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    add a0, BLOCK_SIZE # Move to the center of the cell
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    add a1, (2 * BLOCK_SIZE) # Move to the bottom center of the cell
    syscall SYS_DRAW_RECT

    @next_tile:
    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw NSW tile in the left center of the cell
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    add a1, BLOCK_SIZE # Move to the center of the cell
    syscall SYS_DRAW_RECT

    @next_tile:
    mov t14, t15
    sll t15, 1 # Prepare bitmask for next tile
    and t14, s2 # Check if tile is possible
    cmp eq, t14, 0
    jtr @next_tile+ # If not possible, skip to next tile
    # Draw NEW tile in the top center of the cell
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    add a0, BLOCK_SIZE # Move to the center of the cell
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    syscall SYS_DRAW_RECT

    @next_tile:
    # Draw a gray border around the cell if the empty tile is possible
    mov a4, 127 # Gray color (0-255)
    mov t14, 1
    and t14, s2 # Check if tile 0 (empty) is possible
    cmp eq, t14, 0
    jtr @done+ # If not possible, skip drawing the border
    mov a0, s0 # X-coordinate of the cell
    mul a0, IMAGE_WIDTH # Scale X-coordinate by image width
    mov t14, a0
    mov a1, s1 # Y-coordinate of the cell
    mul a1, IMAGE_HEIGHT # Scale Y-coordinate by image height
    mov t15, a1
    # Draw top border
    mov a2, IMAGE_WIDTH # Width of the border
    mov a3, BORDER_WIDTH # Height of the border
    syscall SYS_DRAW_RECT
    # Draw left border
    mov a2, BORDER_WIDTH # Width of the border
    mov a3, IMAGE_HEIGHT # Height of the border
    syscall SYS_DRAW_RECT
    # Draw bottom border
    mov a0, t14 # X-coordinate of the cell
    mov a1, t15 # Y-coordinate of the cell
    add a1, (IMAGE_HEIGHT - BORDER_WIDTH) # Move to the bottom border
    mov a2, IMAGE_WIDTH # Width of the border
    mov a3, BORDER_WIDTH # Height of the border
    syscall SYS_DRAW_RECT
    # Draw right border
    mov a0, t14 # X-coordinate of the cell
    add a0, (IMAGE_WIDTH - BORDER_WIDTH) # Move to the right border
    mov a1, t15 # Y-coordinate of the cell
    mov a2, BORDER_WIDTH # Width of the border
    mov a3, IMAGE_HEIGHT # Height of the border
    syscall SYS_DRAW_RECT

    @done:
    vpop s0..s2 # Restore registers
    ret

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
            jmp @draw_options+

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

            @draw_options:
                # Draw the possible tile options for the cell
                mov a0, s0 # X-coordinate
                mov a1, s1 # Y-coordinate
                mov a2, s3 # Bitset of possible tiles
                cal draw_cell_options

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
    cmp eq, a0, 'P' # Check if the 'P' key was pressed
    jtr @propagate+
    cmp eq, a0, 'R' # Check if the 'R' key was pressed
    jtr @reset+
    cmp eq, a0, 'C' # Check if the 'C' key was pressed
    jtr @collapse+
    cmp eq, a0, ' ' # Check if the spacebar was pressed
    jtr @collapse_propagate+

    jmp @done+

    @reset:
        # Reset the grid
        mov a0, wfc_data
        cal WFC.reset
        jmp @done+

    @collapse:
        # Collapse a random cell with minimal entropy
        cal collapse
        jmp @done+

    @collapse_propagate:
        # Collapse a random cell with minimal entropy and propagate constraints
        cal collapse
        cal propagate
        jmp @done+

    @propagate:
        # Propagate constraints until stable or maximum iterations reached
        cal propagate
        jmp @done+

    @not_pressed:
    @done:
    exit
