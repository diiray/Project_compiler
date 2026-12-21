.data
vars: .word 18, 25, 3, 92, 0, 0, 0, 0
vars_init: .word 18, 25, 3, 92, 0, 0, 0, 0
code: .space 512
code_ptr: .word code

TRd: .word 8, 9, 10, 11, 12, 13, 14, 15
d_ptr: .word TRd

newline: .asciiz "\n"
str_ptr: .word 0
str_base: .word 0                 # luu dia chi cot dau
err_sp: .word 0                   # cot moc sp dau compile
err_col: .word 0
buf_in: .space 84
prompt: .asciiz "> "
eq_str: .asciiz " = "
err_p1: .asciiz "Loi E"
err_p2: .asciiz " tai cot "
o1_str: .asciiz "O1 = "

demo0: .asciiz "e = a + 5"
demo1: .asciiz "e = a + (b - 3)"
demo2: .asciiz "f = d - b - c"
demo3: .asciiz "g = a + b < d - 70"
demo4: .asciiz "h = (a < b) + (c < d) - 1"
demo5: .asciiz "e = e + 1"
demo_list: .word demo0, demo1, demo2, demo3, demo4, demo5

opt_o1: .word 0 # 0 = O1 tat (mac dinh), 1 = O1 bat
.text
.globl main

# =====================================================
# MAIN - doc tung dong tu ban phim
# Enter tren dong trong de thoat.
# '!' de bat/tat toi uu O1.
# '#' de chay che do demo 6 cau (Bang 13).
# =====================================================
main:
main_loop:
    la $a0, prompt
    li $v0, 4
    syscall

    la $a0, buf_in
    li $a1, 84
    li $v0, 8
    syscall

    # Neu ky tu dau la newline hoac NUL thi thoat
    la $t0, buf_in
    lbu $t1, 0($t0)
    li $t2, 10
    beq $t1, $t2, main_exit
    beq $t1, $zero, main_exit

    # Kiem tra lenh '!' (bat/tat O1)
    li $t2, 33                   # '!'
    bne $t1, $t2, chk_demo
    lbu $t3, 1($t0)
    li $t2, 10
    beq $t3, $t2, toggle_o1
    beq $t3, $zero, toggle_o1

chk_demo:
    # Kiem tra lenh '#' (che do demo 6 cau)
    li $t2, 35                   # '#'
    bne $t1, $t2, run_normal
    lbu $t3, 1($t0)
    li $t2, 10
    beq $t3, $t2, run_demo
    beq $t3, $zero, run_demo

run_normal:
    la $a0, buf_in
    jal exec_line
    j main_loop

toggle_o1:
    lw $t0, opt_o1
    xori $t0, $t0, 1
    sw $t0, opt_o1

    la $a0, o1_str
    li $v0, 4
    syscall

    move $a0, $t0
    li $v0, 1
    syscall

    la $a0, newline
    li $v0, 4
    syscall
    j main_loop

run_demo:
    # Khoi phuc gia tri ban dau cua vars truoc khi chay 6 cau demo
    la $t0, vars_init
    la $t1, vars
    li $t2, 8
demo_reset_loop:
    lw $t3, 0($t0)
    sw $t3, 0($t1)
    addi $t0, $t0, 4
    addi $t1, $t1, 4
    addi $t2, $t2, -1
    bne $t2, $zero, demo_reset_loop

    la $s0, demo_list
    li $s1, 6
demo_loop:
    la $a0, prompt
    li $v0, 4
    syscall

    lw $s2, 0($s0)
    move $a0, $s2
    li $v0, 4
    syscall

    la $a0, newline
    li $v0, 4
    syscall

    move $a0, $s2
    jal exec_line

    addi $s0, $s0, 4
    addi $s1, $s1, -1
    bne $s1, $zero, demo_loop
    j main_loop

main_exit:
    li $v0, 10
    syscall

# =====================================================
# TV1 - ENCODING / CODE GENERATION
# =====================================================

# Tham so : $a0 = rs, $a1 = rt, $a2 = rd, $a3 = funct
# Ket qua : $v0 = ma may dinh dang R
# Thanh ghi thay doi: $t0, $t1, $v0
enc_r:
    li $t0, 0                    # ma may

    andi $t1, $a0, 0x1F          # rs
    or $t0, $t0, $t1
    sll $t0, $t0, 5

    andi $t1, $a1, 0x1F          # rt
    or $t0, $t0, $t1
    sll $t0, $t0, 5

    andi $t1, $a2, 0x1F          # rd
    or $t0, $t0, $t1
    sll $t0, $t0, 11

    andi $t1, $a3, 0x3F          # funct
    or $t0, $t0, $t1

    move $v0, $t0
    jr $ra

# Tham so : $a0 = op, $a1 = rs, $a2 = rt, $a3 = immediate
# Ket qua : $v0 = ma may dinh dang I
# Thanh ghi thay doi: $t0, $t1, $v0
enc_i:
    li $t0, 0

    andi $t1, $a0, 0x3F          # opcode
    or $t0, $t0, $t1
    sll $t0, $t0, 5

    andi $t1, $a1, 0x1F          # rs
    or $t0, $t0, $t1
    sll $t0, $t0, 5

    andi $t1, $a2, 0x1F          # rt
    or $t0, $t0, $t1
    sll $t0, $t0, 16

    andi $t1, $a3, 0xFFFF        # immediate
    or $t0, $t0, $t1

    move $v0, $t0
    jr $ra

# Tham so : $a0 = lenh 32 bit
# Ket qua : Khong co (ghi vao vung code)
# Thanh ghi thay doi: $t0
emit:
    lw $t0, code_ptr             # lay dia chi code ra
    sw $a0, 0($t0)               # luu ma may vao dia chi
    addi $t0, $t0, 4             # cap nhat dia chi ke tiep
    sw $t0, code_ptr
    jr $ra

# Tham so : $a0 = hang so n
# Ket qua : Khong co
# Thanh ghi thay doi: $a0-$a3, $t0, $t1, $v0
gen_const:
    addi $sp, $sp, -8
    sw $ra, 0($sp)
    sw $s0, 4($sp)

    move $s0, $a0

    lw $t0, d_ptr
    lw $t1, 0($t0)
    addi $t0, $t0, 4
    sw $t0, d_ptr

    li $a0, 8                    # addi
    li $a1, 0                    # rs = $zero
    move $a2, $t1                # rt = thanh ghi tam
    move $a3, $s0                # immediate
    jal enc_i

    move $a0, $v0
    jal emit

    lw $ra, 0($sp)
    lw $s0, 4($sp)
    addi $sp, $sp, 8
    jr $ra

# Tham so : $a0 = chi so k cua bien
# Ket qua : Khong co
# Thanh ghi thay doi: $a0-$a3, $t0-$t2, $v0
gen_var:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    lw $t0, d_ptr
    lw $t1, 0($t0)
    addi $t0, $t0, 4
    sw $t0, d_ptr

    sll $t2, $a0, 2              # offset

    li $a0, 35                   # lw
    li $a1, 4                    # base = $a0
    move $a2, $t1                # thanh ghi dich
    move $a3, $t2                # immediate
    jal enc_i

    move $a0, $v0
    jal emit

    lw $ra, 0($sp)
    addi $sp, $sp, 4
    jr $ra

# Dau vao: $a0 = ma ascii
# Dau ra: Khong co
# Thanh ghi su dung: $a0, $a1, $a2, $a3, $t0, $t1, $t2, $t3, $t4, $t5, $t6, $v0, $sp, $ra
gen_op:
	addi $sp, $sp, -4
	sw $ra, 0($sp)
	
	lw $t0, d_ptr
	lw $t1, -4($t0)		#rt
	lw $t2, -8($t0)		#rs
	addi $t0, $t0, -4
	sw $t0, d_ptr
	
	lw $t3, opt_o1		#neu O1 dang tat thi sinh lenh thuong
	beq $t3, $zero, gen_op_normal
	
	li $t3, 43
	beq $a0, $t3, o1_decode
	li $t3, 45
	bne $a0, $t3, gen_op_normal
	
o1_decode:
	lw $t3, code_ptr
	lw $t4, -4($t3)
	
	srl $t5, $t4, 26	#op = bit [31..26]
	li $t6, 8
	bne $t5, $t6, gen_op_normal
	
	srl $t5, $t4, 21
	andi $t5, $t5, 0x1F
	bne $t5, $zero, gen_op_normal
	
	srl $t5, $t4, 16	#ktra rt == tr(d-1)
	andi $t5, $t5, 0x1F
	bne $t5, $t1, gen_op_normal
	
	andi $t6, $t4, 0xFFFF
    	
    	li $t5, 45		# Neu la phep tru '-' thi doi dau thanh -n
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

# Dau vao: $a0 = chi so k cua bien ve trai trong mang vars
# Dau ra: Khong co
# Thanh ghi su dung: $a0, $a1, $a2, $a3, $t0, $t1, $v0, $sp, $ra
gen_end:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    sll $t0, $a0, 2              # offset bien thu k

    li $a0, 43                   # sw $t0, offset($a0)
    li $a1, 4
    li $a2, 8
    move $a3, $t0
    jal enc_i

    move $a0, $v0
    jal emit

    li $a0, 8                    # add $v0, $t0, $zero
    li $a1, 0
    li $a2, 2
    li $a3, 0x20
    jal enc_r

    move $a0, $v0
    jal emit

    li $a0, 31                   # jr $ra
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

# Tham so : Khong co (doc str_ptr)
# Ket qua : $v0 = ky tu khac khoang trang ke tiep
# Thanh ghi thay doi: $t0, $t1, $v0
peek:
    lw $t0, str_ptr
peek_loop:
    lbu $v0, 0($t0)
    li $t1, 32                   # dau cach
    beq $v0, $t1, peek_skip
    li $t1, 9                    # tab
    beq $v0, $t1, peek_skip
    sw $t0, str_ptr
    jr $ra
peek_skip:
    addi $t0, $t0, 1
    j peek_loop

# Tham so : Khong co
# Ket qua : Khong co
# Thanh ghi thay doi: $a0, $t0, $v0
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

# Tham so : Khong co
# Ket qua : Khong co
# Thanh ghi thay doi: $a0, $t0, $v0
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

# Tham so : Khong co
# Ket qua : Khong co (hoac nhay compile_err neu loi)
# Thanh ghi thay doi: $a0, $a1, $t0-$t5, $v0
factor:
    addi $sp, $sp, -4
    sw $ra, 0($sp)

    jal peek

    li $t0, 40                   # '('
    bne $v0, $t0, fac_chk_num

    lw $t0, str_ptr
    addi $t0, $t0, 1
    sw $t0, str_ptr

    jal expr

    jal peek
    li $t0, 41                   # ')'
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
# TV3 - COMPILE
# Tham so : $a0 = dia chi chuoi nguon
# Ket qua : $v0 = 0 neu thanh cong, 1/2/3 neu loi
#           $v1 = k neu thanh cong, cot loi neu that bai
# Thanh ghi thay doi: $a0, $a1, $t0-$t5, $v0, $v1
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

# =====================================================
# COMPILE_ERR
# Tham so : $a0 = ma loi, $a1 = dia chi ky tu loi
# Ket qua : $v0 = ma loi, $v1 = cot loi (bat dau tu 1)
# Thanh ghi thay doi: $t0, $v0, $v1, $sp
# =====================================================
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

# =====================================================
# TV3 - EXEC_LINE
# Tham so : $a0 = dia chi chuoi nguon
# Ket qua : Khong co (in ma may, ket qua hoac thong bao loi)
# Thanh ghi thay doi: $a0, $t0-$t9, $v0, $v1, $ra
# =====================================================
exec_line:
    addi $sp, $sp, -20
    sw $ra, 0($sp)
    sw $s0, 4($sp)
    sw $s1, 8($sp)
    sw $s2, 12($sp)
    sw $s3, 16($sp)

    jal compile
    bne $v0, $zero, exec_err

    move $s0, $v1               # chi so bien dich

    la $s1, code
    lw $s2, code_ptr

exec_print_code:
    beq $s1, $s2, exec_run

    lw $a0, 0($s1)
    li $v0, 34                  # syscall 34: in hex (MARS)
    syscall

    la $a0, newline
    li $v0, 4
    syscall

    addi $s1, $s1, 4
    j exec_print_code

exec_run:
    la $a0, vars
    la $t9, code
    jalr $t9

    move $s3, $v0

    addi $a0, $s0, 97
    li $v0, 11
    syscall

    la $a0, eq_str
    li $v0, 4
    syscall

    move $a0, $s3
    li $v0, 1
    syscall

    la $a0, newline
    li $v0, 4
    syscall
    j exec_line_end

exec_err:
    move $s2, $v0
    move $s3, $v1

    la $a0, err_p1
    li $v0, 4
    syscall

    move $a0, $s2
    li $v0, 1
    syscall

    la $a0, err_p2
    li $v0, 4
    syscall

    move $a0, $s3
    li $v0, 1
    syscall

    la $a0, newline
    li $v0, 4
    syscall

exec_line_end:
    lw $ra, 0($sp)
    lw $s0, 4($sp)
    lw $s1, 8($sp)
    lw $s2, 12($sp)
    lw $s3, 16($sp)
    addi $sp, $sp, 20
    jr $ra
