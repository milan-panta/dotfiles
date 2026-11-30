" MIPS32 assembly in the MARS/Saturn dialect
if exists("b:current_syntax")
  finish
endif

syn iskeyword @,48-57,_,.
syn case match

syn keyword mipsTodo contained TODO FIXME XXX NOTE
syn match mipsComment "#.*$" contains=mipsTodo,@Spell

syn match mipsLabel "^\s*[A-Za-z_.$][A-Za-z0-9_.$]*:"
syn match mipsDirective "\.\a\w*\>"

syn match mipsRegister "\$\%(zero\|at\|v[01]\|a[0-3]\|t[0-9]\|s[0-7]\|k[01]\|gp\|sp\|fp\|ra\)\>"
syn match mipsRegister "\$f\=\%(3[01]\|[12]\=[0-9]\)\>"

syn match mipsNumber "\%(^\|[^A-Za-z0-9_.$]\)\zs-\=\d\+\>"
syn match mipsNumber "\<0[xX]\x\+\>"
syn match mipsEscape contained "\\."
syn region mipsString start=+"+ skip=+\\.+ end=+"+ oneline contains=mipsEscape
syn match mipsChar "'\%(\\.\|[^\\']\)'" contains=mipsEscape

" Arithmetic and logic
syn keyword mipsInstruction add addu addi addiu sub subu mul mult multu div divu
syn keyword mipsInstruction madd maddu msub msubu mfhi mflo mthi mtlo clo clz
syn keyword mipsInstruction and andi or ori xor xori nor
syn keyword mipsInstruction sll srl sra sllv srlv srav
syn keyword mipsInstruction slt slti sltu sltiu movn movz lui
" Memory
syn keyword mipsInstruction lw lh lhu lb lbu sw sh sb lwl lwr swl swr ll sc
" Control flow
syn keyword mipsInstruction beq bne bgez bgtz blez bltz bgezal bltzal j jal jr jalr
syn keyword mipsInstruction syscall break eret nop teq tne tge tgeu tlt tltu
" Coprocessors
syn keyword mipsInstruction mfc0 mtc0 mfc1 mtc1 lwc1 swc1 ldc1 sdc1 bc1t bc1f
syn keyword mipsInstruction add.s sub.s mul.s div.s abs.s neg.s sqrt.s mov.s
syn keyword mipsInstruction add.d sub.d mul.d div.d abs.d neg.d sqrt.d mov.d
syn keyword mipsInstruction c.eq.s c.lt.s c.le.s c.eq.d c.lt.d c.le.d
syn keyword mipsInstruction cvt.s.w cvt.w.s cvt.d.w cvt.w.d cvt.s.d cvt.d.s

" Pseudo-instructions the assembler expands
syn keyword mipsPseudo li la move b beqz bnez bge bgt ble blt bgeu bgtu bleu bltu
syn keyword mipsPseudo neg negu not abs rem remu mulo mulou rol ror subi subiu
syn keyword mipsPseudo seq sne sge sgt sle sgeu sgtu sleu l.s s.s l.d s.d

hi def link mipsTodo Todo
hi def link mipsComment Comment
hi def link mipsLabel Function
hi def link mipsDirective PreProc
hi def link mipsRegister Identifier
hi def link mipsNumber Number
hi def link mipsEscape SpecialChar
hi def link mipsString String
hi def link mipsChar Character
hi def link mipsInstruction Keyword
hi def link mipsPseudo Macro

let b:current_syntax = "mips"
