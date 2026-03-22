  ;[dollarhex off] ; only in 3.0 onwards apparently
  CPU 8086
  BITS 16
  
  UART_RBR equ 0x00
  UART_THR equ 0x00
  UART_IER equ 0x01
  UART_IIR equ 0x02
  UART_FCR equ 0x02
  UART_LCR equ 0x03
  UART_MCR equ 0x04
  UART_LSR equ 0x05
  UART_MSR equ 0x06
  UART_SCR equ 0x07
  UART_DLL equ 0x00
  UART_DLH equ 0x01

  PIC_CMD equ 0x10
  PIC_DATA equ 0x11
  PIC_EOI equ 0x20

  PIT_CTR0 equ 0x08
  PIT_CTR1 equ 0x09
  PIT_CTR2 equ 0x0a
  PIT_CTRL equ 0x0b

  ORG 0xC0000
start:
  cli
  mov ax, 0x0000
  mov ss, ax
  mov ax, 0xc000
  mov ds, ax
  mov es, ax

  mov al, 0x80
  out UART_LCR, al ; dlab on
  mov al, 0x00
  out UART_DLH, al
  mov al, 0x0c
  out UART_DLL, al ; div = 12 = 9600 @ 1.8432mhz
  mov al, 0x00
  out UART_LCR, al ; dlab off
  mov al, 0b00000011 ; 8n1 no break
  out UART_LCR, al
  ; uart should now be ready

  ; pic initialization
  mov al, 0b00010011 ; edge trigger single icw4
  out PIC_CMD, al
  mov al, 0x20 ; vector offset
  out PIC_DATA, al ; icw2
  mov al, 0b00000001 ; non nested non buffered normal eoi x86
  out PIC_DATA, al
  mov al, 0xff
  out PIC_DATA, al ; mask all interrupts

  ; pit initialization
  mov al, 0b00110110 ; channel 0 mode 3 binary
  out PIT_CTRL, al
  mov al, 0xff
  out PIT_CTR0, al
  mov al, 0xff
  out PIT_CTR0, al ; counter of ffff

  mov si, vector_table
  push es
  mov ax, 0x0000
  mov es, ax
  mov di, 0x0000
  mov cx, vector_table_end - vector_table
  rep movsb
  pop es
  
  mov al, 'X'
  call putchar
  call primes
  ;mov al, 0xfe
  ;out PIC_DATA, al ; unmask irq0
  ;sti
waitloop:	
  jmp waitloop

putchar: ; character in al
  push ax
.loop:
  in al, UART_LSR
  and al, 0x20 ; THR empty
  je .loop
  pop ax
  out UART_THR, al
  ret

blank_irq:
  mov al, 'S'
  call putchar
  iret

timer_irq:
  mov al, 'I'
  call putchar
  mov al, PIC_EOI
  out PIC_CMD, al
  iret

  t equ 0x0030
  tm equ 0x0032
  f equ 0x0034
primes:
  push ds
  mov ax, 0x1000
  mov ds, ax
  mov ax, 2
  mov [t], ax
.loop:
  shr ax, 1
  mov [tm], ax
  mov byte [f], 0
  mov cl, 2
.inner:
  mov ax, [t]
  idiv cl
  cmp ah, 0
  jne .skip
  mov byte [f], 1
.skip:
  inc cl
  cmp cl, tm
  jnc .inner
  cmp byte [f], 1
  jne .skip2
  push ax
  mov al, '.'
  call putchar
  pop ax
.skip2:
  inc word [t]
  cmp word [t], 200
  jne .loop
  pop ds
  ret

vector_table:
  dw blank_irq, 0xc000 ; divide by zero
  dw blank_irq, 0xc000 ; single step
  dw blank_irq, 0xc000 ; nmi
  dw blank_irq, 0xc000 ; breakpoint
  dw blank_irq, 0xc000 ; overflow
  dw blank_irq, 0xc000 ; reserved
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw blank_irq, 0xc000 ; "
  dw timer_irq, 0xc000
vector_table_end:	
  
  times (131072-16)-($-$$) db 0

  jmp 0xc000:0x0000
  db 11 dup 0
