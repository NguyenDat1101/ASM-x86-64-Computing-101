set disassembly-flavor intel
set debuginfod enabled off
set breakpoint pending on
set confirm off
handle SIGTRAP nostop noprint nopass
file /challenge/embryogdb_level5
start

break *main+0x31e
commands
	silent
	set $myVAR = *(unsigned long long*)($rbp-0x18)
	printf "current: %llx\n", $myVAR
	continue
end
continue
