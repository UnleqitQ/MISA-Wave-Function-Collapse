# Wave Function Collapse Algorithm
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
    res u8t (16 - (($ - WFC_TILE_STRUCT) & 0xF)) # Padding to align to 16 bytes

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
    # Constants
    # Flags
    def .FLAG_COLLAPSED 0
    def .FLAG_DIRTY 1
    # Flag masks
    def .FLAG_COLLAPSED_MASK (1 << .FLAG_COLLAPSED)
    def .FLAG_DIRTY_MASK (1 << .FLAG_DIRTY)
    # Default values
    def .DEFAULT_FLAGS (.FLAG_DIRTY_MASK) # Default flags for a cell (not collapsed, dirty)

    # Members
    .flags: emb u8t 0 # Flags for the cell (collapsed, dirty, etc.)
    .tile: emb u8t 0 # Index of the selected tile if the cell is collapsed
    .possible_tiles: emb u32t 0 # Bitset representing possible tiles for the cell

    # Offsets
    def ._FLAGS (.flags - WFC_CELL_STRUCT)
    def ._TILE (.tile - WFC_CELL_STRUCT)
    def ._POSSIBLE_TILES (.possible_tiles - WFC_CELL_STRUCT)

    def .SIZE ($ - WFC_CELL_STRUCT)

sbmk "Wave Function Collapse"

WFC_STRUCT:
    # Members
    .width: emb u32t 0 # Width of the grid
    .height: emb u32t 0 # Height of the grid
    .tile_count: emb u32t 0 # Number of tiles
    .data_ptr: emb u32t 0 # Pointer to the grid data (array of WFC_CELL_STRUCT)
    .tiles_ptr: emb u32t 0 # Pointer to the tiles data (array of WFC_TILE_STRUCT)

    # Offsets
    def ._WIDTH (.width - WFC_STRUCT)
    def ._HEIGHT (.height - WFC_STRUCT)
    def ._TILE_COUNT (.tile_count - WFC_STRUCT)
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
    #   a5: Number of tiles

    cea a0, 0, WFC_STRUCT.SIZE
    ste u32t, WFC_STRUCT._WIDTH, a1
    ste u32t, WFC_STRUCT._HEIGHT, a2
    ste u32t, WFC_STRUCT._TILES_PTR, a3
    ste u32t, WFC_STRUCT._DATA_PTR, a4
    ste u32t, WFC_STRUCT._TILE_COUNT, a5

    ret

sbmk "Reset"

.reset:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    # Resets all cells in the grid to their initial state (not collapsed, all tiles possible)

    # Load grid dimensions and data pointer
    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t1, WFC_STRUCT._DATA_PTR
    lde u32t, t2, WFC_STRUCT._WIDTH
    lde u32t, t3, WFC_STRUCT._HEIGHT
    lde u32t, t4, WFC_STRUCT._TILE_COUNT

    # Generate bitset with all tiles possible
    mov t0, 0 # Initialize bitset
    not t0 # Set all bits to 1 (all tiles possible)
    sll t0, t4 # Shift left to clear bits beyond TILE_COUNT
    not t0 # Invert to get the correct bitset for TILE_COUNT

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
        ste u8t, WFC_CELL_STRUCT._FLAGS, WFC_CELL_STRUCT.DEFAULT_FLAGS # Reset flags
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

sbmk "Set Tile Compatibility"

.set_tile_compatibilities:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Index of the tile
    #   a2: Direction (0 = North, 1 = East, 2 = South, 3 = West)
    #   a3: Bitset of compatible tiles in the specified direction

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._TILES_PTR
    cea t0, a1, WFC_TILE_STRUCT.SIZE
    cmp eq, a2, 0
    jtr @north+

    cmp eq, a2, 1
    jtr @east+

    cmp eq, a2, 2
    jtr @south+

    cmp eq, a2, 3
    jtr @west+

    # Default case (should not happen)
    ret

    @north:
        ste u32t, WFC_TILE_STRUCT._COMPATIBLE_NORTH, a3
        ret

    @east:
        ste u32t, WFC_TILE_STRUCT._COMPATIBLE_EAST, a3
        ret

    @south:
        ste u32t, WFC_TILE_STRUCT._COMPATIBLE_SOUTH, a3
        ret

    @west:
        ste u32t, WFC_TILE_STRUCT._COMPATIBLE_WEST, a3
        ret

sbmk "Set Tile Compatibilities"

.set_tile_compatibilities_all:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Index of the tile
    #   a2: Bitset of compatible tiles in the north direction
    #   a3: Bitset of compatible tiles in the east direction
    #   a4: Bitset of compatible tiles in the south direction
    #   a5: Bitset of compatible tiles in the west direction

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._TILES_PTR
    cea t0, a1, WFC_TILE_STRUCT.SIZE
    ste u32t, WFC_TILE_STRUCT._COMPATIBLE_NORTH, a2
    ste u32t, WFC_TILE_STRUCT._COMPATIBLE_EAST, a3
    ste u32t, WFC_TILE_STRUCT._COMPATIBLE_SOUTH, a4
    ste u32t, WFC_TILE_STRUCT._COMPATIBLE_WEST, a5
    ret

sbmk "Set Tile Weight"

.set_tile_weight:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Index of the tile
    #   a2: Weight of the tile (float)

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._TILES_PTR
    cea t0, a1, WFC_TILE_STRUCT.SIZE
    ste f32t, WFC_TILE_STRUCT._WEIGHT, a2

    ret

sbmk "Add Compatibility"

.add_compatibility:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Index of the first tile
    #   a2: Index of the second tile
    #   a3: Direction relative to the first tile

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._TILES_PTR
    add t0, WFC_TILE_STRUCT._COMPATIBLE
    
    mov t3, a3 # Store the direction in t3
    sll t3, 2 # Multiply direction by 4 to get the correct offset for the compatibility bitset
    cea t0, a1, WFC_TILE_STRUCT.SIZE
    lde u32t, t1, t3
    mov t2, 1
    sll t2, a2 # Create bitmask for the second tile
    orr t1, t2 # Add the second tile to the compatibility bitset
    ste u32t, t3, t1 # Store the updated compatibility bitset

    mov t3, 3
    xor t3, a3 # Get the opposite direction
    sll t3, 2 # Multiply opposite direction by 4 to get the correct offset for the compatibility bitset
    cea t0, a2, WFC_TILE_STRUCT.SIZE
    lde u32t, t1, t3
    mov t2, 1
    sll t2, a1 # Create bitmask for the first tile
    orr t1, t2 # Add the first tile to the compatibility bitset
    ste u32t, t3, t1 # Store the updated compatibility bitset

    ret

sbmk "Remove Compatibility"

.remove_compatibility:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Index of the first tile
    #   a2: Index of the second tile
    #   a3: Direction relative to the first tile

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._TILES_PTR
    add t0, WFC_TILE_STRUCT._COMPATIBLE
    
    mov t3, a3 # Store the direction in t3
    sll t3, 2 # Multiply direction by 4 to get the correct offset for the compatibility bitset
    cea t0, a1, WFC_TILE_STRUCT.SIZE
    lde u32t, t1, t3
    mov t2, 1
    sll t2, a2 # Create bitmask for the second tile
    not t2 # Invert to create a mask for removal
    and t1, t2 # Remove the second tile from the compatibility bitset
    ste u32t, t3, t1 # Store the updated compatibility bitset

    mov t3, 3
    xor t3, a3 # Get the opposite direction
    sll t3, 2 # Multiply opposite direction by 4 to get the correct offset for the compatibility bitset
    cea t0, a2, WFC_TILE_STRUCT.SIZE
    lde u32t, t1, t3
    mov t2, 1
    sll t2, a1 # Create bitmask for the first tile
    not t2 # Invert to create a mask for removal
    and t1, t2 # Remove the first tile from the compatibility bitset
    ste u32t, t3, t1 # Store the updated compatibility bitset

    ret

sbmk "Get Cell Data"

.get_cell_data:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: x coordinate of the cell
    #   a2: y coordinate of the cell
    # Returns:
    #   a0: Flags of the cell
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
    lde u8t, a0, WFC_CELL_STRUCT._FLAGS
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

sbmk "Sum Weights"

.sum_weights:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Bitset of tiles to sum weights for
    # Returns:
    #   a0: Sum of weights of the tiles in the bitset

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._TILES_PTR
    lde u32t, t1, WFC_STRUCT._TILE_COUNT

    mov t2, 0.0 # Sum of weights
    mov t3, 0 # Tile index
    
    @loop:
        cmp gte, t3, t1
        jtr @done+

        # Check if the tile is in the bitset
        mov t4, 1
        sll t4, t3
        and t4, a1
        cmp eq, t4, 0
        jtr @next_tile+

        # Load weight of the tile and add to sum
        cea t0, t3, WFC_TILE_STRUCT.SIZE
        lde f32t, t5, WFC_TILE_STRUCT._WEIGHT
        fadd t2, t5

        @next_tile:
            inc t3 # Move to the next tile index
            jmp @loop-

    @done:
    mov a0, t2 # Return sum of weights
    ret

sbmk "Select Random Tile"

.select_random_tile:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Bitset of possible tiles
    # Returns:
    #   a0: Index of the randomly selected tile

    mov t6, a0 # Save pointer to WFC_STRUCT
    cal .sum_weights # Get sum of weights of possible tiles
    mov t0, a0 # Store sum of weights
    mov a0, t6 # Restore pointer to WFC_STRUCT

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t1, WFC_STRUCT._TILES_PTR
    lde u32t, t2, WFC_STRUCT._TILE_COUNT
    
    frnd t3, 0.0, t0 # Generate random float in [0, sum of weights)

    mov t4, 0 # Tile index

    mov a0, -1 # Default return value if no tile is selected

    @loop:
        cmp gte, t4, t2
        jtr @done+

        # Check if the tile is in the bitset
        mov t6, 1
        sll t6, t4
        and t6, a1
        cmp eq, t6, 0
        jtr @next_tile+

        # Load weight of the tile
        cea t1, t4, WFC_TILE_STRUCT.SIZE
        lde f32t, t7, WFC_TILE_STRUCT._WEIGHT

        # Check if the random value falls within this tile's weight range
        cmp flt, t3, t7
        jtr @selected_tile+
        
        # Subtract the weight from the random value and continue
        fsub t3, t7

        @next_tile:
            inc t4 # Move to the next tile index
            jmp @loop-

    @selected_tile:
    mov a0, t4 # Return the selected tile index
    jmp @done+

    @done:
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
    #   s6: Bitset of possible tiles for the cell
    #   s7: Flags of the cell 

    vpsh s0..s7 # Save registers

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
    lde u8t, s7, WFC_CELL_STRUCT._FLAGS # Check the flags of the cell
    mov t0, s7
    and t0, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Check if the cell is already collapsed
    cmp neq, t0, 0
    jtr @already_collapsed+

    # Count the number of possible tiles
    lde u32t, t0, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset
    mov s6, t0 # Store possible tiles bitset
    ppc s4, t0 # Count the number of set bits in the bitset

    # If there are no possible tiles, return 0
    cmp eq, s4, 0
    jtr @no_possible_tiles+

    cmp eq, s4, 1
    jtr @one_possible_tile+

    # Randomly select a tile index from the possible tiles
    mov a0, s0 # Pointer to WFC_STRUCT
    mov a1, s6 # Bitset of possible tiles
    psh ea # Push ea
    cal .select_random_tile # Call select_random_tile to get a random tile index
    pop ea # Pop ea
    mov s5, a0 # Store the selected tile index
    mov t3, 1
    sll t3, s5 # Create bitmask for the selected tile

    # Store the updated bitset with only the selected tile
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t3 # Update possible tiles to only the selected tile
    ste u8t, WFC_CELL_STRUCT._TILE, s5 # Store the selected tile index
    orr s7, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Set the collapsed flag
    orr s7, WFC_CELL_STRUCT.FLAG_DIRTY_MASK # Set the dirty flag
    ste u8t, WFC_CELL_STRUCT._FLAGS, s7 # Update the flags of the cell
    mov a0, 1 # Return 1 to indicate successful collapse
    jmp @done+

    @one_possible_tile:
    # If there is exactly one possible tile, collapse the cell to that tile
    lde u32t, t0, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset
    ctz s5, t0 # Count trailing zeros to find the index of the only set bit
    ste u8t, WFC_CELL_STRUCT._TILE, s5 # Store the selected tile index
    orr s7, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Set the collapsed flag
    # No need to set the dirty flag here, as the possible tiles bitset is not changed (it still has the same single tile).
    ste u8t, WFC_CELL_STRUCT._FLAGS, s7 # Update the flags of the cell
    mov a0, 1 # Return 1 to indicate successful collapse
    jmp @done+

    @already_collapsed:
    mov a0, 0 # Return 0 to indicate the cell was already collapsed
    jmp @done+

    @no_possible_tiles:
    mov a0, 0 # Return 0 to indicate no possible tiles
    jmp @done+

    @done:
    vpop s0..s7 # Restore registers
    ret

sbmk "Quick Collapse Cell"

.quick_collapse_cell:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: x coordinate of the cell
    #   a2: y coordinate of the cell
    # Returns:
    #   a0: 1 if the cell was successfully collapsed, 0 if it was already collapsed, out of bounds, or had not exactly one possible tile

    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, t0, WFC_STRUCT._WIDTH
    lde u32t, t1, WFC_STRUCT._DATA_PTR

    # Get pointer to the cell
    mov t2, a2 # y coordinate
    mul t2, t0 # y * width
    add t2, a1 # y * width + x
    mul t2, WFC_CELL_STRUCT.SIZE # index * size of cell struct
    add t2, t1 # pointer to the cell
    cea t2, 0, WFC_CELL_STRUCT.SIZE # pointer to the cell struct
    lde u8t, t3, WFC_CELL_STRUCT._FLAGS # Load flags of the cell
    mov t4, t3
    and t4, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Check if the cell is already collapsed
    cmp neq, t4, 0
    jtr @already_collapsed+

    # Load possible tiles bitset
    lde u32t, t4, WFC_CELL_STRUCT._POSSIBLE_TILES
    ppc t5, t4 # Count the number of set bits in the bitset
    cmp neq, t5, 1 # Check if there is exactly one possible tile
    jtr @not_one_possible_tile+
    # Find the index of the only possible tile
    ctz t6, t4 # Count trailing zeros to find the index of the only set bit
    ste u8t, WFC_CELL_STRUCT._TILE, t6 # Store the selected tile index
    orr t3, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Set the collapsed flag
    # Quick collapse does not change the possible tiles bitset, so it does not get marked as dirty.
    ste u8t, WFC_CELL_STRUCT._FLAGS, t3 # Update the flags of the cell
    mov a0, 1 # Return 1 to indicate successful collapse
    jmp @done+

    @already_collapsed:
    mov a0, 0 # Return 0 to indicate the cell was already collapsed
    jmp @done+

    @not_one_possible_tile:
    mov a0, 0 # Return 0 to indicate not exactly one possible tile
    jmp @done+

    @done:
    ret

sbmk "Quick Collapse All"

.quick_collapse_all:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    # Returns:
    #   a0: Number of cells successfully collapsed

    # Local variables:
    #   s0: Pointer to WFC_STRUCT
    #   s1: Width of the grid
    #   s2: Height of the grid
    #   s3: Current y coordinate
    #   s4: Current x coordinate
    #   s5: Count of successfully collapsed cells

    vpsh s0..s5 # Save registers

    mov s0, a0 # Pointer to WFC_STRUCT
    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, s1, WFC_STRUCT._WIDTH
    lde u32t, s2, WFC_STRUCT._HEIGHT
    mov s5, 0 # Initialize count of successfully collapsed cells

    mov s3, 0 # Initialize y coordinate
    @outer_loop:
        cmp gte, s3, s2
        jtr @done+

        mov s4, 0 # Initialize x coordinate
        @inner_loop:
            cmp gte, s4, s1
            jtr @next_row+

            # Attempt to quick collapse the cell at (s4, s3)
            mov a0, s0 # Pointer to WFC_STRUCT
            mov a1, s4 # x coordinate
            mov a2, s3 # y coordinate
            cal .quick_collapse_cell
            add s5, a0 # Increment count if the cell was successfully collapsed
            inc s4 # Move to the next x coordinate
            jmp @inner_loop-
        @next_row:
        inc s3 # Move to the next y coordinate
        jmp @outer_loop-

    @done:
    mov a0, s5 # Return the count of successfully collapsed cells
    vpop s0..s5 # Restore registers
    ret

sbmk "Build Combined Bitset"

.combine_bitsets:
    # Arguments:
    #   a0: Pointer to WFC_TILE_STRUCT array
    #   a1: Bitset of possible tiles for the cell
    #   a2: Number of tiles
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
        cmp gte, t4, a2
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

sbmk "Push Change"

.push_change:
    # This function is designed in a way that it can be easily called from the propagate_constraints function
    # Arguments:
    #   a1: x coordinate of the cell
    #   a2: y coordinate of the cell
    #   a3: Width of the grid
    #   a7: Pointer to the new changes list (array of u32t) to store coordinates of cells that were updated (or 0 if no list is provided)
    #   a8: Counter for the new changes list (number of cells updated)
    #   a9: Maximum size of the new changes list
    # Returns:
    #   a8: Updated counter for the new changes list (number of cells updated)

    # Test if the new changes list pointer is null
    cmp eq, a7, 0
    jtr @no_list+

    # Check if the new changes list is full
    cmp gte, a8, a9
    jtr @list_full+

    # Calculate index in the changes list
    cea a7, a8, 4 # Each entry is 4 bytes (u32t)
    # Store the packed coordinates (y * width + x) in the changes list
    mov t0, a2 # y coordinate
    mul t0, a3 # y * width
    add t0, a1 # y * width + x
    ste u32t, 0, t0 # Store the packed coordinates in the changes list

    inc a8 # Increment counter for the new changes list
    ret

    @list_full:
    mov a8, a9 # Set counter to maximum size to indicate the list is full
    inc a8 # Increment counter over the maximum size to indicate overflow (this way the caller can detect that the list is incomplete)
    ret

    @no_list:
    ret

sbmk "Propagate Constraints"

.propagate_constraints:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: x coordinate of the cell
    #   a2: y coordinate of the cell
    #   a7: Pointer to the new changes list (array of u32t) to store coordinates of cells that were updated
    #   a8: Counter for the new changes list (number of cells updated)
    #   a9: Maximum size of the new changes list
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
    #   s13: Number of tiles

    vpsh s0..s13 # Save registers

    cea a0, 0, WFC_STRUCT.SIZE
    mov s0, a0 # Pointer to WFC_STRUCT
    mov s1, a1 # X coordinate of the cell
    mov s2, a2 # Y coordinate of the cell
    lde u32t, s3, WFC_STRUCT._WIDTH
    lde u32t, s4, WFC_STRUCT._HEIGHT
    lde u32t, s5, WFC_STRUCT._DATA_PTR
    lde u32t, s6, WFC_STRUCT._TILES_PTR
    lde u32t, s13, WFC_STRUCT._TILE_COUNT

    # Get pointer to the cell
    mov t1, a2 # y coordinate
    mul t1, s3 # y * width
    add t1, a1 # y * width + x
    mul t1, WFC_CELL_STRUCT.SIZE # index * size of cell struct
    add t1, s5 # pointer to the cell
    mov s7, t1 # Pointer to the cell
    cea s7, 0, WFC_CELL_STRUCT.SIZE # pointer to the cell struct

    lde u8t, t1, WFC_CELL_STRUCT._FLAGS # Load flags of the cell
    mov t0, t1
    and t0, WFC_CELL_STRUCT.FLAG_DIRTY_MASK # Check if the cell is dirty
    cmp eq, t0, 0
    mov a0, 0 # Initialize return value to 0 (no updates)
    jtr @not_dirty+ # If the cell is not dirty, no need to propagate constraints
    
    # Unset the dirty flag for the cell
    and t1, ~WFC_CELL_STRUCT.FLAG_DIRTY_MASK
    ste u8t, WFC_CELL_STRUCT._FLAGS, t1 # Update the flags

    lde u32t, s8, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset
    mov a0, s6 # Pointer to tiles data
    mov a1, s8 # Bitset of possible tiles for the cell
    mov a2, s13 # Number of tiles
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
    lde u8t, t3, WFC_CELL_STRUCT._FLAGS # Check if the north neighbor is collapsed
    mov t1, t3
    and t1, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK
    cmp neq, t1, 0
    jtr @skip_north+
    lde u32t, t1, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset of the north neighbor
    mov t2, t1 # Store original possible tiles bitset
    and t1, s9 # Apply the combined bitset for NORTH
    cmp eq, t1, t2 # Check if the possible tiles did not change
    jtr @skip_north+
    ppc t0, t1 # Count the number of possible tiles after applying constraints
    cmp neq, t0, 1 # Check if there is more than one possible tile left
    jtr @no_quick_collapse+
    # If there is exactly one possible tile left, quick collapse the neighbor cell
    ctz t0, t1 # Count trailing zeros to find the index of the only set bit
    ste u8t, WFC_CELL_STRUCT._TILE, t0 # Store the selected tile index
    orr t3, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Set the collapsed flag for the neighbor
    @no_quick_collapse:
    mov a0, 1 # If changed, set return value to 1 (update occurred)
    mov t4, t3
    and t4, WFC_CELL_STRUCT.FLAG_DIRTY_MASK
    orr t3, WFC_CELL_STRUCT.FLAG_DIRTY_MASK # Set the dirty flag for the north neighbor
    ste u8t, WFC_CELL_STRUCT._FLAGS, t3 # Update the flags of the north neighbor
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t1
    cmp neq, t4, 0 # Check if the dirty flag was not already set
    jtr @skip_push_north+
    mov a1, s1 # x coordinate of the north neighbor
    mov a2, s2 # y coordinate of the north neighbor
    dec a2 # y - 1
    mov a3, s3 # width of the grid
    cal .push_change # Push the change to the new changes list (a7, a8, a9 are already set up)
    @skip_push_north:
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
    lde u8t, t3, WFC_CELL_STRUCT._FLAGS # Check if the east neighbor is collapsed
    mov t1, t3
    and t1, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK
    cmp neq, t1, 0
    jtr @skip_east+
    lde u32t, t1, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset of the east neighbor
    mov t2, t1 # Store original possible tiles bitset
    and t1, s10 # Apply the combined bitset for EAST
    cmp eq, t1, t2 # Check if the possible tiles did not change
    jtr @skip_east+
    ppc t0, t1 # Count the number of possible tiles after applying constraints
    cmp neq, t0, 1 # Check if there is more than one possible tile left
    jtr @no_quick_collapse+
    # If there is exactly one possible tile left, quick collapse the neighbor cell
    ctz t0, t1 # Count trailing zeros to find the index of the only set bit
    ste u8t, WFC_CELL_STRUCT._TILE, t0 # Store the selected tile index
    orr t3, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Set the collapsed flag for the neighbor
    @no_quick_collapse:
    mov t4, t3
    and t4, WFC_CELL_STRUCT.FLAG_DIRTY_MASK
    orr t3, WFC_CELL_STRUCT.FLAG_DIRTY_MASK # Set the dirty flag for the east neighbor
    ste u8t, WFC_CELL_STRUCT._FLAGS, t3 # Update the flags of the east neighbor
    mov a0, 1 # If changed, set return value to 1 (update occurred)
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t1
    cmp neq, t4, 0 # Check if the dirty flag was not already set
    jtr @skip_push_east+
    mov a1, s1 # x coordinate of the east neighbor
    inc a1 # x + 1
    mov a2, s2 # y coordinate of the east neighbor
    mov a3, s3 # width of the grid
    cal .push_change # Push the change to the new changes list (a7, a8, a9 are already set up)
    @skip_push_east:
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
    lde u8t, t3, WFC_CELL_STRUCT._FLAGS # Check if the south neighbor is collapsed
    mov t1, t3
    and t1, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK
    cmp neq, t1, 0
    jtr @skip_south+
    lde u32t, t1, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset of the south neighbor
    mov t2, t1 # Store original possible tiles bitset
    and t1, s11 # Apply the combined bitset for SOUTH
    cmp eq, t1, t2 # Check if the possible tiles did not change
    jtr @skip_south+
    ppc t0, t1 # Count the number of possible tiles after applying constraints
    cmp neq, t0, 1 # Check if there is more than one possible tile left
    jtr @no_quick_collapse+
    # If there is exactly one possible tile left, quick collapse the neighbor cell
    ctz t0, t1 # Count trailing zeros to find the index of the only set bit
    ste u8t, WFC_CELL_STRUCT._TILE, t0 # Store the selected tile index
    orr t3, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Set the collapsed flag for the neighbor
    @no_quick_collapse:
    mov t4, t3
    and t4, WFC_CELL_STRUCT.FLAG_DIRTY_MASK
    orr t3, WFC_CELL_STRUCT.FLAG_DIRTY_MASK # Set the dirty flag for the south neighbor
    ste u8t, WFC_CELL_STRUCT._FLAGS, t3 # Update the flags of the south neighbor
    mov a0, 1 # If changed, set return value to 1 (update occurred)
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t1
    cmp neq, t4, 0 # Check if the dirty flag was not already set
    jtr @skip_push_south+
    mov a1, s1 # x coordinate of the south neighbor
    mov a2, s2 # y coordinate of the south neighbor
    inc a2 # y + 1
    mov a3, s3 # width of the grid
    cal .push_change # Push the change to the new changes list (a7, a8, a9 are already set up)
    @skip_push_south:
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
    lde u8t, t3, WFC_CELL_STRUCT._FLAGS # Check if the west neighbor is collapsed
    mov t1, t3
    and t1, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK
    cmp neq, t1, 0
    jtr @skip_west+
    lde u32t, t1, WFC_CELL_STRUCT._POSSIBLE_TILES # Load possible tiles bitset of the west neighbor
    mov t2, t1 # Store original possible tiles bitset
    and t1, s12 # Apply the combined bitset for WEST
    cmp eq, t1, t2 # Check if the possible tiles did not change
    jtr @skip_west+
    ppc t0, t1 # Count the number of possible tiles after applying constraints
    cmp neq, t0, 1 # Check if there is more than one possible tile left
    jtr @no_quick_collapse+
    # If there is exactly one possible tile left, quick collapse the neighbor cell
    ctz t0, t1 # Count trailing zeros to find the index of the only set bit
    ste u8t, WFC_CELL_STRUCT._TILE, t0 # Store the selected tile index
    orr t3, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK # Set the collapsed flag for the neighbor
    @no_quick_collapse:
    mov t4, t3
    and t4, WFC_CELL_STRUCT.FLAG_DIRTY_MASK
    orr t3, WFC_CELL_STRUCT.FLAG_DIRTY_MASK # Set the dirty flag for the west neighbor
    ste u8t, WFC_CELL_STRUCT._FLAGS, t3 # Update the flags of the west neighbor
    mov a0, 1 # If changed, set return value to 1 (update occurred)
    ste u32t, WFC_CELL_STRUCT._POSSIBLE_TILES, t1
    cmp neq, t4, 0 # Check if the dirty flag was not already set
    jtr @skip_push_west+
    mov a1, s1 # x coordinate of the west neighbor
    mov a2, s2 # y coordinate of the west neighbor
    dec a1 # x - 1
    mov a3, s3 # width of the grid
    cal .push_change # Push the change to the new changes list (a7, a8, a9 are already set up)
    @skip_push_west:
    @skip_west:

    @not_dirty:
    vpop s0..s13 # Restore registers
    ret

sbmk "Propagate All"

.propagate_all:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a7: Pointer to the new changes list (array of u32t) or 0 if no list is provided
    #   a8: Counter for the new changes list (number of cells updated)
    #   a9: Maximum size of the new changes list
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
            orr s5, a0 # Update the flag if any updates occurred

            inc s3 # Move to the next x coordinate
            yield # Yield to allow other tasks to run (if applicable)
            jmp @x_loop-

        @next_row:
            mov s3, 0 # Reset x coordinate to 0
            inc s4 # Move to the next y coordinate
            jmp @y_loop-
        
    @done:
    mov a0, s5 # Return 1 if any updates occurred, 0 otherwise
    vpop s0..s5 # Restore registers
    ret

sbmk "Propagate From Changes"

.propagate_from_changes:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Pointer to the current changes list (array of u32t) containing packed coordinates of cells that were updated
    #   a2: Number of entries in the current changes list
    #   a7: Pointer to the new changes list (array of u32t)
    #   a8: Counter for the new changes list (number of cells updated)
    #   a9: Maximum size of the new changes list
    # Returns:
    #   a0: 1 if any neighboring cell's possible tiles were updated, 0 otherwise

    # Local variables:
    #   s0: Pointer to WFC_STRUCT
    #   s1: Pointer to the current changes list (array of u32t)
    #   s2: Number of entries in the current changes list
    #   s3: Width of the grid
    #   s4: Height of the grid
    #   s5: Current index in the current changes list
    #   s6: Packed coordinates of the current cell
    #   s7: x coordinate of the current cell
    #   s8: y coordinate of the current cell
    #   s9: Flag indicating if any updates occurred

    vpsh s0..s9 # Save registers

    mov s0, a0 # Pointer to WFC_STRUCT
    mov s1, a1 # Pointer to the current changes list
    mov s2, a2 # Number of entries in the current changes list
    cea a0, 0, WFC_STRUCT.SIZE
    lde u32t, s3, WFC_STRUCT._WIDTH
    lde u32t, s4, WFC_STRUCT._HEIGHT
    mov s5, 0 # Initialize current index in the current changes list
    mov s9, 0 # Initialize flag indicating if any updates occurred

    @loop:
        cmp gte, s5, s2
        jtr @done+

        # Get packed coordinates of the current cell
        cea s1, s5, 4 # Each entry is 4 bytes (u32t)
        lde u32t, s6, 0 # Load packed coordinates of the current cell
        mov t0, s6
        div t1, t0, s3 # y = packed / width
        mov s8, t1 # Store y coordinate
        mul t1, t1, s3 # y * width
        sub t0, t0, t1 # x = packed - (y * width)
        mov s7, t0 # Store x coordinate

        # Call propagate_constraints for the current cell
        mov a0, s0 # Pointer to WFC_STRUCT
        mov a1, s7 # x coordinate of the current cell
        mov a2, s8 # y coordinate of the current cell
        cal .propagate_constraints
        orr s9, a0 # Update the flag if any updates occurred

        inc s5 # Move to the next index in the current changes list
        yield # Yield to allow other tasks to run (if applicable)
        jmp @loop-

    @done:
    mov a0, s9 # Return 1 if any updates occurred, 0 otherwise
    vpop s0..s9 # Restore registers
    ret

sbmk "Propagate Until Stable"

.propagate_until_stable:
    # Arguments:
    #   a0: Pointer to WFC_STRUCT
    #   a1: Maximum number of iterations to prevent infinite loops
    #   a2: Pointer to the first changes list (array of u32t) or 0 if no list is provided
    #   a3: Pointer to the second changes list (array of u32t) or 0 if no list is provided (if a2 is provided, a3 must also be provided)
    #   a4: Maximum size of the changes lists (number of entries) (if a2 and a3 are provided, they must have the same maximum size)
    # Returns:
    #   a0: 1 if any neighboring cell's possible tiles were updated, 0 otherwise

    # Local variables:
    #   s0: Pointer to WFC_STRUCT
    #   s1: Maximum number of iterations
    #   s2: Iteration counter
    #   s3: Flag indicating if any updates occurred in the last iteration
    #   s4: Pointer to the current changes list (array of u32t)
    #   s5: Pointer to the next changes list (array of u32t)
    #   s6: Size of the current changes list (number of entries)
    #   s7: Maximum size of the changes lists (number of entries)

    vpsh s0..s7 # Save registers

    # Initialize local variables
    cea a0, 0, WFC_STRUCT.SIZE
    mov s0, a0 # Pointer to WFC_STRUCT
    mov s1, a1 # Maximum number of iterations
    mov s2, 0 # Initialize iteration counter
    mov s3, 0 # Initialize flag indicating if any updates occurred in the last iteration
    mov s4, a2 # Pointer to the current changes list
    mov s5, a3 # Pointer to the next changes list
    mov s7, a4 # Maximum size of the changes lists
    mov s6, s7 # Initialize counter for the current changes list (number of cells updated)
    inc s6 # Increment to ensure the first call to propagate_all runs even if no changes are provided

    @loop:
        cmp gte, s2, s1
        jtr @done+

        # Call propagate_all or propagate_from_changes based on whether the current changes list has entries
        mov a0, s0 # Pointer to WFC_STRUCT
        # Prepare the new changes list (s5) and its counter (s7)
        mov a7, s5 # Pointer to the new changes list
        mov a8, 0 # Initialize counter for the new changes list
        mov a9, s7 # Maximum size of the new changes list

        cmp gt, s6, s7 # Check if the list overflowed in the previous iteration
        jtr @list_overflow+
        # List did not overflow, so we can use the changes list to propagate constraints more efficiently
        mov a1, s4 # Pointer to the current changes list
        mov a2, s6 # Number of entries in the current changes list
        cal .propagate_from_changes
        jmp @finish_iteration+

        @list_overflow:
        cal .propagate_all
        jmp @finish_iteration+

    @finish_iteration:
        mov s3, a0 # Store the result (1 if any updates occurred, 0 otherwise)
        mov s6, a8 # Store the number of entries in the new changes list
        # Swap the current and next changes lists for the next iteration
        swp s4, s5

        cmp eq, s3, 0
        jtr @done+ # If no updates occurred, exit the loop

        inc s2 # Increment iteration counter
        jmp @loop-

    @done:
    mov a0, s3 # Return 1 if any updates occurred, 0 otherwise
    vpop s0..s7 # Restore registers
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
        lde u8t, t1, WFC_CELL_STRUCT._FLAGS
        and t1, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK
        cmp neq, t1, 0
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
        lde u8t, t1, WFC_CELL_STRUCT._FLAGS
        and t1, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK
        cmp neq, t1, 0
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
        lde u8t, t1, WFC_CELL_STRUCT._FLAGS
        and t1, WFC_CELL_STRUCT.FLAG_COLLAPSED_MASK
        cmp neq, t1, 0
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
