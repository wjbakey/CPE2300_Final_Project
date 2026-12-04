#Daiki's Code for the Conway's Game of Life Project
.data
#-- Input Handling
.equ MOUSE_X,     0x40000030 # horziontal cursor
.equ MOUSE_Y, 	  0x40000034 # vertical cursor
.equ CLICK, 	  0x40000038 # mouse button
previous_mouse: .word 0      # previous button state
.text
# Counts Neighbors and returns # in a0 (Cells above, below, left, right, and diagonal)
# count_neighbors(a0 = row, a1 = col)
main:
main_loop:
    	call mouse_click
count_neighbors:
	li t0, 0 # count of neighbors
	
	# initial neighbor row
	li t1, -1 # row
	
	row_loop:
	li t2, 1 # upper row limit
	bgt t1, t2, count_neighbor_exit # if row > 1, exit loop
	
	# initial neighbor col
	li t2, -1 # col
	
	col_loop:
	li t3, 1 # upper col limit
	bgt t2, t3, row_loop_end # if col > 1, skip
	
	# (row == 0 && col == 0)
	# skip this loop iteration if we are looking at the center cell
	# (It shouldn't count itself as a neighbor) 
	bnez t1, col_loop_skip
	beqz t2, col_loop_end
	
	col_loop_skip:
	mv t3, a0 # grabs cell row
	add t3, t3, t1 # neighbor cell row
	mv t4, a1 # grabs cell col
	add t4, t4, t2 # neighbor cell col
	
	# continues loop if outside row domain (edge case)
	li t5, ROWS
	bltz t3, row_loop_end # row < 0 (negative), then skip
	bge t3, t5, row_loop_end # row >= total rows, then skip
	
	# continues loop if outside col range (edge case)
	li t5, COLS
	bltz t4, col_loop_end # col < 0 (negative), then skip
	bge t4, t5, col_loop_end # col >= total cols, then skip
	
	# index = neighbor row * COLS + neighbor col
	li t6, COLS
	mv t5, t3 # index = neighbor row
	mul t5, t5, t6 # index * COLS
	add t5, t5, t4 # index + neighbor col
	
	# count += currentGrid[index]
	la t6, currentGrid
	lw t6, 0(t6)
	add t5, t5, t6 # address of cell
	lb t6, 0(t5) # state of currentCell
	add t0, t0, t6 # add to count
	
	col_loop_end:
	addi t2, t2, 1 # neighbor col + 1
	j col_loop
	
	row_loop_end:
	addi t1, t1, 1 # neighor row + 1
	j row_loop
	
	count_neighbor_exit:
	mv a0, t0
	ret

# draws the entire grid on the VGA
draw_grid:
	# stores saved registers/address
	addi sp, sp, -32
	sw ra, 0(sp) # return address
	sw s0, 4(sp) # number of rows
	sw s1, 8(sp) # number of cols
	sw s2, 12(sp) # row counter
	sw s3, 16(sp) # col counter
	sw s4, 20(sp) # index
	sw s5, 24(sp) # currentGrid
	
	li s0, ROWS # number of rows
	li s1, COLS # number of cols
	li s2, 0 # row counter
	
	draw_grid_row_loop:
	li s3, 0 # col counter
	bge s2, s0, draw_grid_exit # if row >= ROWS exit loop
	
	draw_grid_col_loop:
	bge s3, s1, draw_grid_row_exit # if col >= COLS exit loop
	
	# index = COLS * row + col
	mv s4, s1
	mul s4, s4, s2
	add s4, s4, s3
	
	# state = currentGrid[index]
	la s5, currentGrid
	lw s5, 0(s5)
	add s4, s4, s5 # address of cell
	lb s5, 0(s4) # cell state
	
	# draw_cell parameters
	mv a0, s3 # cell col
	mv a1, s2 # cell row
	mv a2, s5 # state
	
	call draw_cell
	
	draw_grid_col_exit: # + 1 col count --> loop
	addi s3, s3, 1
	j draw_grid_col_loop
	
	draw_grid_row_exit: # + 1 row count --> loop
	addi s2, s2, 1
	j draw_grid_row_loop
	
	draw_grid_exit:
	
	# restore saved registers/address
	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	lw s2, 12(sp)
	lw s3, 16(sp)
	lw s4, 20(sp)
	lw s5, 24(sp)
	addi sp, sp, 32
	
	ret

# handles the mouse clicks on the VGA display
mouse_click:
	
	# save return address
	addi sp, sp, -16
	sw ra, 0(sp)
	
	# read mouse button status
	li t0, CLICK
	lw t1, 0(t0)
	
	# masks mouse status
	andi t1, t1, 1 # left mouse button = LSB
	
	# load previous state
	la t0, previous_mouse
	lw t2, 0(t0)
	
	# save current state
	sw t1, 0(t0)
	
	# continue if mouse isn't pressed
	beqz t1, mouse_skip
	
	# continue if mouse was already pressed
	bnez t2, mouse_skip
	
	# read X mouse coord
	li t0, MOUSE_X
	lw t1, 0(t0)
	
	# read Y mouse coord
	li t0, MOUSE_Y
	lw t2, 0(t0)
	
	# X edge case
	bltz t1, mouse_skip # checks for negative index 
	li t0, W # loads width
	bge t1, t0, mouse_skip # checks if beyond width
	
	# Y edge case
	bltz t2, mouse_skip # checks for negative index 
	li t0, L # loads length
	bge t2, t0, mouse_skip # checks if beyond length
	
	# convert pixel to grid index
	li t0, CELL_SIZE # cell = 12x12 pixels
	div a0, t1, t0 # col = MOUSE_X / 12
	div a1, t2, t0 # row = MOUSE_Y / 12
	
	# toggle selected cell
	call toggle_cell # (a0 = col, a1 = row)
	
	# update VGA display
	call draw_grid
	call present_frame
	
	mouse_skip:
	
	# restore return address
	lw ra, 0(sp)
	addi sp, sp, 16
	ret
	
# toggles the selected cell by the mouse alive or dead
toggle_cell: # (a0 = col, a1 = row)
	
	# col edge case
	bltz a0, toggle_skip
	li t0, COLS
	bge a0, t0, toggle_skip
	
	# row edge case
	bltz a1, toggle_skip
	li t0, ROWS
	bge a1, t0, toggle_skip
	
	# index = row * COLS + col
	li t0, COLS
	mul t1, a1, t0 # row * COLS
	add t1, t1, a0 # + col
	
	# load currentGrid
	la t2, currentGrid
	lw t2, 0(t2)
	
	# calculate cell address
	add t2, t2, t1 # index + currentGrid
	
	# read and toggle cell state
	lbu t3, 0(t2) # cell state
	
	# toggles cell state
	xori t3, t3, 1 # xor by 1 flips the bit
	
	# store updated cell state
	sb t3, 0(t2)
	
	toggle_skip:
	ret

# presents the drawn grid for the frame on the VGA
present_frame:
	li t0, PRESENT # present address
	li t1, 1 # present flag
	sw t1, 0(t0)
	ret

