.data
vars: .word 18, 25, 3, 92, 0, 0, 0, 0
code: .space 512
code_ptr: .word code

.text
.globl main
main:
	
#test enc_r
	li $a0, 31	#rs
	li $a1, 0	#rt
	li $a2, 0	#rd
	li $a3, 0x08	#funct
	jal enc_r
	
	move $s0, $v0
	
	move $a0, $s0
	li $v0, 35
	syscall
	
	li $a0, 10
	li $v0, 11
	syscall
	
	move $a0, $s0
	li $v0, 34
	syscall
	
	li $a0, 10
	li $v0, 11
	syscall
#////////////////////////////////////
#test enc_i
	li $a0, 8	#op
	li $a1, 8	#rs
	li $a2, 8	#rt
	li $a3,	-3	#immediate
	jal enc_i
	
	move $s0, $v0
	
	move $a0, $s0
	li $v0, 35
	syscall
	
	li $a0, 10
	li $v0, 11
	syscall
	
	move $a0, $s0
	li $v0, 34
	syscall
#//////////////////////////////////
#test emit
	li $a0, 0x01040004
	jal emit
	
	li $v0, 10
	syscall
	
enc_r:
	li $t0, 0	#ma may
	
	andi $t1, $a0, 0x1F	#mask de giu lai 5 bit cua rs
	or $t0, $t0, $t1
	sll $t0, $t0, 5	
	
	andi $t1, $a1, 0x1F	#rt
	or $t0, $t0, $t1
	sll $t0, $t0, 5
	
	andi $t1, $a2, 0x1F	#rd
	or $t0, $t0, $t1
	sll $t0, $t0, 11
	
	andi $t1, $a3, 0x3F	#mask de giu lai 6 bit cua funct
	or $t0, $t0, $t1
	
	move $v0, $t0
	jr $ra

enc_i:
	li $t0, 0
	
	andi $t1, $a0, 0x3F	#opcode
	or $t0, $t0, $t1
	sll $t0, $t0, 5	
	
	andi $t1, $a1, 0x1F	#rs
	or $t0, $t0, $t1
	sll $t0, $t0, 5
	
	andi $t1, $a2, 0x1F	#rt
	or $t0, $t0, $t1
	sll $t0, $t0, 16
	
	andi $t1, $a3, 0xFFFF	#immediate
	or $t0, $t0, $t1
	
	move $v0, $t0
	jr $ra

emit:
	lw $t0, code_ptr	#lay dia chi code ra
	sw $a0, 0($t0)		#luu ma may vo dia chi
	addi $t0, $t0, 4	#cap nhat dia chi ke tiep
	sw $t0, code_ptr	#luu dia chi ke tiep vao code_ptr
	jr $ra

	
	