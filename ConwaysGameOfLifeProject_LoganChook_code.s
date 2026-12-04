#Logan's code for Conways Game of Life Project
.data
.text
# Calculates, swaps, draws, and displays one new generation
step_and_draw:

	addi sp, sp, -16
	sw ra, 0(sp)

	call update_generation # Calculate the next generation
	call swap_buffers # Make the new generation current
	call draw_grid # Draw the updated grid
	call present_frame # Display the updated frame buffer
	
	lw ra, 0(sp)
	addi sp, sp, 16
	ret

update_generation:
	# Save return address before calling another function
	addi sp, sp, -16
	sw ra, 0(sp)
	sw s0, 4(sp)
	sw s1, 8(sp)
	li s0, 0 # Row

outer_loop:
	li t0, ROWS
	bge s0, t0, complete # If all rows are done, finish update

	li s1, 0 # Column

inner_loop:
	
	li t0, COLS
	bge s1, t0, outer_next # If row done, go to next row

	# Counting neighbors around current cell
	mv a0, s0
	mv a1, s1
	call count_neighbors

	# Calculating grid index: row * COLS + col
	li t0, COLS
	mul t1, s0, t0
	add t1, t1, s1

	# Get current cell state
	la t2, currentGrid
	lw t2, 0(t2)
	add t3, t2, t1
	lb t3, 0(t3)

	# Default next state is dead
	li t4, 0

	# Check if current cell is alive
	li t5, 1
	bne t3, t5, else

	# Alive cells survives with 2 or 3 neighbors
	li t5, 2
	beq a0, t5, alive

	li t5, 3 
	beq a0, t5, alive

else:
	# Dead cells can become alive with 3 neighbors
	li t5, 3
	bne a0, t5, next_state

alive:
	li t4, 1 # Set next state to alive

next_state:
	# Store next cell state into next grid
	la t5, nextGrid
	lw t5, 0(t5)
	add t6, t5, t1
	sb t4, 0(t6)

	addi s1, s1, 1 #Increase count for columns
	j inner_loop # Move to next column

outer_next:
	addi s0, s0, 1 # Increase row count
	j outer_loop # Move to next row

complete:
	# Restore the return address and return
	lw ra, 0(sp)
	lw s0, 4(sp)
	lw s1, 8(sp)
	addi sp, sp, 16
	ret

# Swaps current grid with newly calculated grid
swap_buffers:
	la t0, currentGrid # Address of currentGrid
	lw t1, 0(t0)      #Address of gridA
	la t2, nextGrid #Address of nextGrid
	lw t3, 0(t2)    #Address of gridB

	sw t3, 0(t0) # New grid becomes current grid
	sw t1, 0(t2) # Old grid becomes new grid
	ret

# Swaps current grid with newly calculated grid
swap_buffers:
	la t0, currentGrid # Address of currentGrid
	lw t1, 0(t0)      #Address of gridA
	la t2, nextGrid #Address of nextGrid
	lw t3, 0(t2)    #Address of gridB

	sw t3, 0(t0) # New grid becomes current grid
	sw t1, 0(t2) # Old grid becomes new grid
	ret

# Colors an entire cell on the VGA
draw_cell: #a0=cell col, a1=cell row, a2=state (dead/alive)
    li t2, CELL_SIZE
    mul t0, a1, t2
    li t1, W
    mul t0, t0, t1
    mul t3, a0, t2
    add t0, t0, t3
    li t3, FB
    add t0, t0, t3

    # Choose the interior color
    li t3, DEAD_COLOR
    li t4, 1
    bne a2, t4, draw_cell_color_ready
    li t3, ALIVE_COLOR

draw_cell_color_ready:
	li a3, LINE_COLOR

	# Draw entire top row as gridline
	mv t5, t0
	mv t6, t2

draw_cell_top:
	sb a3, 0(t5)
	addi t5, t5, 1
	addi t6, t6, -1
	bnez t6, draw_cell_top

	# draw the rest CELL SIZE - 1 rows
	addi t4, t2, -1

draw_cell_row:
    add t0, t0, t1

	# leftmost pixel is vertical gridline
    sb a3, 0(t0)

	# fill remaining pixels with cell color
    addi t5, t0, 1
    addi t6, t2, -1

draw_cell_fill:
	sb t3, 0(t5)
    addi t5, t5, 1
    addi t6, t6, -1
    bnez t6, draw_cell_fill

    addi t4, t4, -1
    bnez t4, draw_cell_row
    ret
