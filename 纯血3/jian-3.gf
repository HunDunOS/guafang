00 ==============================================================
00  jian.gf -- 卦方汇编器（用卦方自己写）
00  .g 汇编文本 -> .j 目标文件
00 ==============================================================
00
00  第一阶段：最小指令集，跑通再说
00
00  全局状态
ts reg a0 0
00  当前区 0=text 1=rodata 2=bs
tf rlen a7 3 a8
00  三区长度
tf code a7 262144 a8 w1
tf hdr a7 131072 a8 w1
00  机器码缓冲
tf rtcode a7 480 a8 w1
tf rtname a7 192 a8 w1
ts offs a7 12 a8
00  .ng 模块：路径为空就用内置硬编码
ts ngnum a0 0
tf ngbuf a7 65536 a8 w1
00  .ng 里的代码长和符号数
ts ngargs a0 0
ts ngclen a0 0
ts ngsym a0 0

ts yu1len a0 0
ts jout a0 0
ts jis2 a0 0
00  码长
ts src a0 0
00  源缓冲
ts srclen a0 0
00  字符 0 和字符 9（判断数字字符用）
ts ch0 a0 c5 0
ts ch9 a0 c5 9
00  源长
tf tok a7 256 a8 w1
00  当前词
ts toklen a0 0
00  词长
ts labn a7 2048 a8
ts labo a7 2048 a8
ts labl a7 2048 a8
ts labq a7 2048 a8
ts secno a0 0
ts helen a0 0
tf rdbuf a7 262144 a8 w1
ts yu0len a0 0

ts nlab a0 0
ts rln a7 2048 a8
ts rlk a7 2048 a8
ts rnm a7 2048 a8
ts nrel a0 0
00 全局变量表（yu0 区）
ts nglob a0 0
tf gpos a7 2048 a8
tf gsize a7 2048 a8
tf ginit a7 2048 a8
00 字符串表（he 区）
ts nstr a0 0
tf strpos a7 2048 a8
tf slen a7 2048 a8
ts t1 a0 0
ts t2 a0 0
ts t3 a0 0
ts t4 a0 0
ts fv a0 0

00 ============ 出：写一个字节进码 ============
tt emit 01 zb 02 08
    00 secno 1 = yu1 阳（代码）
    t3 a0 secno a1 1
    lr t3 08
        t3 a0 yu1len a3 2097152
        lr t3 08
            code a7 yu1len a8 a0 zb
            yu1len a0 01 yu1len 02 ht 1
        09
        zz 0
    09
    00 secno 2 = he 和（只读）
    t3 a0 secno a1 2
    lr t3 08
        t2 a0 yu1len ht helen
        t3 a0 t2 a3 2097152
        lr t3 08
            code a7 t2 a8 a0 zb
            helen a0 helen ht 1
        09
        zz 0
    09
    00 secno 0 = yu0 阴（数据）
    t3 a0 yu0len a3 2097152
    lr t3 08
        yu0len a0 01 yu0len 02 ht 1
    09
    zz 0
09

00 ============ getb：取源第 i 字节 ============
00 ============ getbyte：安全取源第 i 字节 ============
tt gbyte 01 zi 02 08
    tz gv a0 0
    tz gh a0 0
    tz gp a0 0
    tz gq a0 0
    gv a0 0
    gq a0 zi a3 srclen
    lr gq 08
        gp a0 src ht zi
        gv a0 fh 01 gp 02
        gv a0 01 gv 02 hs 255
    09
    gh a0 zi a6 srclen
    lr gh 08
        gp a0 zi hz srclen
        gv a0 rtname a7 gp a8
    09
    zz gv
09

00 ============ isws：空白判断 ============
tt isws 01 zc 02 08
    tz r a0 0
    t3 a0 zc a1 c0
    lr t3 08
        r a0 1
    09
    t3 a0 zc a1 c3
    lr t3 08
        r a0 1
    09
    t3 a0 zc a1 c1
    lr t3 08
        r a0 1
    09
    t3 a0 zc a1 c2
    lr t3 08
        r a0 1
    09
    zz r
09

00 ============ skipws：跳空白，返回位置或 -1 ============
tt skipws 01 zp a9 lim 02 08
    tz c a0 0
    tz w a0 0
    ll zp a3 lim 08
        c a0 gbyte 01 zp 02
        w a0 isws 01 c 02
        t3 a0 w a1 0
        lr t3 08
            ls
        09
        zp a0 01 zp 02 ht 1
    09
    zz zp
09

00 ============ readtok：从 p 取一个词到 tok[]，返回新位置 ============
tt readtok 01 zp a9 lim 02 08
    tz n a0 0
    tz c a0 0
    tz w a0 0
    tz cc a0 0
    n a0 0
    t2 a0 lim
    cc a0 1
    ll zp a3 lim 08
        c a0 gbyte 01 zp 02
        w a0 isws 01 c 02
        t3 a0 w a1 1
        lr t3 08
            ls
        09
        00 遇到非文字字符（逗号、括号等）也停
        t3 a0 c a3 ch0
        lr t3 08
            ls
        09
        00 ] 也停（93）
        t3 a0 c a1 a8
        lr t3 08
            ls
        09
        t3 a0 c a1 a9
        lr t3 08
            ls
        09
        t3 a0 c a1 a7
        lr t3 08
            ls
        09
        t3 a0 c a1 a8
        lr t3 08
            ls
        09
        t3 a0 n a3 250
        lr t3 08
            tok a7 n a8 a0 c
            n a0 01 n 02 ht 1
        09
        zp a0 01 zp 02 ht 1
        cc a0 zp a3 lim
    09
    tok a7 n a8 a0 0
    toklen a0 n
    zz zp
09

00 ============ tokeq：tok[0..toklen] 是否等于字符串 s ============
tt tokeq 01 s 02 08
    tz i a0 0
    tz c a0 0
    tz e a0 0
    tz sle a0 0
    i a0 0
    sle a0 toklen
    ll i a3 sle 08
        c a0 tok a7 i a8
        t3 a0 s ht i
        e a0 fh 01 t3 02
        e a0 01 e 02 hs 255
        t3 a0 c a2 e 
        lr t3 08
            zz 0
        09
        i a0 01 i 02 ht 1
    09
    t3 a0 s ht toklen
    e a0 fh 01 t3 02
    e a0 01 e 02 hs 255
    t3 a0 e a1 0
    lr t3 08
        zz 1
    09
    zz 0
09

00 ============ toknum：tok 是否纯十进制，返回数值或 -1 ============
tt toknum 01 02 08
    tz i a0 0
    tz c a0 0
    tz v a0 0
    tz d a0 0
    t3 a0 toklen a1 0
    lr t3 08
        zz 0 hz 1
    09
    i a0 0
    v a0 0
    t2 a0 toklen
    ll i a3 t2 08
        c a0 tok a7 i a8
        t3 a0 c a3 ch0
        lr t3 08
            zz 0 hz 1
        09
        t3 a0 c a4 ch9
        lr t3 08
            zz 0 hz 1
        09
        v a0 01 v 02 hh 10
        d a0 01 c 02 hz c5 0
        v a0 01 v 02 ht d
        i a0 01 i 02 ht 1
    09
    zz v
09

00 ============ regno：tok 是不是寄存器，返回编号或 -1 ============
00   rax=0 rcx=1 rdx=2 rbx=3 rsp=4 rbp=5 rsi=6 rdi=7
tt regno 01 02 08
    tz r a0 0
    r a0 tokeq 01 03rax03 02
    t3 a0 r a1 1
    lr t3 08
        zz 0
    09
    r a0 tokeq 01 03rcx03 02
    t3 a0 r a1 1
    lr t3 08
        zz 1
    09
    r a0 tokeq 01 03rdx03 02
    t3 a0 r a1 1
    lr t3 08
        zz 2
    09
    r a0 tokeq 01 03rbx03 02
    t3 a0 r a1 1
    lr t3 08
        zz 3
    09
    r a0 tokeq 01 03rsp03 02
    t3 a0 r a1 1
    lr t3 08
        zz 4
    09
    r a0 tokeq 01 03rbp03 02
    t3 a0 r a1 1
    lr t3 08
        zz 5
    09
    r a0 tokeq 01 03rsi03 02
    t3 a0 r a1 1
    lr t3 08
        zz 6
    09
    r a0 tokeq 01 03rdi03 02
    t3 a0 r a1 1
    lr t3 08
        zz 7
    09
    00 8 位寄存器别名（al/bl/cl/dl 等，映射到 64 位编号）
    r a0 tokeq 01 03al03 02
    t3 a0 r a1 1
    lr t3 08
        zz 0
    09
    r a0 tokeq 01 03bl03 02
    t3 a0 r a1 1
    lr t3 08
        zz 3
    09
    r a0 tokeq 01 03cl03 02
    t3 a0 r a1 1
    lr t3 08
        zz 1
    09
    r a0 tokeq 01 03dl03 02
    t3 a0 r a1 1
    lr t3 08
        zz 2
    09
    zz 0 hz 1
09

00 ============ reg3：寄存器编号的低 3 位 ============
tt reg3 01 zn 02 08
    tz v a0 0
    v a0 01 zn 02 hs 7
    zz v
09

00 ============ putlab：记标号，名字在源里的位置 + 当前码长 ============
tt putlab 01 zp a9 zn 02 08
    tz pv a0 0
    t3 a0 nlab a3 8000
    lr t3 08
        labn a7 nlab a8 a0 zp
        pv a0 yu1len
        t3 a0 secno a1 2
        lr t3 08
            pv a0 helen
        09
        labo a7 nlab a8 a0 pv
        labl a7 nlab a8 a0 zn
        labq a7 nlab a8 a0 secno
        nlab a0 01 nlab 02 ht 1
    09
    zz 0
09

00 ============ putrel：记一笔待补 ============
tt putrel 01 zat a9 kind a9 rp 02 08
    t3 a0 nrel a3 8000
    lr t3 08
        rln a7 nrel a8 a0 zat
        rlk a7 nrel a8 a0 kind
        rnm a7 nrel a8 a0 rp
        nrel a0 01 nrel 02 ht 1
    09
    zz 0
09

00 ============ findlab：按名查找标号，返回偏移或 -1 ============
00   p 是源里名字起点，n 是名字长度
tt findlab 01 zp a9 zn 02 08
    tz i a0 0
    tz j a0 0
    tz c a0 0
    tz e a0 0
    tz ok a0 0
    i a0 0
    t2 a0 nlab
    ll i a3 t2 08
        ok a0 1
        j a0 0
        t2 a0 zn
        ll j a3 t2 08
            t1 a0 labn a7 i a8
            t1 a0 01 t1 02 ht j
            c a0 gbyte 01 t1 02
            t2 a0 01 zp 02 ht j
            e a0 gbyte 01 t2 02
            t3 a0 c a2 e 
            lr t3 08
                ok a0 0 ls
            09
            j a0 01 j 02 ht 1
        09
        lr 01 ok 02 a1 1 08
            t1 a0 labn a7 i a8
            t1 a0 01 t1 02 ht zn
            c a0 gbyte 01 t1 02
            t2 a0 01 zp 02 ht zn
            e a0 gbyte 01 t2 02
            t3 a0 c a1 e 
            lr t3 08
                t3 a0 labo a7 i a8
                zz t3
            09
        09
        i a0 01 i 02 ht 1
    09
    zz 0 hz 1
09


00 ============ erex：出 REX 前缀（W=64位 R/X/B 扩展）============
tt erex 01 bw a9 br a9 bx a9 bb2 02 08
    tz rv a0 0
    rv a0 0
    t1 a0 bw
    lr t1 08
        rv a0 rv ht 8
    09
    t1 a0 br
    lr t1 08
        rv a0 rv ht 4
    09
    t1 a0 bx
    lr t1 08
        rv a0 rv ht 2
    09
    t1 a0 bb2
    lr t1 08
        rv a0 rv ht 1
    09
    t3 a0 rv a6 0
    lr t3 08
        rv a0 rv ht 64
        emit 01 rv 02
    09
    zz 0
09

00 ============ e32：出 4 字节小端 ============
tt e32 01 zv 02 08
    tz b a0 0
    b a0 zv hs 255
    emit 01 b 02
    b a0 zv hl 256 hs 255
    emit 01 b 02
    b a0 zv hl 65536 hs 255
    emit 01 b 02
    b a0 zv hl 16777216 hs 255
    emit 01 b 02
    zz 0
09

00 ============ eins：编一条最小指令 ============
00   mn: 指令在 tok[] 里的偏移（本层先只认 tok 已含指令名）
00   返回 1=认了，0=不认
tt eins 01 lp a9 zle 02 08
    00 ============================================================
    00 eins：单条指令编码
    00
    00 入参 lp/zle：整行范围（lp 行首，zle 行尾）
    00 出：已编码返回 1，不认识返回 0
    00
    00 【纯血3 阶段目标】
    00   先只支持 5 条：push / pop / ret / mov / call
    00   目的是让 .gf → gfx-3 → .g → jian-3 → .j → men-3 → 可执行
    00   这条链先跑通
    00
    00 【待办】后续按优先级补齐
    00   1. 算术：add sub cmp test neg imul shl shr and or xor div
    00   2. 跳转：jmp jz jne je jb jae sete setne
    00   3. 地址：lea
    00   4. 上述每条都要重写操作数解析（见下）
    00
    00 【操作数格式（纯血3 令牌）】
    00   寄存器     rax rbx ... rbp rsp ...
    00   立即数     数字
    00   内存       a7 基址 hz 偏移 a8
    00   分隔       a9
    00 ============================================================
    tz t4 a0 0
    tz t5 a0 0
    tz zbase a0 0
    tz zneg a0 0
    tz zoff a0 0
    tz zmod a0 0
    tz zr2 a0 0
    tz sled a0 0
    tz sw2 a0 0
    tz swe a0 0
    tz sval a0 0
    tz ddbg a0 0
    tz dg a0 0
    tz dv a0 0
    tz dq a0 0
    tz msp a0 0
    00 打点：看 eins 收到的 tok
    putc 01 c5 E 02
    tz dx a0 0
    ll dx a3 toklen 08
        putc 01 tok a7 dx a8 02
        dx a0 01 dx 02 ht 1
    09
    putc 01 c1 02
    tz msb a0 0
    tz msok a0 0
    tz msb2 a0 0
    tz msr a0 0
    tz msbp a0 0
    tz mssg a0 0
    tz msneg a0 0
    tz msn a0 0
    tz msv a0 0
    tz mspn a0 0
    tz msval a0 0
    tz msrg a0 0
    tz msmod a0 0
    tz t2 a0 0
    tz lzc a0 0
    tz lzd a0 0
    tz lze a0 0
    tz lzm a0 0
    tz lzn a0 0
    tz lzv a0 0
    tz lzw a0 0
    tz lzw2 a0 0
    tz lt1 a0 0
    tz lzn2 a0 0
    tz pp2 a0 0
    tz lzq a0 0
    tz lzr a0 0
    tz lzr2 a0 0
    tz lzr3 a0 0
    tz lzb a0 0
    tz lzp a0 0
    tz lzo1 a0 0
    tz lzo2 a0 0
    tz lzr4 a0 0
    tz lzx a0 0
    tz lz1 a0 0
    tz lz2 a0 0
    tz lz3 a0 0
    tz lz4 a0 0
    tz lz5 a0 0
    tz lz6 a0 0
    tz lz7 a0 0
    tz lz8 a0 0
    tz r a0 0
    tz w a0 0
    tz rg a0 0
    tz v a0 0
    tz op a0 0
    tz pp a0 0
    tz ai1 a0 0
    tz ai2 a0 0
    tz ai3 a0 0
    tz ai4 a0 0
    tz ag1 a0 0
    tz ag2 a0 0
    tz ag3 a0 0
    tz ag4 a0 0
    tz ag5 a0 0
    tz ag6 a0 0
    tz ag7 a0 0
    tz sb1 a0 0
    tz sb2 a0 0
    tz sbw a0 0
    tz sbq a0 0
    tz sbn a0 0
    tz cp1 a0 0
    tz cp2 a0 0
    tz ad1 a0 0
    tz ad2 a0 0
    tz od1 a0 0
    tz od2 a0 0
    tz xd1 a0 0
    tz xd2 a0 0
    tz td1 a0 0
    tz td2 a0 0
    tz agw a0 0
    tz adw a0 0
    tz odw a0 0
    tz xdw a0 0
    tz tdw a0 0
    tz rg2 a0 0
    tz w2 a0 0
    tz mz a0 0
    tz mv1 a0 0
    tz mvf a0 0
    tz mvs a0 0
    tz mvn a0 0
    tz mvm a0 0
    tz mvw2 a0 0
    tz mvw a0 0
    tz mvb a0 0
    tz mvc a0 0
    tz mvrb a0 0
    tz mvr5 a0 0
    tz mvm2 a0 0
    tz mvd8 a0 0
    pp a0 lp                00 pp 回到行首
    00 push reg
    putc 01 c5 Z 02
    tz dq a0 0
    ll dq a3 toklen 08
        putc 01 tok a7 dq a8 02
        dq a0 01 dq 02 ht 1
    09
    putc 01 c1 02
    r a0 tokeq 01 03push03 02   00 第一个词是 push 吗
    putc 01 c5 Q 02
    puti 01 r 02
    putc 01 c1 02
    lr r 08                     00 是 push
        pp a0 skipws 01 pp a9 zle 02    00 跳过行首空白
        pp a0 readtok 01 pp a9 zle 02   00 读掉 push 本身
        pp a0 skipws 01 pp a9 zle 02    00 跳过 push 后面的空白
        pp a0 readtok 01 pp a9 zle 02   00 读操作数（rbp 之类）
        w a0 regno 01 02                00 取寄存器编号
        putc 01 c5 R 02
        puti 01 w 02
        putc 01 c1 02
        t3 a0 w a6 0                    00 w 大于等于 0 吗
        lr t3 08                        00 是有效寄存器
            v a0 80 ht w                00 操作码 0x50 加寄存器号
            emit 01 v 02                00 输出这一字节
            zz 1                        00 返回 1
        09
    09
    00 pop reg
    putc 01 c5 N 02
    r a0 tokeq 01 03pop03 02
    putc 01 c5 O 02
    puti 01 r 02
    putc 01 c1 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 pop 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        putc 01 c5 P 02
        puti 01 w 02
        putc 01 c1 02
        t3 a0 w a6 0
        lr t3 08
            v a0 88 ht w
            emit 01 v 02
            zz 1
        09
    09
    00 inc reg
    r a0 tokeq 01 03inc03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        emit 01 72 02
        emit 01 255 02
        op a0 192 ht rg
        emit 01 op 02
        zz 1
    09
    00 dec reg
    r a0 tokeq 01 03dec03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        emit 01 72 02
        emit 01 255 02
        op a0 200 ht rg
        emit 01 op 02
        zz 1
    09
    00 ret
    r a0 tokeq 01 03ret03 02
    lr r 08
        emit 01 195 02
        zz 1
    09
    00 syscall
    r a0 tokeq 01 03syscall03 02
    lr r 08
        emit 01 15 02
        emit 01 5 02
        zz 1
    09
    00 add  rax, rcx    （64 位寄存器-寄存器）
    r a0 tokeq 01 03add03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 add 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        op a0 gbyte 01 pp 02
        t5 a0 op a1 c5 a
        lr t5 08
            op a0 gbyte 01 01 pp 02 ht 1 02
            t5 a0 op a1 c5 9
            lr t5 08
                pp a0 pp ht 2
            09
        09
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        putc 01 c5 A 02
        tz dg a0 0
        ll dg a3 toklen 08
            putc 01 tok a7 dg a8 02
            dg a0 01 dg 02 ht 1
        09
        putc 01 c1 02
        rg a0 regno 01 02
        t3 a0 rg a6 0
        lr t3 08
            emit 01 72 02
            emit 01 1 02
            op a0 rg hs 7
            op a0 op hh 8
            v a0 192 ht op
            op a0 w hs 7
            v a0 v ht op
            emit 01 v 02
            zz 1
        09
        00 不是寄存器：按立即数编（add rax, imm32 → 48 05 imm）
        ag1 a0 toknum 01 02
        emit 01 72 02
        emit 01 129 02
        agw a0 w hs 7
        ag2 a0 192 ht agw
        emit 01 ag2 02
        e32 01 ag1 02
        zz 1
    09
    00 sub  rax, rcx
    r a0 tokeq 01 03sub03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 sub 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        op a0 gbyte 01 pp 02
        t5 a0 op a1 c5 a
        lr t5 08
            op a0 gbyte 01 01 pp 02 ht 1 02
            t5 a0 op a1 c5 9
            lr t5 08
                pp a0 pp ht 2
            09
        09
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        t3 a0 rg a6 0
        lr t3 08
            emit 01 72 02
            emit 01 41 02
            op a0 rg hs 7
            op a0 op hh 8
            v a0 192 ht op
            op a0 w hs 7
            v a0 v ht op
            emit 01 v 02
            zz 1
        09
        00 立即数兜底：-128..127 用 83 /5 ib，否则用 81 /5 id
        sb1 a0 toknum 01 02
        emit 01 72 02
        sbw a0 w hs 7
        t3 a0 sb1 a6 0
        sbq a0 1 hz t3
        sbn a0 sb1 a4 127
        sbq a0 01 sbq 02 hs 01 sbn 02
        lr sbq 08
            00 sub r/m64, imm8 = 83 /5 ib
            emit 01 131 02
            sb2 a0 232 ht sbw
            emit 01 sb2 02
            emit 01 sb1 02
            zz 1
            zz 1
            zz 0
        09
        00 sub r/m64, imm32 = 81 /5 id
        emit 01 129 02
        sb2 a0 232 ht sbw
        emit 01 sb2 02
        e32 01 sb1 02
        zz 1
        zz 1
    09
    00 cmp  rax, rcx
    r a0 tokeq 01 03cmp03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 cmp 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        op a0 gbyte 01 pp 02
        t5 a0 op a1 c5 a
        lr t5 08
            op a0 gbyte 01 01 pp 02 ht 1 02
            t5 a0 op a1 c5 9
            lr t5 08
                pp a0 pp ht 2
            09
        09
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        t3 a0 rg a6 0
        lr t3 08
            emit 01 72 02
            emit 01 57 02
            op a0 rg hs 7
            op a0 op hh 8
            v a0 192 ht op
            op a0 w hs 7
            v a0 v ht op
            emit 01 v 02
            zz 1
        09
        00 立即数兜底（cmp r/m64, imm32 = 81 /7 + imm32）
        cp1 a0 toknum 01 02
        emit 01 72 02
        emit 01 129 02
        cp2 a0 248 ht w
        emit 01 cp2 02
        e32 01 cp1 02
        zz 1
        zz 1
    09
    00 and  rax, rcx
    r a0 tokeq 01 03and03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 and 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        op a0 gbyte 01 pp 02
        t5 a0 op a1 c5 a
        lr t5 08
            op a0 gbyte 01 01 pp 02 ht 1 02
            t5 a0 op a1 c5 9
            lr t5 08
                pp a0 pp ht 2
            09
        09
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        t3 a0 rg a6 0
        lr t3 08
            emit 01 72 02
            emit 01 33 02
            op a0 rg hs 7
            op a0 op hh 8
            v a0 192 ht op
            op a0 w hs 7
            v a0 v ht op
            emit 01 v 02
            zz 1
        09
        00 立即数兜底
        ad1 a0 toknum 01 02
        emit 01 72 02
        emit 01 129 02
        adw a0 w hs 7
        ad2 a0 224 ht adw
        emit 01 ad2 02
        e32 01 ad1 02
        zz 1
        zz 1
    09
    00 or  rax, rcx
    r a0 tokeq 01 03or03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 or 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        op a0 gbyte 01 pp 02
        t5 a0 op a1 c5 a
        lr t5 08
            op a0 gbyte 01 01 pp 02 ht 1 02
            t5 a0 op a1 c5 9
            lr t5 08
                pp a0 pp ht 2
            09
        09
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        t3 a0 rg a6 0
        lr t3 08
            emit 01 72 02
            emit 01 9 02
            op a0 rg hs 7
            op a0 op hh 8
            v a0 192 ht op
            op a0 w hs 7
            v a0 v ht op
            emit 01 v 02
            zz 1
        09
        00 立即数兜底
        od1 a0 toknum 01 02
        emit 01 72 02
        emit 01 129 02
        odw a0 w hs 7
        od2 a0 200 ht odw
        emit 01 od2 02
        e32 01 od1 02
        zz 1
        zz 1
    09
    00 xor  rax, rcx
    r a0 tokeq 01 03xor03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 xor 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        op a0 gbyte 01 pp 02
        t5 a0 op a1 c5 a
        lr t5 08
            op a0 gbyte 01 01 pp 02 ht 1 02
            t5 a0 op a1 c5 9
            lr t5 08
                pp a0 pp ht 2
            09
        09
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        t3 a0 rg a6 0
        lr t3 08
            emit 01 72 02
            emit 01 49 02
            op a0 rg hs 7
            op a0 op hh 8
            v a0 192 ht op
            op a0 w hs 7
            v a0 v ht op
            emit 01 v 02
            zz 1
        09
        00 立即数兜底
        xd1 a0 toknum 01 02
        emit 01 72 02
        emit 01 129 02
        xdw a0 w hs 7
        xd2 a0 240 ht xdw
        emit 01 xd2 02
        e32 01 xd1 02
        zz 1
        zz 1
    09
    00 test  rax, rcx
    r a0 tokeq 01 03test03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 test 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        op a0 gbyte 01 pp 02
        t5 a0 op a1 c5 a
        lr t5 08
            op a0 gbyte 01 01 pp 02 ht 1 02
            t5 a0 op a1 c5 9
            lr t5 08
                pp a0 pp ht 2
            09
        09
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        t3 a0 rg a6 0
        lr t3 08
            emit 01 72 02
            emit 01 133 02
            op a0 rg hs 7
            op a0 op hh 8
            v a0 192 ht op
            op a0 w hs 7
            v a0 v ht op
            emit 01 v 02
            zz 1
        09
        00 立即数兜底
        td1 a0 toknum 01 02
        emit 01 72 02
        emit 01 247 02
        tdw a0 w hs 7
        td2 a0 192 ht tdw
        emit 01 td2 02
        e32 01 td1 02
        zz 1
        zz 1
    09
    00 call
    r a0 tokeq 01 03call03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        pp a0 skipws 01 pp a9 zle 02
        t4 a0 pp
        pp a0 readtok 01 pp a9 zle 02
        t2 a0 pp hz t4
        emit 01 232 02
        w a0 yu1len
        e32 01 0 02
        00 类 7 = x86 相对 32 位（目标 - (tbase+位置+4)）
        putrel 01 w a9 7 a9 t4 02
        zz 1
    09
    00 jmp
    r a0 tokeq 01 03jmp03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        t4 a0 pp
        pp a0 readtok 01 pp a9 zle 02
        t2 a0 pp hz t4
        emit 01 233 02
        w a0 yu1len
        e32 01 0 02
        putrel 01 w a9 1 a9 t4 02
        zz 1
    09
    00 jz
    r a0 tokeq 01 03jz03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        t4 a0 pp
        pp a0 readtok 01 pp a9 zle 02
        t2 a0 pp hz t4
        emit 01 15 02
        emit 01 132 02
        w a0 yu1len
        e32 01 0 02
        putrel 01 w a9 1 a9 t4 02
        zz 1
    09
    00 je
    r a0 tokeq 01 03je03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        t4 a0 pp
        pp a0 readtok 01 pp a9 zle 02
        t2 a0 pp hz t4
        emit 01 15 02
        emit 01 132 02
        w a0 yu1len
        e32 01 0 02
        putrel 01 w a9 1 a9 t4 02
        zz 1
    09
    00 jne
    r a0 tokeq 01 03jne03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        t4 a0 pp
        pp a0 readtok 01 pp a9 zle 02
        t2 a0 pp hz t4
        emit 01 15 02
        emit 01 133 02
        w a0 yu1len
        e32 01 0 02
        putrel 01 w a9 1 a9 t4 02
        zz 1
    09
    00 jb
    r a0 tokeq 01 03jb03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        t4 a0 pp
        pp a0 readtok 01 pp a9 zle 02
        t2 a0 pp hz t4
        emit 01 15 02
        emit 01 130 02
        w a0 yu1len
        e32 01 0 02
        putrel 01 w a9 1 a9 t4 02
        zz 1
    09
    00 sete  al
    r a0 tokeq 01 03sete03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 0
        emit 01 15 02
        emit 01 148 02
        v a0 192 ht w
        emit 01 v 02
        zz 1
    09
    00 setne  al
    r a0 tokeq 01 03setne03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 0
        emit 01 15 02
        emit 01 149 02
        v a0 192 ht w
        emit 01 v 02
        zz 1
    09
    00 setb  al
    r a0 tokeq 01 03setb03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 0
        emit 01 15 02
        emit 01 146 02
        v a0 192 ht w
        emit 01 v 02
        zz 1
    09
    00 setae  al
    r a0 tokeq 01 03setae03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 0
        emit 01 15 02
        emit 01 147 02
        v a0 192 ht w
        emit 01 v 02
        zz 1
    09
    00 setbe  al
    r a0 tokeq 01 03setbe03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 0
        emit 01 15 02
        emit 01 150 02
        v a0 192 ht w
        emit 01 v 02
        zz 1
    09
    00 seta  al
    r a0 tokeq 01 03seta03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 0
        emit 01 15 02
        emit 01 151 02
        v a0 192 ht w
        emit 01 v 02
        zz 1
    09
    00 lea rax, [xxx]：按字符解析 [ 里面
    r a0 tokeq 01 03lea03 02
    lr r 08
        00 lea 目标 a9 a7 基址 hz/ht 偏移 a8
        00 读掉 lea 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读目标寄存器
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        t3 a0 w a6 0
        lr t3 08
            00 跳过 a9
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            00 跳过 a7
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            00 读基址寄存器
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            zbase a0 regno 01 02
            t3 a0 zbase a6 0
            lr t3 08
                00 读 hz 或 ht
                pp a0 skipws 01 pp a9 zle 02
                pp a0 readtok 01 pp a9 zle 02
                zneg a0 tokeq 01 03hz03 02
                00 读偏移数字
                pp a0 skipws 01 pp a9 zle 02
                pp a0 readtok 01 pp a9 zle 02
                zoff a0 toknum 01 02
                lr zneg 08
                    zoff a0 0 hz zoff
                09
                00 跳过 a8
                pp a0 skipws 01 pp a9 zle 02
                pp a0 readtok 01 pp a9 zle 02
                00 生成 48 8d ModRM disp8
                emit 01 72 02
                emit 01 141 02
                zmod a0 zbase hs 7
                zmod a0 zmod ht 64
                zr2 a0 w hs 7
                zr2 a0 zr2 hh 8
                zmod a0 zmod ht zr2
                emit 01 zmod 02
                zoff a0 zoff hs 255
                emit 01 zoff 02
                zz 1
            09
        09
    09
    00 shl 寄存器 a9 位数
    00   位数是 cl → 48 D3 /4
    00   位数是数字 → 48 C1 /4 ib
    r a0 tokeq 01 03shl03 02
    lr r 08
        00 读掉 shl 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读目标寄存器
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        t3 a0 w a6 0
        lr t3 08
            00 跳过 a9
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            00 读真正的位数操作数
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            00 是 cl 吗
            sled a0 tokeq 01 03cl03 02
            lr sled 08
                emit 01 72 02
                emit 01 211 02
                sw2 a0 w hs 7
                swe a0 224 ht sw2
                emit 01 swe 02
                zz 1
            09
            00 是数字
            putc 01 c5 H 02
            ddbg a0 0
            ll ddbg a3 toklen 08
                putc 01 tok a7 ddbg a8 02
                ddbg a0 01 ddbg 02 ht 1
            09
            putc 01 c1 02
            sval a0 toknum 01 02
            sw2 a0 w hs 7
            swe a0 224 ht sw2
            t3 a0 sval a1 1
            lr t3 08
                00 shl reg, 1 用简化形式 D1
                emit 01 72 02
                emit 01 209 02
                emit 01 swe 02
                zz 1
            09
            emit 01 72 02
            emit 01 193 02
            emit 01 swe 02
            emit 01 sval 02
            zz 1
        09
    09
    00 movzx rax, byte ptr [rax]
    r a0 tokeq 01 03movzx03 02
    lr r 08
        00 movzx 目标 a9 源寄存器（al 之类）
        00 读掉 movzx 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读目标
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        t3 a0 w a6 0
        lr t3 08
            00 跳过 a9
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            00 读源（al 之类，取首字母对应的 64 位寄存器）
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            rg a0 regno 01 02
            t3 a0 rg a6 0
            lr t3 08
                rg2 a0 rg hs 7
                rg2 a0 rg2 hh 8
                rg2 a0 rg2 ht 192
                w2 a0 w hs 7
                mz a0 rg2 ht w2
                emit 01 72 02
                emit 01 15 02
                emit 01 182 02
                emit 01 mz 02
                zz 1
            09
        09
    09
    00 add rax, 数字
    r a0 tokeq 01 03add03 02
    lr r 08
        pp a0 pp ht 1
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        ai1 a0 gbyte 01 pp 02
        ai2 a0 ai1 a2 a9
        lr ai2 08
            00 寄存器-立即数形式
            pp a0 pp ht 1
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            ai3 a0 toknum 01 02
            emit 01 72 02
            ai4 a0 5 ht w
            emit 01 ai4 02
            e32 01 ai3 02
            zz 1
        09
    09
    00 sub rax, 数字
    r a0 tokeq 01 03sub03 02
    lr r 08
        pp a0 pp ht 1
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        ai1 a0 gbyte 01 pp 02
        ai2 a0 ai1 a2 a9
        lr ai2 08
            00 寄存器-立即数形式
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            ai3 a0 toknum 01 02
            emit 01 72 02
            ai4 a0 5 ht w
            emit 01 ai4 02
            e32 01 ai3 02
            zz 1
        09
    09
    00 cmp rax, 数字
    r a0 tokeq 01 03cmp03 02
    lr r 08
        pp a0 pp ht 1
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        ai1 a0 gbyte 01 pp 02
        ai2 a0 ai1 a2 a9
        lr ai2 08
            00 寄存器-立即数形式
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            ai3 a0 toknum 01 02
            emit 01 72 02
            ai4 a0 5 ht w
            emit 01 ai4 02
            e32 01 ai3 02
            zz 1
        09
    09
    00 and rax, 数字
    r a0 tokeq 01 03and03 02
    lr r 08
        pp a0 pp ht 1
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        ai1 a0 gbyte 01 pp 02
        ai2 a0 ai1 a2 a9
        lr ai2 08
            00 寄存器-立即数形式
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            ai3 a0 toknum 01 02
            emit 01 72 02
            ai4 a0 5 ht w
            emit 01 ai4 02
            e32 01 ai3 02
            zz 1
        09
    09
    00 or rax, 数字
    r a0 tokeq 01 03or03 02
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 or 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        ai1 a0 gbyte 01 pp 02
        ai2 a0 ai1 a2 a9
        lr ai2 08
            00 寄存器-立即数形式
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            ai3 a0 toknum 01 02
            emit 01 72 02
            ai4 a0 5 ht w
            emit 01 ai4 02
            e32 01 ai3 02
            zz 1
        09
    09
    00 xor rax, 数字
    r a0 tokeq 01 03xor03 02
    lr r 08
        pp a0 pp ht 1
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        ai1 a0 gbyte 01 pp 02
        ai2 a0 ai1 a2 a9
        lr ai2 08
            00 寄存器-立即数形式
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            ai3 a0 toknum 01 02
            emit 01 72 02
            ai4 a0 5 ht w
            emit 01 ai4 02
            e32 01 ai3 02
            zz 1
        09
    09
    00 test rax, 数字
    r a0 tokeq 01 03test03 02
    lr r 08
        pp a0 pp ht 1
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        pp a0 skipws 01 pp a9 zle 02
        ai1 a0 gbyte 01 pp 02
        ai2 a0 ai1 a2 a9
        lr ai2 08
            00 寄存器-立即数形式
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            ai3 a0 toknum 01 02
            emit 01 72 02
            ai4 a0 5 ht w
            emit 01 ai4 02
            e32 01 ai3 02
            zz 1
        09
    09

    00 imul rax, reg  （imul r64, r64）
    r a0 tokeq 01 03imul03 02
    lr r 08
        00 imul 目标 a9 源   →  48 0f af ModRM
        00 读掉 imul 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读目标
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        w a0 regno 01 02
        t3 a0 w a6 0
        lr t3 08
            00 跳过 a9
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            00 读源
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            rg a0 regno 01 02
            t3 a0 rg a6 0
            lr t3 08
                emit 01 72 02
                emit 01 15 02
                emit 01 175 02
                op a0 w hs 7
                op a0 op hh 8
                v a0 192 ht op
                op a0 rg hs 7
                v a0 v ht op
                emit 01 v 02
                zz 1
            09
        09
    09
    00 div reg
    r a0 tokeq 01 03div03 02
    lr r 08
        00 读掉 div 本身
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        rg a0 regno 01 02
        t3 a0 rg a6 0
        lr t3 08
            emit 01 72 02
            emit 01 247 02
            op a0 rg hs 7
            v a0 240 ht op
            emit 01 v 02
            zz 1
        09
    09
    00 mov [rbp±off], reg  → 48 89 ModRM disp8
    putc 01 c5 Y 02
    msok a0 0
    r a0 tokeq 01 03mov03 02
    puti 01 r 02
    putc 01 c1 02
    msp a0 pp
    lr r 08
        pp a0 skipws 01 pp a9 zle 02
        msb a0 gbyte 01 pp 02
        msb2 a0 msb a1 c5 a
        lr msb2 08
            msb a0 gbyte 01 01 pp 02 ht 1 02
            msb2 a0 msb a1 c5 7
            lr msb2 08
                msok a0 1
            09
        09
    09
    t3 a0 msok a1 1
    lr t3 08
        00 第一个操作数是 a7 开头：解析 a7 rbp hz N a8
        pp a0 msp
        pp a0 skipws 01 pp a9 zle 02
        pp a0 pp ht 2
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        pp a0 skipws 01 pp a9 zle 02
        mssg a0 gbyte 01 pp 02
        msneg a0 mssg a1 c5 h
        pp a0 pp ht 1
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        msn a0 toknum 01 02
        msv a0 0 hz msn
        mspn a0 1 hz msneg
        msval a0 msv hh msneg
        msval a0 msval ht msn hh mspn
        00 跳过 a8 和 a9
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        msrg a0 regno 01 02
        emit 01 72 02
        emit 01 137 02
        msmod a0 msrg hs 7
        msmod a0 msmod ht 69
        emit 01 msmod 02
        emit 01 msval 02
        zz 1
    09
    00 mov reg, ...
    r a0 tokeq 01 03mov03 02
    putc 01 c5 U 02
    puti 01 r 02
    putc 01 c1 02
    lr r 08
        putc 01 c5 T 02
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        00 读掉指令名 mov 本身
        putc 01 c5 S 02
        pp a0 skipws 01 pp a9 zle 02
        pp a0 readtok 01 pp a9 zle 02
        putc 01 c5 V 02
        tz dv a0 0
        ll dv a3 toklen 08
            putc 01 tok a7 dv a8 02
            dv a0 01 dv 02 ht 1
        09
        putc 01 c1 02
        w a0 regno 01 02
        putc 01 c5 M 02
        puti 01 w 02
        putc 01 c1 02
        t3 a0 w a6 0
        lr t3 08
            pp a0 skipws 01 pp a9 zle 02
            op a0 gbyte 01 pp 02
            t5 a0 op a1 c5 a
            lr t5 08
                op a0 gbyte 01 01 pp 02 ht 1 02
                t5 a0 op a1 c5 9
                lr t5 08
                    pp a0 pp ht 2
                09
            09
            pp a0 skipws 01 pp a9 zle 02
            pp a0 readtok 01 pp a9 zle 02
            mv1 a0 pp hz toklen
            00 先看是不是 offset 符号
            mvf a0 tokeq 01 03offset03 02
            lr mvf 08
                pp a0 skipws 01 pp a9 zle 02
                mvs a0 pp
                pp a0 readtok 01 pp a9 zle 02
                mvn a0 pp hz mvs
                emit 01 72 02
                emit 01 199 02
                00 ModRM = 0xC0 | w  （mov rax, imm32）
                mvw2 a0 w hs 7
                mvw2 a0 mvw2 hh 8
                mvm a0 192 ht mvw2
                emit 01 mvm 02
                mvw a0 yu1len
                e32 01 0 02
                putrel 01 mvw a9 0 a9 mvs 02
                zz 1
            09
            00 再看是不是 [reg]
            mvb a0 gbyte 01 mv1 02
            mvc a0 mvb a1 a7
            putc 01 c5 W 02
            puti 01 mvc 02
            putc 01 c1 02
            lr mvc 08
                pp a0 skipws 01 pp a9 zle 02
                op a0 gbyte 01 pp 02
                t3 a0 op a1 a7
                lr t3 08
                    pp a0 pp ht 1
                09
                pp a0 skipws 01 pp a9 zle 02
                pp a0 readtok 01 pp a9 zle 02
                rg a0 regno 01 02
                emit 01 72 02
                emit 01 139 02
                mvrb a0 rg hs 7
                mvr5 a0 mvrb a1 5
                mvm2 a0 w hs 7
                mvm2 a0 mvm2 hh 8
                mvm2 a0 mvm2 ht mvrb
                mvd8 a0 mvr5 hh 64
                mvm2 a0 mvm2 ht mvd8
                emit 01 mvm2 02
                lr mvr5 08
                    emit 01 0 02
                09
                zz 1
            09
            00 第二个操作数：tok 已经是它了（前面读过）
            putc 01 c5 X 02
            puti 01 toklen 02
            putc 01 c5 t 02
            ddbg a0 0
            ll ddbg a3 toklen 08
                putc 01 tok a7 ddbg a8 02
                ddbg a0 01 ddbg 02 ht 1
            09
            putc 01 c1 02
            rg a0 regno 01 02
            t3 a0 rg a6 0
            lr t3 08
                emit 01 72 02
                emit 01 137 02
                op a0 rg hs 7
                op a0 op hh 8
                v a0 192 ht op
                op a0 w hs 7
                v a0 v ht op
                emit 01 v 02
                zz 1
            09
            v a0 toknum 01 02
            putc 01 c5 G 02
            puti 01 v 02
            putc 01 c1 02
            t3 a0 v a6 0
            lr t3 08
                emit 01 72 02
                emit 01 199 02
                op a0 192 ht w
                emit 01 op 02
                e32 01 v 02
                zz 1
            09
        09
    09
    zz 0
09


00 ==============================================================
00  main
00 ==============================================================
00 ============ put64：往缓冲写 8 字节小端 ============
00   at 是缓冲内偏移，v 是值
tt put64 01 zat a9 zv 02 08
    tz i a0 0
    tz b a0 0
    tz sv a0 0
    i a0 0
    sv a0 zv
    ll i a3 8 08
        b a0 sv hs 255
        hdr a7 zat a8 a0 b
        zat a0 zat ht 1
        sv a0 sv hl 256
        i a0 i ht 1
    09
    zz 0
09

00 ============ put32：往缓冲写 4 字节小端 ============
tt put32 01 zat a9 zv 02 08
    tz i a0 0
    tz b a0 0
    tz sv a0 0
    i a0 0
    sv a0 zv
    ll i a3 4 08
        b a0 sv hs 255
        hdr a7 zat a8 a0 b
        zat a0 zat ht 1
        sv a0 sv hl 256
        i a0 i ht 1
    09
    zz 0
09

00 ============ wrj：写 .j 文件 ============
00   头 64 字节 + 码 + 符号表 24*n + 重定位 40*m

00 ============ fnv64：从头算 FNV-1a 64，返回低 32 位和高 32 位 ============
00   结果放 fv1（低）和 fv2（高）
00 ============ fnvhead：算 .j 头前 56 字节的 FNV-1a 64 ============
00   结果放 fv（64 位）
tt fnvhead 01 02 08
    tz i a0 0
    tz b a0 0
    i a0 0
    00 FNV 基 0xcbf29ce484222325 超过 INT64_MAX，拆两段装
    fv a0 0xcbf29ce4 hh 4294967296
    fv a0 fv ht 0x84222325
    ll i a3 56 08
        b a0 hdr a7 i a8
        fv a0 fv hd b
        00 FNV 质 0x100000001b3 = 2^40 + 435 = 1099511627776 + 435
        t2 a0 fv hh 435
        fv a0 fv hh 1099511627776
        fv a0 fv ht t2
        i a0 i ht 1
    09
    zz fv
09

00 ============ fnvwhole：算 hdr[0..n] 的 FNV-1a 64 ============
tt fnvwhole 01 zn 02 08
    tz i a0 0
    tz b a0 0
    i a0 0
    fv a0 0xcbf29ce4 hh 4294967296
    fv a0 fv ht 0x84222325
    ll i a3 zn 08
        b a0 hdr a7 i a8
        fv a0 fv hd b
        t2 a0 fv hh 435
        fv a0 fv hh 1099511627776
        fv a0 fv ht t2
        i a0 i ht 1
    09
    zz fv
09

tt rtnameinit 01 02 08                    00 填运行时符号名表
    tz i a0 0                             00 第几个符号
    tz j a0 0                             00 名字第几字节
    tz ngp a0 0                           00 .ng 缓冲指针
    tz base a0 0                          00 符号表起点
    tz bi a0 0                            00 第 i 项的字节偏移
    tz gt a0 0                            00 项内地址
    tz gv a0 0                            00 读出的值
    lr ngnum 08                           00 给了 .ng 模块吗
        ngp a0 ngnum                      00 缓冲指针
        base a0 ngp ht 544                00 符号表在偏移 544
        ll i a3 ngsym 08                  00 按头里的符号数循环
            bi a0 i hh 24                 00 每项 24 字节，下标乘 24 就是项起点
            ll j a3 16 08                 00 每个名字 16 字节
                gt a0 base ht bi          00 名字第 j 字节的地址
                gv a0 fh 01 gt 02         00 读出
                rtname a7 01 i 02 hh 16 ht j a8 a0 gv   00 写进名字表
                j a0 01 j 02 ht 1         00 j 加 1
            09
            gt a0 base ht bi ht 20        00 偏移字段地址
            gv a0 fh 01 gt 02             00 读出 8 字节
            offs a7 i a8 a0 gv            00 存进偏移表
            i a0 01 i 02 ht 1             00 i 加 1
        09
        zz 0                              00 读完返回
    09
    zz 0                                  00 没给模块，什么都不填
09                                            00 函数结束

tt rtinit 01 02 08                        00 填运行时机器码
    tz i a0 0                             00 局部变量 i
    tz ngp a0 0                           00 .ng 缓冲指针
    tz gt a0 0                            00 读取地址
    tz gv a0 0                            00 读出的值
    lr ngnum 08                           00 给了 .ng 模块吗
        ngp a0 ngnum                      00 取缓冲指针
        ll i a3 ngclen 08                 00 按模块头里的代码长循环
            gt a0 ngp ht 64 ht i          00 偏移 64 加 i
            gv a0 fh 01 gt 02             00 读第 i 字节
            rtcode a7 i a8 a0 gv          00 存进运行时码表
            i a0 01 i 02 ht 1             00 i 加 1
        09
        zz 0                              00 读完返回
    09
    zz 0                                  00 没给模块，什么都不填
09                                            00 函数结束


tt emitrt 01 02 08                       00 把运行时机器码和符号写进去
    tz i a0 0                             00 循环计数
    tz b a0 0                             00 读出的字节
    tz rtbase a0 0                        00 运行时代码基址
    tz li a0 0                            00 符号名地址
    tz lo a0 0                            00 地址暂存
    tz m a0 0                             00 名字在源里的偏移
    tz ro a0 0                            00 符号表里的偏移
    rtnameinit 01 02                      00 先填符号名表
    rtinit 01 02                          00 再填运行时机器码
    rtbase a0 yu1len                     00 运行时接在用户代码后面
    i a0 0
    ll i a3 480 08                        00 480 字节运行时码
        b a0 rtcode a7 i a8              00 读第 i 字节
        emit 01 b 02                      00 写进代码段
        i a0 i ht 1                       00 i 加 1
    09
    i a0 0
    ll i a3 12 08                         00 12 个运行时符号
        m a0 i hh 16                      00 每个名字 16 字节
        li a0 srclen ht m                 00 名字区在源缓冲的位置
        labn a7 nlab a8 a0 li             00 记下名字偏移
        labl a7 nlab a8 a0 16             00 名字长 16
        lo a0 rtbase                      00 基址
        ro a0 offs a7 i a8                00 符号在运行时代码里的偏移
        lo a0 lo ht ro                    00 基址加偏移
        labo a7 nlab a8 a0 lo             00 记下区号
        nlab a0 nlab ht 1                 00 符号数加 1
        i a0 i ht 1                       00 i 加 1
    09
    zz 0
09


tt wrj 01 02 08
    tz wd a0 0
    tz t4 a0 0
    tz wmn a0 0
    tz rt1 a0 0
    tz rt2 a0 0
    tz wk a0 0
    tz wn a0 0
    tz wdflt a0 0
    tz i a0 0
    tz at a0 0
    tz n a0 0
    tz p a0 0
    tz pp a0 0
    tz t3 a0 0
    emitrt 01 02
    at a0 0
    00 道标 GUAFANG1
    hdr a7 0 a8 a0 c5 G
    hdr a7 1 a8 a0 c5 U
    hdr a7 2 a8 a0 c5 A
    hdr a7 3 a8 a0 c5 F
    hdr a7 4 a8 a0 c5 A
    hdr a7 5 a8 a0 c5 N
    hdr a7 6 a8 a0 c5 G
    hdr a7 7 a8 a0 c5 1
    at a0 8
    00 卦象 21
    put64 01 at a9 21 02
    at a0 16
    00 +16 = yu1 长（阳，代码）
    put64 01 at a9 yu1len 02
    at a0 24
    00 +24 = he 长（和，只读）
    put64 01 at a9 helen 02
    at a0 32
    00 +32 = yu0 长（阴，数据）
    put64 01 at a9 yu0len 02
    at a0 40
    00 符号数
    put32 01 at a9 nlab 02
    at a0 44
    00 重定位数
    put32 01 at a9 nrel 02
    at a0 48
    00 架构 x
    put32 01 at a9 c5 x 02
    at a0 52
    00 世代 1
    put32 01 at a9 1 02
    at a0 56
    00 头印：前 56 字节的 FNV-1a 64
    fnvhead 01 02
    at a0 56
    put64 01 at a9 fv 02
    at a0 64
    00 码
    i a0 0
    ll i a3 yu1len 08
        p a0 code a7 i a8
        hdr a7 at a8 a0 p
        at a0 at ht 1
        i a0 i ht 1
    09
    00 rodata 数据
    i a0 0
    ll i a3 helen 08
        p a0 rdbuf a7 i a8
        hdr a7 at a8 a0 p
        at a0 at ht 1
        i a0 i ht 1
    09
    00 符号表：每项 24 = 名16 + 区4 + 偏4
    i a0 0
    ll i a3 nlab 08
        00 名字：按 labl[i] 写，不足 16 字节补 0
        n a0 0
        pp a0 labn a7 i a8
        t4 a0 labl a7 i a8
        ll n a3 16 08
            p a0 0
            t3 a0 n a3 t4
            lr t3 08
                t2 a0 pp ht n
                p a0 gbyte 01 t2 02
            09
            hdr a7 at a8 a0 p
            at a0 at ht 1
            n a0 n ht 1
        09
        tz lqq a0 0
        lqq a0 labq a7 i a8
        put32 01 at a9 lqq 02
        at a0 at ht 4
        p a0 labo a7 i a8
        put32 01 at a9 p 02
        at a0 at ht 4
        i a0 i ht 1
    09
    00 重定位表：每项 40 = 区4 处4 类4 名16 加数8
    i a0 0
    ll i a3 nrel 08
        put32 01 at a9 0 02
        at a0 at ht 4
        t2 a0 rln a7 i a8
        put32 01 at a9 t2 02
        at a0 at ht 4
        t2 a0 rlk a7 i a8
        put32 01 at a9 t2 02
        at a0 at ht 4
        pp a0 rnm a7 i a8
        n a0 0
        ll n a3 16 08
            p a0 0
            t4 a0 pp ht n
            t3 a0 gbyte 01 t4 02
            p a0 t3
            rt1 a0 t3 a3 33
            rt2 a0 t3 a6 123
            t3 a0 rt1 ht rt2
            lr t3 08
                p a0 0
            09
            hdr a7 at a8 a0 p
            at a0 at ht 1
            n a0 n ht 1
        09
        put64 01 at a9 0 02
        at a0 at ht 8
        i a0 i ht 1
    09
00     00 全文件指纹：算 hdr[0..at] 的 FNV，追加 8 字节
    fnvwhole 01 at 02
    put64 01 at a9 fv 02
    at a0 at ht 8
    00 有顿号写 jout，否则 out.j
    wd a0 03out.j03
    wk a0 1 hz jis2
    wn a0 jout hh jis2
    tz wdflt a0 0
    wdflt a0 wd hh wk
    wn a0 wn ht wdflt
    wrfile 01 wn a9 hdr a9 at 02
    zz at
09

00 ============ scansect ============ 
00 认双鱼段头：
00   08 yu0 09  → secno = 0（数据区）
00   08 yu1 09  → secno = 1（代码区）
00   08 he  09  → secno = 2（只读区）
00 返回 1 表示认领了这一行
tt scansect 01 zpp a9 zle a9 zcc 02 08
    tz s0 a0 0
    tz s1 a0 0
    tz s3 a0 0
    tz s5 a0 0
    tz so a0 0
    tz sc a0 0
    sc a0 secno                00 先把当前区存起来（没认领就还原）
    00 第 0 位必须是字符 0
    s0 a0 gbyte 01 zpp 02
    s0 a0 01 s0 02 hs 255
    s1 a0 s0 a1 c5 0
    lr s1 08
        so a0 zpp ht 1
        s1 a0 gbyte 01 so 02
        s1 a0 01 s1 02 hs 255
        s1 a0 s1 a1 c5 8
        lr s1 08
            so a0 zpp ht 3
            s3 a0 gbyte 01 so 02
            s3 a0 01 s3 02 hs 255
            s1 a0 s3 a1 c5 y
            lr s1 08
                00 是 yu0 或 yu1：看第 5 位
                so a0 zpp ht 5
                s5 a0 gbyte 01 so 02
                s5 a0 01 s5 02 hs 255
                s1 a0 s5 a1 c5 0
                lr s1 08
                    secno a0 0
                    zz 1
                09
                s1 a0 s5 a1 c5 1
                lr s1 08
                    secno a0 1
                    zz 1
                09
            zz 0
            09
            s1 a0 s3 a1 c5 h
            lr s1 08
                so a0 zpp ht 4
                s5 a0 gbyte 01 so 02
                s5 a0 01 s5 02 hs 255
                s1 a0 s5 a1 c5 e
                lr s1 08
                    secno a0 2
                    zz 1
                09
            zz 0
            09
        zz 0
        09
    09
    secno a0 sc                   00 没认领，还原
    zz 0
09

00 ============ scanasc ============
tt scanasc 01 zpp a9 zle a9 zcc 02 08
    tz sva a0 0
    tz svb a0 0
    tz svc a0 0
    tz svd a0 0
    tz sve a0 0
    tz svf a0 0
    tz rdd a0 0
    sva a0 0
    t3 a0 zcc a1 b0
    lr t3 08
        sve a0 zpp ht 1
        svb a0 gbyte 01 sve 02
        svb a0 01 svb 02 hs 255
        sva a0 svb a1 c5 a
    09
    t3 a0 sva a1 1
    lr t3 08
        svb a0 zpp ht 7
        ll svb a3 zle 08
            svc a0 gbyte 01 svb 02
            svd a0 svc a1 3
            lr svd 08
                svf a0 svb ht 1
                svb a0 svf
                ls
            09
            svf a0 svb ht 1
            svb a0 svf
        09
        ll svb a3 zle 08
            svc a0 gbyte 01 svb 02
            svc a0 svc hs 255
            svd a0 svc a1 3
            lr svd 08
                ls
            09
            rdbuf a7 helen a8 a0 svc
            rdd a0 helen ht 1
            helen a0 rdd
            svf a0 svb ht 1
            svb a0 svf
        09
        rdbuf a7 helen a8 a0 0
        helen a0 helen ht 1
    09
    zz sva
09

00 ============ scancomm：.comm 名, 大小 → bss 符号 ============
tt scancomm 01 zpp a9 zle a9 zcc 02 08
    tz k1 a0 0
    tz k2 a0 0
    tz k3 a0 0
    tz k4 a0 0
    tz k5 a0 0
    tz k6 a0 0
    tz k7 a0 0
    k1 a0 0
    t3 a0 zcc a1 b0
    lr t3 08
        k2 a0 zpp ht 1
        k3 a0 gbyte 01 k2 02
        k3 a0 01 k3 02 hs 255
        k1 a0 k3 a1 c5 c
    09
    t3 a0 k1 a1 1
    lr t3 08
        00 名字：zpp+6 起，扫到逗号
        k2 a0 zpp ht 6
        k4 a0 k2
        k5 a0 0
        ll k4 a3 zle 08
            k3 a0 gbyte 01 k4 02
            k6 a0 k3 a1 a9
            lr k6 08
                ls
            09
            k5 a0 k5 ht 1
            k4 a0 k4 ht 1
        09
        00 大小：逗号后读数字
        k4 a0 k4 ht 1
        tz kskip a0 0
        kskip a0 0
        ll kskip a3 1 08
            k3 a0 gbyte 01 k4 02
            k3 a0 k3 hs 255
            k6 a0 k3 a1 c0
            kskip a0 k6
            k4 a0 k4 ht k6
        09
        k7 a0 0
        ll k4 a3 zle 08
            k3 a0 gbyte 01 k4 02
            k6 a0 k3 a6 123
            lr k6 08
                ls
            09
            k3 a0 k3 hz c5 0
            k6 a0 k3 a3 0
            lr k6 08
                ls
            09
            k6 a0 k3 a4 c3
            lr k6 08
                k4 a0 k4 ht 1
                ls
            09
            k7 a0 k7 hh 10
            k7 a0 k7 ht k3
            k4 a0 k4 ht 1
        09
        00 记 bss 符号
        labn a7 nlab a8 a0 k2
        labl a7 nlab a8 a0 k5
        labq a7 nlab a8 a0 2
        labo a7 nlab a8 a0 yu0len
        nlab a0 nlab ht 1
        00 yu0len += 对齐8
        tz ktmp a0 0
        ktmp a0 k7 ht 7
        k7 a0 ktmp hs 4294967288
        yu0len a0 yu0len ht k7
    09
    zz k1
09

tt main 01 argv 02 08
    tz wmn a0 0
    tz wmn2 a0 0
    tz t5 a0 0
    tz t6 a0 0
    tz t7 a0 0
    tz jd a0 0
    tz jc a0 0
    tz jis a0 0
    tz jo a0 0
    tz jkeep a0 0
    tz jtmp a0 0
    tz jnul a0 0
    tz jhas a0 0
    tz jtmp2 a0 0
    tz qc1 a0 0
    tz cc a0 0
    tz pp a0 0
    tz li a0 0
    tz le a0 0
    tz sv a0 0
    tz qc2 a0 0
    tz qc3 a0 0
    tz qc4 a0 0
    tz asc a0 0
    tz asq a0 0
    tz se1 a0 0
    tz se2 a0 0
    tz setmp a0 0
    tz secres a0 0
    tz curn a0 0
    tz secn a0 0
    tz septr a0 0
    tz secinv a0 0
    tz seline a0 0
    tz gbo a0 0
    tz as1 a0 0
    tz as2 a0 0
    tz as3 a0 0
    tz cmc a0 0
    tz cmend a0 0
    tz cmdg a0 0
    tz cmdl a0 0
    tz cmok a0 0
    tz cmnz a0 0
    tz cmnd a0 0
    tz cmguard a0 0
    tz cm1 a0 0
    tz cm2 a0 0
    tz cmn a0 0
    tz cmj a0 0
    tz cmsz a0 0
    tz cmname a0 0
    tz cmip a0 0
    tz cmis a0 0
    tz cmc2 a0 0
    tz lc a0 0
    t4 a0 argv a7 1 a8
    00 卦方写法：jian 源.g 、 输出.j
    jd a0 argv a7 2 a8
    00 argv[2] 可能为空（老写法没给输出），先判空再读
    jnul a0 jd a1 0
    jhas a0 1 hz jnul
    00 只有 argv[2] 非空才解析顿号（fh 必须在块内，块内只读不写全局）
    jis a0 0
    lr jhas 08
        jc a0 fh 01 jd 02
        jc a0 jc hs 255
        tz jtmp2 a0 0
        jtmp2 a0 jc a1 227
        jis a0 jtmp2
    09
    jo a0 argv a7 3 a8
    jkeep a0 1 hz jis
    jtmp a0 jout hh jkeep
    jtmp a0 jtmp ht jo hh jis
    jout a0 jtmp
    jis2 a0 jout a2 0
    srclen a0 fsize 01 t4 02
    lc a0 srclen a3 0
    lr lc 08
        zz 1
    09
    t1 a0 rdbuf 01 02
    src a0 t1
    rdfile 01 t4 02
    00 ============ 道标校验 ============
    00 前 8 字节必须是 GUAFANG1（71 85 65 70 65 78 71 49）
    00 不是就报错退出，不进主循环
    tz dkz a0 0
    tz ddz a0 0
    tz ddb a0 0
    dkz a0 0
    ll dkz a3 8 08
        ddz a0 src ht dkz
        ddb a0 fh 01 ddz 02
        ddb a0 ddb hs 255
        hdr a7 dkz a8 a0 ddb
        dkz a0 dkz ht 1
    09
    ddz a0 hdr a7 0 a8
    dkz a0 ddz a2 c5 G
    lr dkz 08
        00 不是 GUAFANG1，报错退出
        putc 01 c5 E 02
        zz 1
    09
    ddz a0 hdr a7 7 a8
    dkz a0 ddz a2 c5 1
    lr dkz 08
        putc 01 c5 E 02
        zz 1
    09
    00 道标过了：文本内容从偏移 64 开始
    src a0 src ht 64
    srclen a0 srclen hz 64
    00 argv[4] 是 .ng 模块：读了就把缓冲指针存 ngnum（0 表示没给）
    ngargs a0 argv a7 4 a8
    lr ngargs 08
        rdfile 01 ngargs 02
        ngnum a0 rdbuf 01 02
        00 从模块头读代码长（偏移 16）和符号数（偏移 40）
        ngclen a0 ngnum ht 16            00 ngclen = ngnum + 16（代码长字段地址）
        cc a0 fh 01 ngclen 02            00 从那个地址读 8 字节
        ngclen a0 cc                     00 存进 ngclen
        ngsym a0 ngnum ht 40             00 ngsym = ngnum + 40（符号数字段地址）
        cc a0 fh 01 ngsym 02             00 从那个地址读
        ngsym a0 cc                      00 存进 ngsym
    09
    yu1len a0 0
    nlab a0 0
    nrel a0 0
    li a0 0
    ll li a3 srclen 08
        00 找行尾 le
        le a0 li
        ll le a3 srclen 08
            cc a0 gbyte 01 le 02
            t3 a0 cc a1 c1
            lr t3 08
                ls
            09
            le a0 le ht 1
        09
        00 跳过行首空白
        pp a0 skipws 01 li a9 le 02
        t3 a0 pp a6 le
        lr t3 08
            00 空行或非空行都往下走
            li a0 le ht 1
            Cn
        09
        cc a0 gbyte 01 pp 02
        00 注释 #
        t3 a0 cc a1 c6
        lr t3 08
            li a0 le ht 1
            Cn
        09
    
    00 ============ 纯血3 主循环 ============
    00 标准顺序：先切词（readtok）→ 再判断（tokeq）→ 最后处理
    00 第一刀：段头 08 yu0 09（按字节认，不看 tok）
    sv a0 scansect 01 pp a9 le a9 cc 02
    t3 a0 sv a1 1
    lr t3 08
        li a0 le ht 1
        Cn
    09

    00 第二刀：先切第一个词，填进 tok
    t6 a0 pp
    t6 a0 readtok 01 t6 a9 le 02
    putc 01 c5 T 02
    puti 01 toklen 02
    putc 01 c1 02

    00 第三刀：按 tok 判断
    00 zh 名字 → 函数定义
    t5 a0 tokeq 01 03zh03 02
    t3 a0 t5 a1 1
    lr t3 08
        t6 a0 skipws 01 t6 a9 le 02
        t7 a0 t6
        t6 a0 readtok 01 t6 a9 le 02
        t2 a0 t6 hz t7
        putlab 01 t7 a9 t2 02
        li a0 le ht 1
        Cn
    09

    00 lab 名字 → 标签
    t5 a0 tokeq 01 03lab03 02
    t3 a0 t5 a1 1
    lr t3 08
        t6 a0 skipws 01 t6 a9 le 02
        t7 a0 t6
        t6 a0 readtok 01 t6 a9 le 02
        t2 a0 t6 hz t7
        putlab 01 t7 a9 t2 02
        li a0 le ht 1
        Cn
    09

    00 ts 名字 大小 → 全局变量
    t5 a0 tokeq 01 03ts03 02
    t3 a0 t5 a1 1
    lr t3 08
        t6 a0 skipws 01 t6 a9 le 02
        t7 a0 t6
        t6 a0 readtok 01 t6 a9 le 02
        t2 a0 t6 hz t7
        gsize a7 nglob a8 a0 8
        gpos a7 nglob a8 a0 0
        ginit a7 nglob a8 a0 0
        nglob a0 nglob ht 1
        li a0 le ht 1
        Cn
    09

    00 dd 03...03 → 字符串
    t5 a0 tokeq 01 03dd03 02
    t3 a0 t5 a1 1
    lr t3 08
        t6 a0 skipws 01 t6 a9 le 02
        t6 a0 readtok 01 t6 a9 le 02
        t2 a0 toklen
        strpos a7 nstr a8 a0 t6
        slen a7 nstr a8 a0 t2
        nstr a0 nstr ht 1
        li a0 le ht 1
        Cn
    09

    00 其余：指令
    wmn a0 pp
    pp a0 readtok 01 pp a9 le 02
    eins 01 wmn a9 le 02
    li a0 le ht 1
    Cn
    09
    wrj 01 02
    zz 0
09
