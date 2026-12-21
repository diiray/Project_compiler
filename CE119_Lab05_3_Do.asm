.data
vars: .word 18, 25, 3, 92, 0, 0, 0, 0
code: .space 512
code_ptr: .word code

TRd: .word 8, 9, 10, 11, 12, 13, 14, 15
d_ptr: .word TRd

str_ptr: .word 0
str_base: .word 0
err_sp: .word 0

expr_x1: .asciiz "e = a + (b - 3)"
expr_x2: .asciiz "h = (a < b) + (c < d) - 1"

opt_o1: .word 0 # 0 = O1 tat, 1 = O1 bat
.text
.globl main

# =====================================================
# MAIN - Chuong trinh do chi phi bien dich (Buoc 3.1)
# Goi compile 1 lan voi cau cho san trong .data roi thoat.
# Doi expr_x1 <-> expr_x2 va opt_o1 (0 <-> 1) de do 4 truong hop.
# =====================================================
main:
    la $a0, expr_x1
    jal compile

    li $v0, 10
    syscall

# =====================================================
# TV1 - ENCODING / CODE GENERATION
# =====================================================
enc_r:
    li $t0, 0
    andi $t1, $a0, 0x1F
    or $t0, $t0, $t1
    sll $t0, $t0, 5
    andi $t1, $a1, 0x1F
    or $t0, $t0, $t1
    sll $t0, $t0, 5
    andi $t1, $a2, 0x1F
    or $t0, $t0, $t1
    sll $t0, $t0, 11
    andi $t1, $a3, 0x3F
    or $t0, $t0, $t1
    move $v0, $t0
    jr $ra

enc_i:
    li $t0, 0
    andi $t1, $a0, 0x3F
    or $t0, $t0, $t1
    sll $t0, $t0, 5
    andi $t1, $a1, 0x1F
    or $t0, $t0, $t1
    sll $t0, $t0, 5
    andi $t1, $a2, 0x1F
    or $t0, $t0, $t1
    sll $t0, $t0, 16
    andi $t1, $a3, 0xFFFF
    or $t0, $t0, $t1
    move $v0, $t0
    jr $ra

emit:
    lw $t0, code_ptr
    sw $a0, 0($t0)
    addi $t0, $t0, 4
    sw $t0, code_ptr
    jr $ra

gen_const:
    addi $sp, $sp, -8
    sw $ra, 0($sp)
    sw $s0, 4($sp)

    move $s0, $a0
    lw $t0, d_ptr
    lw $t1, 0($t0)
    addi $t0, $t0, 4
    sw $t0, d_ptr

    li $a0, 8
    li $a1, 0
    move $a2, $t1
    move $a3, $s0
    jal enc_i

    move $a0, $v0
    jal emit

    lw $ra, 0($sp)
    lw $s0, 4($sp)
    addi $sp, $sp, 8
    jr $ra

gen_var:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    lw $t0, d_ptr
    lw $t1, 0($t0)
    addi $t0, $t0, 4
    sw $t0, d_ptr

    sll $t2, $a0, 2
    li $a0, 35
    li $a1, 4
    move $a2, $t1
    move $a3, $t2
    jal enc_i

    move $a0, $v0
    jal emit

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

gen_op:
	addi $sp, $sp, -4
	sw $ra, 0($sp)
	
	lw $t0, d_ptr
	lw $t1, -4($t0)
	lw $t2, -8($t0)
	addi $t0, $t0, -4
	sw $t0, d_ptr
	
	lw $t3, opt_o1
	beq $t3, $zero, gen_op_normal
	
	li $t3, 43
	beq $a0, $t3, o1_decode
	li $t3, 45
	bne $a0, $t3, gen_op_normal
	
o1_decode:
	lw $t3, code_ptr
	lw $t4, -4($t3)
	
	srl $t5, $t4, 26
	li $t6, 8
	bne $t5, $t6, gen_op_normal
	
	srl $t5, $t4, 21
	andi $t5, $t5, 0x1F
	bne $t5, $zero, gen_op_normal
	
	srl $t5, $t4, 16
	andi $t5, $t5, 0x1F
	bne $t5, $t1, gen_op_normal
	
	andi $t6, $t4, 0xFFFF
    	
    	li $t5, 45
    	bne $a0, $t5, o1_emit
    	subu $t6, $zero, $t6
    	
o1_emit:
	addi $t3, $t3, -4
	sw $t3, code_ptr
	
	li $a0, 8
	move $a1, $t2
	move $a2, $t2
	move $a3, $t6
	jal enc_i
	
	move $a0, $v0
	jal emit
	j gen_op_end

gen_op_normal:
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
    move $a0, $t2
    move $a1, $t1
    move $a2, $t2
    move $a3, $t0
    jal enc_r

    move $a0, $v0
    jal emit

gen_op_end:
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

gen_end:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    sll $t0, $a0, 2
    li $a0, 43
    li $a1, 4
    li $a2, 8
    move $a3, $t0
    jal enc_i
    move $a0, $v0
    jal emit

    li $a0, 8
    li $a1, 0
    li $a2, 2
    li $a3, 0x20
    jal enc_r
    move $a0, $v0
    jal emit

    li $a0, 31
    li $a1, 0
    li $a2, 0
    li $a3, 0x08
    jal enc_r
    move $a0, $v0
    jal emit

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# =====================================================
# TV2 - PARSER
# =====================================================
peek:
    lw $t0, str_ptr
peek_loop:
    lbu $v0, 0($t0)
    li $t1, 32
    beq $v0, $t1, peek_skip
    li $t1, 9
    beq $v0, $t1, peek_skip
    sw $t0, str_ptr
    jr $ra
peek_skip:
    addi $t0, $t0, 1
    j peek_loop

expr:
    addi $sp, $sp, -4
    sw $ra, 0($sp)
    jal sum
expr_loop:
    jal peek
    li $t0, 60
    bne $v0, $t0, expr_done
    lw $t0, str_ptr
    addi $t0, $t0, 1
    sw $t0, str_ptr
    jal sum
    li $a0, 60
    jal gen_op
    j expr_loop
expr_done:
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

sum:
    addi $sp, $sp, -8
    sw $ra, 4($sp)
    sw $s0, 0($sp)
    jal factor
sum_loop:
    jal peek
    li $t0, 43
    beq $v0, $t0, sum_op
    li $t0, 45
    bne $v0, $t0, sum_done
sum_op:
    move $s0, $v0
    lw $t0, str_ptr
    addi $t0, $t0, 1
    sw $t0, str_ptr
    jal factor
    move $a0, $s0
    jal gen_op
    j sum_loop
sum_done:
    lw $s0, 0($sp)
    lw $ra, 4($sp)
    addi $sp, $sp, 8
    jr $ra

factor:
    addi $sp, $sp, -4
    sw $ra, 0($sp)
    jal peek
    li $t0, 40
    bne $v0, $t0, fac_chk_num
    lw $t0, str_ptr
    addi $t0, $t0, 1
    sw $t0, str_ptr
    jal expr
    jal peek
    li $t0, 41
    bne $v0, $t0, fac_e1
    lw $t0, str_ptr
    addi $t0, $t0, 1
    sw $t0, str_ptr
    j fac_done
fac_chk_num:
    blt $v0, 48, fac_chk_var
    bgt $v0, 57, fac_chk_var
    lw $t3, str_ptr
    move $t0, $t3
    li $t1, 0
fac_num_loop:
    lbu $t2, 0($t0)
    blt $t2, 48, fac_num_end
    bgt $t2, 57, fac_num_end
    addi $t2, $t2, -48
    mul $t1, $t1, 10
    add $t1, $t1, $t2
    bgt $t1, 32767, fac_e2
    addi $t0, $t0, 1
    j fac_num_loop
fac_num_end:
    sw $t0, str_ptr
    lw $t4, d_ptr
    la $t5, TRd
    addi $t5, $t5, 32
    bge $t4, $t5, fac_e3
    move $a0, $t1
    jal gen_const
    j fac_done
fac_chk_var:
    blt $v0, 97, fac_e1
    bgt $v0, 104, fac_e1
    lw $t3, str_ptr
    addi $t1, $v0, -97
    addi $t0, $t3, 1
    sw $t0, str_ptr
    lw $t4, d_ptr
    la $t5, TRd
    addi $t5, $t5, 32
    bge $t4, $t5, fac_e3
    move $a0, $t1
    jal gen_var
    j fac_done
fac_e1:
    li $a0, 1
    lw $a1, str_ptr
    j compile_err
fac_e2:
    li $a0, 2
    move $a1, $t3
    j compile_err
fac_e3:
    li $a0, 3
    move $a1, $t3
    j compile_err
fac_done:
    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# =====================================================
# TV3 - COMPILE & COMPILE_ERR
# =====================================================
compile:
    addi $sp, $sp, -8
    sw $ra, 4($sp)
    sw $s0, 0($sp)
    sw $sp, err_sp

    sw $a0, str_base
    sw $a0, str_ptr

    la $t0, code
    sw $t0, code_ptr

    la $t0, TRd
    sw $t0, d_ptr

    jal peek
    blt $v0, 97, compile_e1
    bgt $v0, 104, compile_e1

    addi $s0, $v0, -97

    lw $t0, str_ptr
    addi $t0, $t0, 1
    sw $t0, str_ptr

    jal peek
    li $t0, 61
    bne $v0, $t0, compile_e1

    lw $t0, str_ptr
    addi $t0, $t0, 1
    sw $t0, str_ptr

    jal expr

    jal peek
    beq $v0, $zero, compile_success
    li $t0, 10
    bne $v0, $t0, compile_e1

compile_success:
    move $a0, $s0
    jal gen_end

    li $v0, 0
    move $v1, $s0
    j compile_return

compile_e1:
    li $a0, 1
    lw $a1, str_ptr
    j compile_err

compile_err:
    lw $sp, err_sp
    lw $t0, str_base
    subu $v1, $a1, $t0
    addi $v1, $v1, 1
    move $v0, $a0

compile_return:
    lw $ra, 4($sp)
    lw $s0, 0($sp)
    addi $sp, $sp, 8
    jr $ra
