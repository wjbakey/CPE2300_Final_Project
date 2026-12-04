#Will's code for Conway's Game of Life Project
.data
#-- Input Handling
.equ KEYHIT_ADDR, 0x4000002C # key buffer
# -- VGA Display
.equ FB,      0x20000000 # frame buffer
.equ PAL,     0x21000000 # palette
.equ PRESENT, 0x21001008 # present
.equ DEAD_COLOR, 1	# Dead palette index
.equ ALIVE_COLOR, 2	# Alive palette index
.equ LINE_COLOR, 3	# Grid line palette index
# -- Grid/Cell Info (16x12 cell grid)
.equ W,       192
.equ L,       144       # length of screen
.equ COLS,   16		# # of colums
.equ ROWS,   12        # # of rows
.equ CELL_SIZE, 12	# width of each cell in pixels
.equ TOTALCELLS, 192    # rows*cols
# 2 Separate Grids for Double Buffering
gridA: .space 192
gridB: .space 192
currentGrid: .word 0  # pointer for gridA
nextGrid: .word 0     # pointer for gridB

.text
.globl main
main:
#Initialize the grids
	la t0, gridA
	la t1, currentGrid
	sw t0, 0(t1)
	la t0, gridB
	la t1, nextGrid
	sw t0, 0(t1)

#Set up palette
	li   t0, PAL
	li   t1, 0x000000      # palette[1] = black
	sw   t1, 4(t0)
	li   t1, 0xFFDC00      # palette[2] = yellow
	sw   t1, 8(t0)
	li   t1, 0xAAAAAA      # palette[3] = gray
	sw   t1, 12(t0)

	# Load initial pattern
	call initialize_grid
	call present_frame

	# Continuously check for keypress, branch based on key
	main_loop:
	# keyboard input functions
 	call read_key
 	
	#Check for 'n' (next generation)
	li t0, 110	#ASCII 'n'
	bne a0, t0, next_gen_skip #If not 'n' being pressed, skip stepping to the next gen
	call step_and_draw	#Step to next gen
	j main_loop
	next_gen_skip:
	
	#Check for 'c' (clear grid)
	li t0, 99	#ASCII 'c'
	bne a0, t0, clear_skip
	#Clear gridA
	li a0, 0	# A zero to load into each cell
	la a1, currentGrid	# Pointer for gridA (used as loop index)
	lw a1, 0(a1)
	li t0, TOTALCELLS	# size of gridA
	add a2, a1, t0	# Pointer for end of gridA
	call clear_grid
	#Clear gridB
	li a0, 0	# A zero to load into each cell
	la a1, nextGrid	# Pointer for gridB (used as loop index)
	lw a1, 0(a1)
	li t0, TOTALCELLS	# size of gridB
	add a2, a1, t0	# Pointer for end of gridB
	call clear_grid
	call draw_grid
	call present_frame
	j main_loop
	clear_skip:
	
	# Check for '1'
	li t0, 49	#ASCII '1'
	bne a0, t0, pattern_one_skip #If not '1' being pressed, skip pattern 1
	li a0, 1	# Pattern num
	call load_pattern	# Load pattern
	call draw_grid		# Draw pattern
	call present_frame	# Update VGA
	j main_loop
	pattern_one_skip:
	
	# Check for '2'
	li t0, 50	#ASCII '2'
	bne a0, t0, pattern_two_skip #If not '2' being pressed, skip pattern 2
	li a0, 2	# Pattern num
	call load_pattern	# Load pattern
	call draw_grid		# Draw pattern
	call present_frame	# Update VGA
	j main_loop
	pattern_two_skip:
	
	# Check for '3'
	li t0, 51	#ASCII '3'
	bne a0, t0, pattern_three_skip #If not '3' being pressed, skip pattern 3
	li a0, 3	# Pattern num
	call load_pattern	# Load pattern
	call draw_grid		# Draw pattern
	call present_frame	# Update VGA
	j main_loop
	pattern_three_skip:
	
	# Check for 'q'
	li t0, 113	#ASCII 'q'
	bne a0, t0, end_program_skip #If not 'q' being pressed, don't exit program
	j exit
	end_program_skip:
	j main_loop
	
# Returns the current keypress in a0
read_key:
	li t0, KEYHIT_ADDR	# Loads the address of the key register
	lw a0 ,0(t0)		# Reads the value
	ret

# Loads a predefined pattern to the grid based on keypress
load_pattern:	#a0 = pattern
	addi sp, sp, -16
	sw ra, 0(sp)
	sw s0, 4(sp)
	mv s0, a0	# Move a0 to be used throughout function
	
	call initialize_grid	#Clears the grids/restores original buffer assignments
	
	la a0, currentGrid
	lw a0, 0(a0)	# Prepares currentGrid for writing
	
	#Load block pattern (2x2 block)
	li t0, 1
	bne s0, t0, block_skip	#If not block pattern num, skip block pattern
	li a1, 6	# Column 6
	li a2, 5	# Row 5
	li a3, 1	# Load a 1
	call load_cell
	li a1, 7	# Column 7
	call load_cell
	li a2, 6	# Row 6
	call load_cell
	li a1, 6	# Column 6
	call load_cell
	j load_pattern_return
	block_skip:
	
	#Load blinker pattern (3 vertical cells)
	li t0, 2
	bne s0, t0, blinker_skip	# If not blinker pattern num, skip blinker pattern
	li a1, 7	# Column 7
	li a2, 4	# Row 4
	li a3, 1	# Load a 1
	call load_cell
	li a2, 5	# Row 5
	call load_cell
	li a2, 6	# Row 6
	call load_cell
	j load_pattern_return
	blinker_skip:
	
	#Load glider pattern (a pattern that moves across the screen)
	li t0, 3
	bne s0, t0, load_pattern_return	# If not glider pattern num, skip glider pattern
	li a1, 2	# Column 2
	li a2, 1	# Row 1
	li a3, 1	# Load a 1
	call load_cell
	li a2, 3	# Row 3
	call load_cell
	li a1, 1	# Column 1
	call load_cell
	li a1, 3	# Column 3
	call load_cell
	li a2, 2	# Row 2
	call load_cell
	j load_pattern_return
	
	load_pattern_return:
	lw ra, 0(sp)
	lw s0, 4(sp)
	addi sp, sp, 16
	ret
# Sets up the grid to a predefined set of alive cells
initialize_grid:	# a0 = value to clear to, a1 = grid address, a2 = end of grid address
	addi sp, sp, -16
	sw ra, 0(sp)
# Clear both grids
	li a0, 0	# A zero to load into each cell
	la a1, currentGrid	# Pointer for gridA (used as loop index)
	lw a1, 0(a1)
	li t0, TOTALCELLS	# size of gridA
	add a2, a1, t0	# Pointer for end of gridA
	call clear_grid
	la a1, nextGrid	# Pointer for gridB (loop index)
	lw a1, 0(a1)
	add a2, a1, t0	# gridB space
	call clear_grid
# Restore the original buffer assignments
	la t0, gridA
	la t1, currentGrid
	sw t0, 0(t1)
	la t0, gridB
	la t1, nextGrid
	sw t0, 0(t1)
# Draw blank grid
	call draw_grid
	j initialize_exit
initialize_exit:
	lw ra, 0(sp)
	addi sp, sp, 16
	ret
# Loads the specified cell with either a 1 or 0
load_cell:	# a0 = grid pointer, a1 = column, a2 = row, a3 = value (1 or 0)
	mv t3, a0
	li t0, COLS
	mul t1, a2, t0
	add t1, t1, a1
	add t3, t1, t3
	sb a3, 0(t3)
	ret

# Clears the whole grid to 0's ("Dead" cells)
clear_grid:
	bge a1, a2, clear_grid_return
	sb a0, 0(a1)	# Clear the cell to 0
	addi a1, a1, 1	# Next cell
	j clear_grid
clear_grid_return:
	ret

exit:
# Exit the program safely
	li   a7, 10		# exit
	ecall