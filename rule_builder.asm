include "wave_function_collapse.asm"

bmk "Constants"

def DIRECTION_NORTH 0
def DIRECTION_EAST 1
def DIRECTION_SOUTH 2
def DIRECTION_WEST 3

bmk "Structure"

sbmk "Tile"

RULE_TILE_STRUCT:
    # Members
    .north: emb u8t 0
    .east: emb u8t 0
    .south: emb u8t 0
    .west: emb u8t 0

    # Offsets
    def ._NORTH (.north - RULE_TILE_STRUCT)
    def ._EAST (.east - RULE_TILE_STRUCT)
    def ._SOUTH (.south - RULE_TILE_STRUCT)
    def ._WEST (.west - RULE_TILE_STRUCT)

    def .SIZE ($ - RULE_TILE_STRUCT)

sbmk "Builder"

RULE_BUILDER_STRUCT:
    # Members
    .num_tiles: emb u32t 0
    .num_edges: emb u32t 0
    .tiles_ptr: emb u32t 0
    .mapping_ptr: emb u32t 0
    .reverse_edge_mapping_ptr: emb u32t 0
    
    # Offsets
    def ._NUM_TILES (.num_tiles - RULE_BUILDER_STRUCT)
    def ._NUM_EDGES (.num_edges - RULE_BUILDER_STRUCT)
    def ._TILES_PTR (.tiles_ptr - RULE_BUILDER_STRUCT)
    def ._MAPPING_PTR (.mapping_ptr - RULE_BUILDER_STRUCT)
    def ._REVERSE_EDGE_MAPPING_PTR (.reverse_edge_mapping_ptr - RULE_BUILDER_STRUCT)

    def .SIZE ($ - RULE_BUILDER_STRUCT)

bmk "Functions"

RULE_BUILDER:

sbmk "Initialize Rule Builder"

.create:
    # Arguments:
    #   a0: Pointer to RULE_BUILDER_STRUCT
    #   a1: Number of tiles
    #   a2: Pointer to array of RULE_TILE_STRUCT (size: num_tiles)
    #   a3: Number of edge types
    #   a4: Pointer to mapping array (size: num_edges, each entry is a u8t representing the edge type)
    #   a5: Pointer to reverse edge mapping array (size: num_edges*4, each entry is a u32t representing the bitset of tiles that can connect to the edge type from the direction)

    mov t0, a0 # Save pointer to RULE_BUILDER_STRUCT
    mov t1, a1 # Save number of tiles
    mov t2, a2 # Save pointer to array of RULE_TILE_STRUCT
    mov t3, a3 # Save number of edge types
    mov t4, a4 # Save pointer to mapping array
    mov t5, a5 # Save pointer to reverse edge mapping array

    cea a0, 0, RULE_BUILDER_STRUCT.SIZE
    ste u32t, RULE_BUILDER_STRUCT._NUM_TILES, a1
    ste u32t, RULE_BUILDER_STRUCT._TILES_PTR, a2
    ste u32t, RULE_BUILDER_STRUCT._NUM_EDGES, a3
    ste u32t, RULE_BUILDER_STRUCT._MAPPING_PTR, a4
    ste u32t, RULE_BUILDER_STRUCT._REVERSE_EDGE_MAPPING_PTR, a5

    mov a0, t5 # Pointer to reverse edge mapping array
    mov a1, t3 # Number of edge types
    sll a1, 2 # Multiply number of edge types by 4 (size of u32t)
    mov a2, 0 # Value to set (0 for initialization)
    syscall SYS_MEM_SET # Initialize reverse edge mapping array to zero

    ret

sbmk "Set Tile Edge Types"

.set_tile_edge_types:
    # Arguments:
    #   a0: Pointer to RULE_BUILDER_STRUCT
    #   a1: Index of the tile
    #   a2: Edge type for the north direction
    #   a3: Edge type for the east direction
    #   a4: Edge type for the south direction
    #   a5: Edge type for the west direction

    cea a0, 0, RULE_BUILDER_STRUCT.SIZE
    lde u32t, t0, RULE_BUILDER_STRUCT._TILES_PTR
    cea t0, a1, RULE_TILE_STRUCT.SIZE
    ste u8t, RULE_TILE_STRUCT._NORTH, a2
    ste u8t, RULE_TILE_STRUCT._EAST, a3
    ste u8t, RULE_TILE_STRUCT._SOUTH, a4
    ste u8t, RULE_TILE_STRUCT._WEST, a5

    ret

sbmk "Set Edge Type Mapping"

.set_edge_type_mapping:
    # Arguments:
    #   a0: Pointer to RULE_BUILDER_STRUCT
    #   a1: Edge type index
    #   a2: Mapped edge type
    #   a3: Bidirectional flag (0 for unidirectional, 1 for bidirectional)

    cea a0, 0, RULE_BUILDER_STRUCT.SIZE
    lde u32t, t0, RULE_BUILDER_STRUCT._MAPPING_PTR
    cea t0, a1, 1 # Each entry is a u8t
    ste u8t, 0, a2

    cmp eq, a3, 1
    jtr @bidirectional+
    ret

    @bidirectional:
    # If bidirectional, set the reverse mapping as well
    cea t0, a2, 1 # Each entry is a u8t
    ste u8t, 0, a1
    ret

sbmk "Initialize Mapping Identity"

.initialize_mapping_identity:
    # Arguments:
    #   a0: Pointer to RULE_BUILDER_STRUCT

    cea a0, 0, RULE_BUILDER_STRUCT.SIZE
    lde u32t, t0, RULE_BUILDER_STRUCT._MAPPING_PTR
    lde u32t, t1, RULE_BUILDER_STRUCT._NUM_EDGES
    mov t2, 0
    @identity_loop:
        cmp gte, t2, t1
        jtr @done_identity_loop+

        cea t0, t2, 1 # Each entry is a u8t
        ste u8t, 0, t2 # Set mapping to identity
        inc t2
        jmp @identity_loop-

    @done_identity_loop:
    ret

sbmk "Build reverse edge mapping"

.build_reverse_edge_mapping:
    # Arguments:
    #   a0: Pointer to RULE_BUILDER_STRUCT

    # Local variables:
    #   s0: Pointer to RULE_BUILDER_STRUCT
    #   s1: Number of tiles
    #   s2: Pointer to array of RULE_TILE_STRUCT
    #   s3: Number of edge types
    #   s4: Pointer to reverse edge mapping array
    
    vpsh s0..s4 # Save registers

    mov s0, a0 # Pointer to RULE_BUILDER_STRUCT
    cea s0, 0, RULE_BUILDER_STRUCT.SIZE
    lde u32t, s1, RULE_BUILDER_STRUCT._NUM_TILES
    lde u32t, s2, RULE_BUILDER_STRUCT._TILES_PTR
    lde u32t, s3, RULE_BUILDER_STRUCT._NUM_EDGES
    lde u32t, s4, RULE_BUILDER_STRUCT._REVERSE_EDGE_MAPPING_PTR

    mov t0, 0 # Tile index
    @tile_loop:
        cmp gte, t0, s1
        jtr @done_tile_loop+

        cea s2, t0, RULE_TILE_STRUCT.SIZE
        lde u8t, t1, RULE_TILE_STRUCT._NORTH
        lde u8t, t2, RULE_TILE_STRUCT._EAST
        lde u8t, t3, RULE_TILE_STRUCT._SOUTH
        lde u8t, t4, RULE_TILE_STRUCT._WEST

        # Update reverse edge mapping for each direction (Inverted directions)
        # North direction
        cea s4, t3, 16 # Each entry are 4 u32t (4 bytes * 4 directions = 16 bytes)
        lde u32t, t5, (DIRECTION_NORTH * 4) # Load current bitset
        mov t6, 1
        sll t6, t0 # Create bitmask for the current tile
        orr t5, t6 # Add current tile to the bitset
        ste u32t, (DIRECTION_NORTH * 4), t5 # Store updated bitset

        # East direction
        cea s4, t4, 16 # Each entry are 4 u32t (4 bytes * 4 directions = 16 bytes)
        lde u32t, t5, (DIRECTION_EAST * 4) # Load current bitset
        mov t6, 1
        sll t6, t0 # Create bitmask for the current tile
        orr t5, t6 # Add current tile to the bitset
        ste u32t, (DIRECTION_EAST * 4), t5 # Store updated bitset

        # South direction
        cea s4, t1, 16 # Each entry are 4 u32t (4 bytes * 4 directions = 16 bytes)
        lde u32t, t5, (DIRECTION_SOUTH * 4) # Load current bitset
        mov t6, 1
        sll t6, t0 # Create bitmask for the current tile
        orr t5, t6 # Add current tile to the bitset
        ste u32t, (DIRECTION_SOUTH * 4), t5 # Store updated bitset

        # West direction
        cea s4, t2, 16 # Each entry are 4 u32t (4 bytes * 4 directions = 16 bytes)
        lde u32t, t5, (DIRECTION_WEST * 4) # Load current bitset
        mov t6, 1
        sll t6, t0 # Create bitmask for the current tile
        orr t5, t6 # Add current tile to the bitset
        ste u32t, (DIRECTION_WEST * 4), t5 # Store updated bitset

        inc t0 # Move to the next tile index
        jmp @tile_loop-

    @done_tile_loop:
    vpop s0..s4 # Restore registers
    ret

sbmk "Apply rules to WFC"

.apply:
    # Arguments:
    #   a0: Pointer to RULE_BUILDER_STRUCT
    #   a1: Pointer to WFC_STRUCT

    # Local variables:
    #   s0: Pointer to RULE_BUILDER_STRUCT
    #   s1: Pointer to WFC_STRUCT
    #   s2: Number of tiles
    #   s3: Pointer to array of RULE_TILE_STRUCT
    #   s4: Pointer to reverse edge mapping array
    #   s5: Number of edge types
    #   s6: Pointer to mapping array
    #   s7: Current tile index

    vpsh s0..s7 # Save registers

    mov s0, a0 # Pointer to RULE_BUILDER_STRUCT
    mov s1, a1 # Pointer to WFC_STRUCT

    cea s0, 0, RULE_BUILDER_STRUCT.SIZE
    lde u32t, s2, RULE_BUILDER_STRUCT._NUM_TILES
    lde u32t, s3, RULE_BUILDER_STRUCT._TILES_PTR
    lde u32t, s4, RULE_BUILDER_STRUCT._REVERSE_EDGE_MAPPING_PTR
    lde u32t, s5, RULE_BUILDER_STRUCT._NUM_EDGES
    lde u32t, s6, RULE_BUILDER_STRUCT._MAPPING_PTR

    mov s7, 0 # Current tile index
    @tile_loop:
        cmp gte, s7, s2
        jtr @done_tile_loop+

        # Load the edge types for the current tile
        cea s3, s7, RULE_TILE_STRUCT.SIZE
        lde u8t, t0, RULE_TILE_STRUCT._NORTH
        lde u8t, t1, RULE_TILE_STRUCT._EAST
        lde u8t, t2, RULE_TILE_STRUCT._SOUTH
        lde u8t, t3, RULE_TILE_STRUCT._WEST

        # Map the edge types to their inverses
        cea s6, 0, 1 # Load pointer to mapping array
        lde u8t, t0, t0 # Get mapped edge type for North
        lde u8t, t1, t1 # Get mapped edge type for East
        lde u8t, t2, t2 # Get mapped edge type for South
        lde u8t, t3, t3 # Get mapped edge type for West

        # Load the reverse edge mapping for each direction
        cea s4, t0, 16 # Each entry are 4 u32t
        lde u32t, t0, (DIRECTION_NORTH * 4) # Load bitset for North
        cea s4, t1, 16 # Each entry are 4 u32t
        lde u32t, t1, (DIRECTION_EAST * 4) # Load bitset for East
        cea s4, t2, 16 # Each entry are 4 u32t
        lde u32t, t2, (DIRECTION_SOUTH * 4) # Load bitset for South
        cea s4, t3, 16 # Each entry are 4 u32t
        lde u32t, t3, (DIRECTION_WEST * 4) # Load bitset for West

        # Store the reverse edge mapping bitsets into the tile's data in the WFC_STRUCT
        mov a0, s1 # Pointer to WFC_STRUCT
        mov a1, s7 # Current tile index
        mov a2, t0 # Bitset for North
        mov a3, t1 # Bitset for East
        mov a4, t2 # Bitset for South
        mov a5, t3 # Bitset for West
        cal WFC.set_tile_compatibilities_all # Call function to set compatibilities for the current tile

        inc s7 # Move to the next tile index
        jmp @tile_loop-

    @done_tile_loop:
    vpop s0..s7 # Restore registers

    ret
