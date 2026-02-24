.section .start
.globl start

start:
    # Initialisation des registres
    li x5, 0x8         
    li x6, 0x7         
    li x7, 0           
    li x28, 0          
    li t5, 16          

loop:
    andi t4, x6, 1     
    beq t4, x0, skip   
    add x28, x28, x5   

skip:
    slli x5, x5, 1     
    srli x6, x6, 1     
    addi x7, x7, 1     
    bne x7, t5, loop   

end:
    nop               
    .end start

