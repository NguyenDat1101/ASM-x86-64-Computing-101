
.intel_syntax noprefix

.section .data

sockaddr:
    .word 2              #sin_family = AF_INET
    .word 0x5000         #port 80 (network byte order)
    .long 0              #sin_addr = 0.0.0.0
    .quad 0              #padding

#HTTP response header
http_response:
    .ascii "HTTP/1.0 200 OK\r\n\r\n"

read_request:
    .zero 1024

URL_Path:
    .zero 1024

.globl _start
.section .text

_start:

	#socket()
    mov rdi, 2            #AF_INET
    mov rsi, 1            #SOCK_STREAM
    mov rdx, 0            #protocol = 0
    mov rax, 41           
    syscall

    mov r12, rax          #listening socket FD

	#bind()
    mov rdi, r12          #listening socket FD
    lea rsi, [rip + sockaddr]
    mov rdx, 16           #sizeof(sockaddr_in)
    mov rax, 49          
    syscall

	#listen()
    mov rdi, r12
    mov rsi, 0            #backlog = 0
    mov rax, 50          
    syscall

Loop:

	#accept()
    mov rdi, r12
    mov rsi, 0
    mov rdx, 0
    mov rax, 43           
    syscall

    mov r15, rax          #client socket FD

    #fork()
    mov rax, 57
    syscall

    cmp rax, 0
    je child_process

parent_process:
    #close client socket
    mov rdi, r15
    mov rax, 3
    syscall
    
    jmp Loop

child_process:

    #close listening FD
    mov rdi, r12
    mov rax, 3
    syscall

	#read()
    mov rdi, r15
    lea rsi, [rip + read_request]
    mov rdx, 1024
    mov rax, 0            
    syscall

    mov rbp, rax #req_len

    lea rbx, [rip + read_request] #Method

    cmp BYTE PTR [rbx], 0x47
    je GET_METHOD

    cmp BYTE PTR [rbx], 0x50
    je POST_METHOD

    jmp Exit

GET_METHOD:

    lea rbx, [rip + read_request + 4]

find_end_GET:
    cmp BYTE PTR [rbx], 0x20
    je found_end_GET

    inc rbx
    jmp find_end_GET

found_end_GET:
    mov BYTE PTR [rbx], 0

	#open()
    lea rdi, [rip + read_request + 4]
    mov rsi, 0  #RDONLY
    mov rax, 2         
    syscall

    mov r14, rax    #file FD

    #read()
	mov rdi, r14
    lea rsi, [rip + URL_Path]
    mov rdx, 1024
    mov rax, 0
    syscall

    mov r13, rax    #Byte

    #close()
    mov rdi, r14
    mov rax, 3
    syscall

    #write()
    mov rdi, r15
    lea rsi, [rip + http_response]
    mov rdx, 19
    mov rax, 1
    syscall

    #write()
    mov rdi, r15
    lea rsi, [rip + URL_Path]
    mov rdx, r13
    mov rax, 1
    syscall

    #close()
    mov rdi, r15
    mov rax, 3
    syscall

    jmp Exit
POST_METHOD:
    lea rbx, [rip + read_request + 5]

find_end_POST:
    cmp BYTE PTR [rbx], 0x20
    je found_end_POST

    inc rbx
    jmp find_end_POST

found_end_POST:
    mov BYTE PTR [rbx], 0

    #open()
    lea rdi, [rip + read_request + 5]
    mov rsi, 577
    mov rdx, 420
    mov rax, 2
    syscall

    PUSH rax #open_fd

    lea r14, [rip + read_request]
    lea rdx, [r14 + rbp]    

find_body:
    lea rax, [rbx + 4]
    cmp rax, rdx
    ja not_found_body

    cmp DWORD PTR [rbx], 0x0A0D0A0D
    je found_body

    inc rbx
    jmp find_body

not_found_body:
    jmp Exit

found_body:
    lea rbx, [rbx + 4] #body_address
    PUSH rbx

    lea r14, [rip + read_request] #read_request
    sub rbx, r14 #body_offset
    sub rbp, rbx #body_len

    POP rbx
    POP rax

    mov r14, rax #file_fd

    #write()
    mov rdi, r14
    mov rsi, rbx
    mov rdx, rbp
    mov rax, 1
    syscall

    #close(file_fd)
    mov rdi, r14
    mov rax, 3
    syscall 

    #response 200 OK
    mov rdi, r15
    lea rsi, [rip + http_response]
    mov rdx, 19
    mov rax, 1
    syscall

    mov rdi, r15
    mov rax, 3
    syscall

Exit:
    mov rdi, 0
    mov rax, 60
    syscall