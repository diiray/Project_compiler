.data
vars: .word 18, 25, 3, 92, 0, 0, 0, 0
code: .space 512
code_ptr: .word code

TRd: .word 8, 9, 10, 11, 12, 13, 14, 15
d_ptr: .word TRd

newline: .asciiz "\n"

.text
.globl main
main:
	la $t0, TRd
	sw $t0, d_ptr
	la $t0, code
	sw $t0, code_ptr
	
	#test chuoi e = a + (b - 3)
	li $a0, 0
	jal gen_var
	
	li $a0, 1
	jal gen_var
	
	li $a0, 3
	jal gen_const
	
	li $a0, '-'
	jal gen_op
	
	li $a0, '+'
	jal gen_op
	
	li $a0, 4
	jal gen_end
	
	la $s0, code
	lw $s1, code_ptr
print_loop:
	beq $s0, $s1, run_code
	lw $a0, 0($s0)
	li $v0, 34
	syscall
	
	la $a0, newline
	li $v0, 4
	syscall
	
	addi $s0, $s0, 4
	j print_loop
run_code:
	la $a0, vars
	la $t9, code
	jalr $t9
	
	move $a0, $v0
	li $v0, 1
	syscall
	
	li $v0, 10
	syscall

#Dau vao: $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
#Dau ra: $v0 = ma may
#Thanh ghi su dung: $a0, $a1, $a2, $a3, $t0, $t1, $v0, $ra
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

#Dau vao: $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
#Dau ra: $v0 = ma may
#Thanh ghi su dung: $a0, $a1, $a2, $a3, $t0, $t1, $v0, $ra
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

#Dau vao: $a0 = ma may
#Dau ra: khong co
#Thanh ghi su dung: $a0, $t0, $ra
emit:
	lw $t0, code_ptr	#lay dia chi code ra
	sw $a0, 0($t0)		#luu ma may vo dia chi
	addi $t0, $t0, 4	#cap nhat dia chi ke tiep
	sw $t0, code_ptr	#luu dia chi ke tiep vao code_ptr
	jr $ra


#Dau vao: $a0 = gia tri hang so
#Dau ra: Khong co
#Thanh ghi su dung: $a0, $a1, $a2, $a3, $t0, $t1, $s0, $v0, $sp $ra
gen_const:
	addi $sp, $sp, -8
	sw $ra, 0($sp)
	sw $s0, 4($sp)

	move $s0, $a0
	
	lw $t0, d_ptr		#load dia chi mang thanh ghi tam
	lw $t1, 0($t0)		#lay so hieu cua thanh ghi ra tr(d)
	addi $t0, $t0, 4 	#tang d
	sw $t0, d_ptr
	
	li $a0, 8		#op addi
	li $a1, 0		#rs = 0
	move $a2, $t1		#rt = tr(d)
	move $a3, $s0		#immediate
	jal enc_i
	
	move $a0, $v0		#AI nhac
	jal emit
	
	lw $ra, 0($sp)
	lw $s0, 4($sp)
	addi $sp, $sp, 8
	jr $ra

#Dau vao: $a0 = chi so k cua bien trong mang vars
#Dau ra: Khong co
#Thanh ghi su dung: $a0, $a1, $a2, $a3, $t0, $t1, $t2, $v0, $sp $ra
gen_var:
	addi $sp, $sp, -4
	sw $ra, 0($sp)

	lw $t0, d_ptr
	lw $t1, 0($t0)
	addi $t0, $t0, 4
	sw $t0, d_ptr

	sll $t2, $a0, 2		#offset
	
	li $a0, 35		#op lw
	li $a1, 4		#thanh ghi chua dia chi vars (mac dinh $a0)
	move $a2, $t1		#thanh ghi dich
	move $a3, $t2		#immediate chua offset
	jal enc_i
	
	move $a0, $v0		#AI nhac
	jal emit
	
	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra

#Dau vao: $a0 = ma ascii
#Dau ra: Khong co
#Thanh ghi su dung: $a0, $a1, $a2, $a3, $t0, $t1, $t2, $v0, $sp $ra
gen_op:
	addi $sp, $sp, -4
	sw $ra, 0($sp)
	
	li $t0, 43
	beq $a0, $t0, add_function
	
	li $t0, 45
	beq $a0, $t0, sub_function
	
	li $t0, 60
	beq $a0, $t0, slt_function
	
	j gen_op_end
	
add_function:
	li $t0, 0x20
	j gen_code
sub_function:
	li $t0, 0x22
	j gen_code
slt_function:
	li $t0, 0x2A
gen_code:
	move $a3, $t0

	lw $t0, d_ptr
	lw $t1, -4($t0)		#rt
	lw $t2, -8($t0)		#rs
	addi $t0, $t0, -4
	sw $t0, d_ptr

	move $a0, $t2
	move $a1, $t1
	move $a2, $t2
	jal enc_r
	
	move $a0, $v0
	jal emit
	
gen_op_end:	
	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra

#Dau vao: $a0 = chi so k cua bien ve trai trong mang vars
#Dau ra: Khong co
#Thanh ghi su dung: $a0, $a1, $a2, $a3, $t0, $v0, $sp $ra
gen_end:
	addi $sp, $sp, -4
	sw $ra, 0($sp)
	
	sll $t0, $a0, 2		#offset bien thu k
	
	li $a0, 43		#lenh 1
	li $a1, 4
	li $a2, 8
	move $a3, $t0
	jal enc_i
	
	move $a0, $v0
	jal emit
	
	li $a0, 8		#lenh 2
	li $a1, 0
	li $a2, 2
	li $a3, 0x20
	jal enc_r
	
	move $a0, $v0
	jal emit
	
	li $a0, 31		#lenh 3
	li $a1, 0
	li $a2, 0
	li $a3, 0x08
	jal enc_r
	
	move $a0, $v0
	jal emit
	
	lw $ra, 0($sp)
	addi $sp, $sp, 4
	jr $ra
	
	
	
	
