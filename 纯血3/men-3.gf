
00 ==============================================================
00
00  流程：
00    读 .j -> 校验四道闸 -> 收集符号 -> 分配地址
00    -> 回填重定位 -> 定入口 -> 写 ELF
00

00 ============ 全局状态 ============
ts jbuf a0 0
00  .j 文件缓冲
ts jlen a0 0
00  .j 长度
ts tlen a0 0
ts rlen a0 0
ts nsym a0 0
ts nrel a0 0
ts mout a0 0
ts mjis2 a0 0
ts arch a0 0
ts gen a0 0
00 地址
ts tbase a0 0
ts rbase a0 0
ts bbase a0 0
ts blen a0 0
ts entry a0 0
00 ELF 输出缓冲
ts elen a0 0
00 临时
ts t1 a0 0
ts t2 a0 0
ts t3 a0 0
ts t4 a0 0
ts fv a0 0
ts pqi a0 0
ts pqu a0 0
ts pty a0 0
ts pof a0 0
ts pqq a0 0
ts psg a0 0
ts pad a0 0
ts pav a0 0
ts pb a0 0
ts nbad a0 0
ts pqk a0 0
ts dbgn a0 0
ts dz9 a0 0
ts syoi a0 0
ts efqu a0 0
ts pv4 a0 0
ts pv5 a0 0
ts pm a0 0
ts pn a0 0
ts pw a0 0
ts pz a0 0
ts pvw a0 0
ts pv3 a0 0
ts pq4 a0 0
ts fentry a0 0
ts p2 a0 0
ts pv4 a0 0
ts pv5 a0 0
00 大数组放最后
tf text a7 262144 a8 w1
tf rodata a7 16384 a8 w1
tf elf a7 1048576 a8 w1
tf dbgq a7 32 a8 w1

00 ============ 写一个字节 ============
tt emit 01 ebt 02 08
    tz ek a0 0
    ek a0 elen a3 1048576
    lr ek 08
        elf a7 elen a8 a0 ebt
        elen a0 elen ht 1
    09
    zz 0
09

00 ============ 出 4 字节小端 ============
tt e32 01 v 02 08
    tz qb a0 0
    qb a0 v hs 255
    emit 01 qb 02
    qb a0 v hl 256 hs 255
    emit 01 qb 02
    qb a0 v hl 65536 hs 255
    emit 01 qb 02
    qb a0 v hl 16777216 hs 255
    emit 01 qb 02
    zz 0
09

00 ============ 出 8 字节小端 ============
tt e64 01 v 02 08
    tz i a0 0
    tz b a0 0
    tz sv a0 0
    i a0 0
    sv a0 v
    ll i a3 8 08
        b a0 sv hs 255
        emit 01 b 02
        sv a0 sv hl 256
        i a0 i ht 1
    09
    zz 0
09

00 ============ 读 4 字节小端 ============
tt r32 01 oi 02 08
    tz rqv a0 0
    tz v a0 0
    tz sv a0 0
    tz rv a0 0
    tz ix a0 0
    v a0 0
    sv a0 1
    ix a0 oi
    rv a0 rdb1 01 ix 02
    rqv a0 rv hh sv
    v a0 v ht rqv
    sv a0 sv hh 256
    ix a0 oi ht 1
    rv a0 rdb1 01 ix 02
    rqv a0 rv hh sv
    v a0 v ht rqv
    sv a0 sv hh 256
    ix a0 oi ht 2
    rv a0 rdb1 01 ix 02
    rqv a0 rv hh sv
    v a0 v ht rqv
    sv a0 sv hh 256
    ix a0 oi ht 3
    rv a0 rdb1 01 ix 02
    rqv a0 rv hh sv
    v a0 v ht rqv
    zz v
09

00 ============ 读 8 字节小端 ============
tt r64 01 oi 02 08
    tz rqv a0 0
    tz v a0 0
    tz i a0 0
    tz sv a0 0
    tz rv a0 0
    tz ix a0 0
    v a0 0
    sv a0 1
    i a0 0
    ll i a3 8 08
        ix a0 oi ht i
        rv a0 rdb1 01 ix 02
        rqv a0 rv hh sv
        v a0 v ht rqv
        sv a0 sv hh 256
        i a0 i ht 1
    09
    zz v
09

00 ============ 读 jbuf 的 oi 处一个字节 ============
tt rdb1 01 oi 02 08
    tz dv a0 0
    tz da a0 0
    da a0 jbuf ht oi
    dv a0 fh 01 da 02
    dv a0 01 dv 02 hs 255
    zz dv
09

00 ============ 取 jbuf 第 i 字节 ============
tt jb 01 i 02 08
    tz v a0 0
    t3 a0 i a3 jlen
    lr t3 08
        t1 a0 rdb1 01 i 02
        v a0 t1 hs 255
    09
    zz v
09

00 ============ 算 jbuf[0..n] 的 FNV-1a 64 ============
tt fnvj 01 n 02 08
    tz i a0 0
    tz b a0 0
    i a0 0
    fv a0 0xcbf29ce4 hh 4294967296
    fv a0 fv ht 0x84222325
    ll i a3 n 08
        b a0 jb 01 i 02
        fv a0 fv hd b
        t2 a0 fv hh 435
        fv a0 fv hh 1099511627776
        fv a0 fv ht t2
        i a0 i ht 1
    09
    zz fv
09

00 ============ 校验 .j 头 ============
00   道标 GUAFANG1、头印、长度、架构
00   返回 0 成功，非 0 失败
tt check 01 02 08
    tz i a0 0
    tz e a0 0
    tz g a0 0
    00 道标
    i a0 0
    ll i a3 8 08
        e a0 jb 01 i 02
        g a0 01 03GUAFANG103 02 ht i
        t2 a0 qry 01 g 02
        t3 a0 e a2 t2
        lr t3 08
            zz 1
        09
        i a0 i ht 1
    09
    00 头印：fnv(jbuf[0..56]) 应等于 r64(56)
    fnvj 01 56 02
    t4 a0 r64 01 56 02
    t3 a0 fv a2 t4
    lr t3 08
        zz 2
    09
    zz 0
09


00 ============ 分配地址 ============
00   x86：文本基 = 0x400000 + 176 + 23
00   ARM：文本基 = 0x400000 + 120 + 24
tt alloc 01 02 08
    tz aq a0 0
    aq a0 arch a6 120
    lr aq 08
        tbase a0 0x4000c7
        rbase a0 01 tbase 02 ht tlen
        rbase a0 01 rbase 02 ht 3
        rbase a0 rbase hl 4 hh 4
        bbase a0 01 rbase 02 ht rlen
        bbase a0 01 bbase 02 ht 4095
        bbase a0 bbase hl 4096 hh 4096
    09
    aq a0 arch a6 120
    aq a0 1 hz aq
    lr aq 08
        tbase a0 0x400094
        rbase a0 01 tbase 02 ht tlen
        rbase a0 01 rbase 02 ht 3
        rbase a0 rbase hl 4 hh 4
        bbase a0 01 rbase 02 ht rlen
        bbase a0 01 bbase 02 ht 4095
        bbase a0 bbase hl 4096 hh 4096
    09
    zz 0
09

00 ============ 复制文本区和只读区到本地缓冲 ============
tt copysec 01 02 08
    tz ci a0 0
    tz co a0 0
    ci a0 0
    ll ci a3 tlen 08
        co a0 64 ht ci
        co a0 rdb1 01 co 02
        text a7 ci a8 a0 co
        ci a0 ci ht 1
    09
    ci a0 0
    ll ci a3 rlen 08
        co a0 64 ht tlen
        co a0 co ht ci
        co a0 rdb1 01 co 02
        rodata a7 ci a8 a0 co
        ci a0 ci ht 1
    09
    zz 0
09


00 ============ 符号名比较：符号 i 的名字是否等于 jbuf[at..at+16] ============
00   i = 符号序号，at = 被比较的名字在 jbuf 的偏移
00   返回 1 相同，0 不同
tt symeq 01 i 02 08
    tz k a0 0
    tz q1 a0 0
    tz q2 a0 0
    tz res a0 0
    tz se a0 0
    tz oi a0 0
    oi a0 syoi
    res a0 1
    k a0 0
    ll k a3 16 08
        q1 a0 symat 01 i 02
        q1 a0 q1 ht k
        q1 a0 jbuf ht q1
        q1 a0 fh 01 q1 02
        q1 a0 01 q1 02 hs 255
        q2 a0 oi ht k
        q2 a0 jbuf ht q2
        q2 a0 fh 01 q2 02
        q2 a0 01 q2 02 hs 255
        se a0 q1 a2 q2
        lr se 08
            res a0 0
            ls
        09
        k a0 k ht 1
    09
    zz res
09

00 ============ 在主流程里分配地址（上面 alloc 已写） ============

00 ============ 写 ELF 头（x86） ============
tt elfx86 01 02 08
    elen a0 0
    emit 01 127 02
    emit 01 69 02
    emit 01 76 02
    emit 01 70 02
    emit 01 2 02
    emit 01 1 02
    emit 01 1 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 2 02
    emit 01 0 02
    emit 01 62 02
    emit 01 0 02
    e32 01 1 02
    e64 01 entry 02
    e64 01 64 02
    e64 01 0 02
    e32 01 0 02
    emit 01 64 02
    emit 01 0 02
    emit 01 56 02
    emit 01 0 02
    emit 01 2 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    zz 0
09

00 ============ 写 x86 程序头 2 个 ============
tt phx86 01 02 08
    tz pg a0 0
    tz pv a0 0
    tz tq a0 0
    tz pof2 a0 0
    pg a0 01 176 02 ht 23 ht tlen ht rlen
    pof2 a0 bbase hz 0x400000
    e32 01 1 02
    e32 01 5 02
    e64 01 0 02
    e64 01 0x400000 02
    e64 01 0x400000 02
    e64 01 pg 02
    e64 01 pg 02
    e64 01 4096 02
    e32 01 1 02
    e32 01 6 02
    pof2 a0 bbase hz 0x400000
    e64 01 pof2 02
    e64 01 bbase 02
    e64 01 bbase 02
    e64 01 0 02
    pv a0 4096
    tq a0 blen a4 0
    lr tq 08
        pv a0 blen
    09
    e64 01 pv 02
    e64 01 4096 02
    zz 0
09

00 ============ 写 x86 trampoline ============
tt trampx86 01 02 08
    tz tb a0 0
    tz tv a0 0
    00 lea rax,[rsp+8]   —— 取 &argv[0]（不是 mov！）
    tb a0 72
    emit 01 tb 02
    tb a0 141
    emit 01 tb 02
    tb a0 68
    emit 01 tb 02
    tb a0 36
    emit 01 tb 02
    tb a0 8
    emit 01 tb 02
    00 push rax
    tb a0 80
    emit 01 tb 02
    00 call rel32
    tb a0 232
    emit 01 tb 02
    tv a0 01 0x400000 02 ht 176 ht 11
    tv a0 fentry hz tv
    e32 01 tv 02
    00 mov rax,60
    tb a0 72
    emit 01 tb 02
    tb a0 199
    emit 01 tb 02
    tb a0 192
    emit 01 tb 02
    tb a0 60
    emit 01 tb 02
    tv a0 0
    emit 01 tv 02
    tv a0 0
    emit 01 tv 02
    tv a0 0
    emit 01 tv 02
    00 xor edi,edi
    tb a0 72
    emit 01 tb 02
    tb a0 49
    emit 01 tb 02
    tb a0 255
    emit 01 tb 02
    00 syscall
    tb a0 15
    emit 01 tb 02
    tb a0 5
    emit 01 tb 02
    zz 0
09


00 ============ 写 ELF 头（ARM64） ============
tt elfarm 01 02 08
    elen a0 0
    emit 01 127 02
    emit 01 69 02
    emit 01 76 02
    emit 01 70 02
    emit 01 2 02
    emit 01 1 02
    emit 01 1 02
    emit 01 0 02
    tz xq a0 0
    xq a0 0
    ll xq a3 8 08
        emit 01 0 02
        xq a0 xq ht 1
    09
    00 e_type=2 e_machine=0xB7
    emit 01 2 02
    emit 01 0 02
    emit 01 183 02
    emit 01 0 02
    e32 01 1 02
    00 e_entry = 0x400000 + 120
    e64 01 0x400078 02
    00 e_phoff
    e64 01 64 02
    e64 01 0 02
    e32 01 0 02
    emit 01 64 02
    emit 01 0 02
    emit 01 56 02
    emit 01 0 02
    emit 01 1 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    emit 01 0 02
    zz 0
09

00 ============ 写 ARM 程序头（1 个） ============
tt pharm 01 02 08
    tz pq a0 0
    tz pv a0 0
    tz tq a0 0
    pq a0 01 120 02 ht 28 ht tlen ht rlen
    e32 01 1 02
    e32 01 7 02
    e64 01 0 02
    e64 01 0x400000 02
    e64 01 0x400000 02
    e64 01 pq 02
    pv a0 blen
    pv a0 01 120 02 ht 28 ht tlen ht rlen ht pv
    e64 01 pv 02
    e64 01 4096 02
    zz 0
09

00 ============ 写 ARM trampoline ============
tt tramparm 01 02 08
    tz ta a0 0
    tz tv a0 0
    00 mov x23, xzr
    ta a0 0xAA1F03F7
    e32 01 ta 02
    00 ldr x0, [sp,#16]
    ta a0 0xF9400BE0
    e32 01 ta 02
    00 str x0, [sp,#-16]!
    ta a0 0xF81F0FE0
    e32 01 ta 02
    00 bl fn_main：偏移 = (fentry - (0x400000+120+12)) / 4
    tv a0 01 0x400000 02 ht 132
    tv a0 fentry hz tv
    tv a0 tv hl 4
    tv a0 tv hs 67108863
    ta a0 0x94000000 ht tv
    e32 01 ta 02
    00 nop
    ta a0 0xD503201F
    e32 01 ta 02
    00 mov x8,#93
    ta a0 0xD2800BA8
    e32 01 ta 02
    00 svc
    ta a0 0xD4000001
    e32 01 ta 02
    zz 0
09

00 ============ 复制文本 ============
tt puttext 01 02 08
    tz pt a0 0
    tz pv2 a0 0
    pt a0 0
    ll pt a3 tlen 08
        pv2 a0 text a7 pt a8
        emit 01 pv2 02
        pt a0 pt ht 1
    09
    zz 0
09

00 ============ 补 0 到只读基，再复制只读 ============
tt putrodata 01 02 08
    tz pr a0 0
    tz pv2 a0 0
    tz tq a0 0
    pr a0 01 rbase 02 hz 0x400000
    putc 01 80 02
    puti 01 pr 02
    putc 01 44 02
    puti 01 elen 02
    putc 01 10 02
    tq a0 pr a4 elen
    ll tq 08
        emit 01 0 02
        tq a0 pr a4 elen
    09
    pr a0 0
    ll pr a3 rlen 08
        pv2 a0 rodata a7 pr a8
        emit 01 pv2 02
        pr a0 pr ht 1
    09
    zz 0
09

00 ============ 校验：读 .j 并检查四道闸 ============
00   成功返回 1，失败返回 0
tt load 01 pth 02 08
    tz i a0 0
    tz c a0 0
    tz pv a0 0
    pv a0 pth
    00 先读文件，再取缓冲区指针
    jlen a0 rdfile 01 pv 02
    jbuf a0 rdbuf 01 02
    t3 a0 jlen a3 72
    lr t3 08
        zz 0
    09
    i a0 0
    ll i a3 8 08
        c a0 01 03GUAFANG103 02 ht i
        t1 a0 jb 01 i 02
        t3 a0 c a2 t1
        lr t3 08
            zz 0
        09
        i a0 i ht 1
    09
    fnvj 01 56 02
    t4 a0 r64 01 56 02
    t3 a0 fv a2 t4
    lr t3 08
        zz 0
    09
    tlen a0 r64 01 16 02
    rlen a0 r64 01 24 02
    blen a0 r64 01 32 02
    nsym a0 r32 01 40 02
    nrel a0 r32 01 44 02
    arch a0 r32 01 48 02
    gen a0 r32 01 52 02
    zz 1
09

00 ============ 全文件指纹校验 ============
tt checkall 01 02 08
    tz jo a0 0
    tz n a0 0
    tz e a0 0
    tz na a0 0
    tz nb a0 0
    na a0 nsym hh 24
    nb a0 nrel hh 40
    n a0 01 64 02 ht tlen ht rlen ht na ht nb ht 8
    t3 a0 jlen a2 n
    lr t3 08
        zz 0
    09
    jo a0 jlen hz 8
    00 调试：读前 2 字节（拆开嵌套）
    fnvj 01 jo 02
    e a0 r64 01 jo 02
    t3 a0 fv a2 e
    lr t3 08
        zz 0
    09
    zz 1
09

00 ============ 符号表项地址 ============
00   i = 符号序号；返回 jbuf 里该项 24 字节的起点
tt symat 01 i 02 08
    tz ofs a0 0
    ofs a0 01 i 02 hh 24
    zz 01 64 02 ht tlen ht rlen ht ofs
09

00 ============ 重定位表项地址 ============
tt relat 01 i 02 08
    tz vi1 a0 0
    tz vi2 a0 0
    vi1 a0 01 nsym 02 hh 24
    vi2 a0 01 i 02 hh 40

    zz 01 64 02 ht tlen ht rlen ht vi1 ht vi2
09

00 ============ 回填一类重定位 ============
00   i = 重定位序号
00   往 text/rodata 的对应位置写值
tt efind 01 sn 02 08
    tz eo a0 0
    tz k a0 0
    tz rv a0 0
    tz ofs a0 0
    tz tq a0 0
    tz eq0 a0 0
    tz eq1 a0 0
    tz qu a0 0
    qu a0 efqu
    ofs a0 01 sn 02 hh 24
    eo a0 01 64 02 ht tlen ht rlen ht ofs
    k a0 r32 01 eo ht 16 02
    ofs a0 r32 01 eo ht 20 02
    rv a0 tbase ht ofs
    eq0 a0 k a2 0
    eq0 a0 1 hz eq0
    lr eq0 08
        rv a0 tbase ht ofs
    09
    eq0 a0 k a2 2
    eq0 a0 1 hz eq0
    lr eq0 08
        rv a0 bbase ht ofs
    09
    eq1 a0 k a2 1
    eq1 a0 1 hz eq1
    lr eq1 08
        rv a0 rbase ht ofs
    09
    zz rv
09

tt symfind 01 oi 02 08
    tz sf1 a0 0
    tz tq a0 0
    tz sf2 a0 0
    tz sf3 a0 0
    sf2 a0 -1
    sf1 a0 0
    ll sf1 a3 nsym 08
        syoi a0 oi
        sf3 a0 symeq 01 sf1 02
        tq a0 sf3 a2 1
        tq a0 1 hz tq
        lr tq 08
            sf2 a0 sf1
            ls
        09
        sf1 a0 sf1 ht 1
    09
    zz sf2
09

00 ============ 从 text 读 4 字节（小端） ============
tt rd32 01 rq 02 08
    tz rv2 a0 0
    tz rw a0 0
    tz rk a0 0
    tz rb a0 0
    tz ri a0 0
    tz rq2 a0 0
    rv2 a0 0
    rk a0 1
    rw a0 0
    ll rw a3 4 08
        ri a0 rq ht rw
        rb a0 text a7 ri a8
        rq2 a0 rb hh rk
        rv2 a0 rv2 ht rq2
        rk a0 rk hh 256
        rw a0 rw ht 1
    09
    zz rv2
09

00 pt32w：只收一个参数（起始下标），要写的值在全局 pvw 里
tt pt32w 01 q2w 02 08
    tz jw a0 0
    tz bw a0 0
    bw a0 pvw hs 255
    text a7 q2w a8 a0 bw
    bw a0 pvw dl 8
    bw a0 bw hs 255
    jw a0 q2w ht 1
    text a7 jw a8 a0 bw
    bw a0 pvw dl 16
    bw a0 bw hs 255
    jw a0 q2w ht 2
    text a7 jw a8 a0 bw
    bw a0 pvw dl 24
    bw a0 bw hs 255
    jw a0 q2w ht 3
    text a7 jw a8 a0 bw
    zz 0
09

tt patch1 01 i 02 08
    tz pqk a0 0
    tz pv4 a0 0
    tz pv5 a0 0
    tz pm a0 0
    tz pn a0 0
    tz pw a0 0
    tz b a0 0
    tz pq4 a0 0
    tz pv3 a0 0
    tz pb2 a0 0
    tz pj a0 0
    tz bbm a0 0
    pqi a0 relat 01 i 02
    pqq a0 r32 01 pqi ht 4 02
    pqu a0 r32 01 pqi 02
    pty a0 r32 01 pqi ht 8 02
    pof a0 r64 01 pqi ht 32 02
    psg a0 symfind 01 pqi ht 16 02
    pqk a0 0 a4 psg
    lr pqk 08
        nbad a0 nbad ht 1
        zz 0
    09
    pqk a0 psg
    efqu a0 pqu
    pad a0 efind 01 pqk 02
    pav a0 pad ht pof
    pqk a0 pty a5 0
    lr pqk 08
        pvw a0 pav
        pt32w 01 pqq 02
        zz 1
    09
    00 类 2：相对 8 位短跳（x86 用），ARM 不用
    pqk a0 pty a2 2
    pqk a0 1 hz pqk
    lr pqk 08
        pb a0 tbase ht pqq
        pav a0 pav hz 01 pb ht 1 02
        bbm a0 pav hs 255
        text a7 pqq a8 a0 bbm
        zz 1
    09
    pqk a0 pty a2 3
    pqk a0 1 hz pqk
    lr pqk 08
        pb a0 tbase ht pqq
        pav a0 pav hz pb
        pav a0 pav dl 2
        pav a0 pav hs 67108863
        pj a0 text a7 pqq a8
        pw a0 pqq ht 1
        pw a0 text a7 pw a8
        pw a0 pw dh 8
        pj a0 pj ht pw
        pw a0 pqq ht 2
        pw a0 text a7 pw a8
        pw a0 pw dh 16
        pj a0 pj ht pw
        pw a0 pqq ht 3
        pw a0 text a7 pw a8
        pw a0 pw dh 24
        pj a0 pj ht pw
        pj a0 pj hs 4227858432
        pvw a0 pj ht pav
        pt32w 01 pqq 02
        zz 1
    09
    pqk a0 pty a2 5
    pqk a0 1 hz pqk
    lr pqk 08
        pb a0 tbase ht pqq
        pv4 a0 pav dl 12
        pv5 a0 pb dl 12
        pv4 a0 pv4 hz pv5
        pv5 a0 pv4 dl 2
        pv5 a0 pv5 hs 131071
        pv5 a0 pv5 dh 5
        pv4 a0 pv4 hs 3
        pv4 a0 pv4 dh 29
        pv4 a0 pv5 ht pv4
        pv5 a0 0
        pv5 a0 text a7 pqq a8
        pw a0 0
        pw a0 pqq ht 1
        pw a0 text a7 pw a8
        pw a0 pw dh 8
        pv5 a0 pv5 ht pw
        pw a0 pqq ht 2
        pw a0 text a7 pw a8
        pw a0 pw dh 16
        pv5 a0 pv5 ht pw
        pw a0 pqq ht 3
        pw a0 text a7 pw a8
        pw a0 pw dh 24
        pv5 a0 pv5 ht pw
        pm a0 0x9F00001F
        pv5 a0 pv5 hs pm
        pv5 a0 pv5 ht pv4
        pvw a0 pv5
        pt32w 01 pqq 02
        zz 1
    09
    pqk a0 pty a2 6
    pqk a0 1 hz pqk
    lr pqk 08
        pv4 a0 pav hs 4095
        pv4 a0 pv4 dh 10
        pv5 a0 0
        pv5 a0 text a7 pqq a8
        pw a0 pqq ht 1
        pw a0 text a7 pw a8
        pw a0 pw dh 8
        pv5 a0 pv5 ht pw
        pw a0 pqq ht 2
        pw a0 text a7 pw a8
        pw a0 pw dh 16
        pv5 a0 pv5 ht pw
        pw a0 pqq ht 3
        pw a0 text a7 pw a8
        pw a0 pw dh 24
        pv5 a0 pv5 ht pw
        pn a0 0xFFC003FF
        pv5 a0 pv5 hs pn
        pv5 a0 pv5 ht pv4
        pvw a0 pv5
        pt32w 01 pqq 02
        zz 1
    09
    pb a0 tbase ht pqq
    pav a0 pav hz 01 pb ht 4 02
    pvw a0 pav
    pt32w 01 pqq 02
    zz 1
09

00 ============ 往 text 或 rodata 的偏移 qq2 处写 4 字节 ============
00   qq2 < tlen 写 text，否则写 rodata（qq2 - tlen）

00 ============ 找符号：名（jbuf 里 16 字节）在符号表里第几项 ============

00 ============ 找符号：名（jbuf 里 16 字节）在符号表里第几项 ============
00   返回序号，-1 = 没找到

00 ============ 符号的实际地址 ============
00   fd = 符号序号，qu = 引用方所在区（0 文本 / 1 只读）

00 ============ 符号的实际地址 ============
00   sg = 符号序号  qu = 引用方所在区


00 ============ 读 jbuf 的 rt 处字节，从 gbyte 独立一份 ============
tt qry 01 oi 02 08
    tz qv a0 0
    qv a0 fh 01 oi 02
    qv a0 01 qv 02 hs 255
    zz qv
09

00 ============ 找入口：符号名等于 "fn_main" ============
tt findentry 01 02 08
    tz fi a0 0
    tz nm a0 0
    tz fk a0 0
    tz fok a0 0
    tz fhit a0 0
    tz fc a0 0
    tz fx2 a0 0
    tz fa a0 0
    tz fof a0 0
    tz tq a0 0
    tz fd2 a0 0
    nm a0 01 03fn_main03 02
    fhit a0 -1
    fi a0 0
    ll fi a3 nsym 08
        fok a0 1
        fk a0 0
        ll fk a3 8 08
            fa a0 01 nm 02 ht fk
            fc a0 qry 01 fa 02
            fof a0 01 fi 02 hh 24
            fof a0 01 64 02 ht tlen ht rlen ht fof
            fof a0 fof ht fk
            fx2 a0 rdb1 01 fof 02
            tq a0 fc a2 fx2
            lr tq 08
                putc 01 88 02
                puti 01 fi 02
                putc 01 44 02
                puti 01 fk 02
                putc 01 44 02
                puti 01 fc 02
                putc 01 44 02
                puti 01 fx2 02
                putc 01 10 02
                fok a0 0
                ls
            09
            fk a0 fk ht 1
        09
        fd2 a0 fok a2 1
        fd2 a0 1 hz fd2
        lr fd2 08
            fhit a0 fi
            ls
        09
        fi a0 fi ht 1
    09
    fd2 a0 0 a4 fhit
    lr fd2 08
        zz 0
    09
    putc 01 72 02
    puti 01 fhit 02
    putc 01 10 02
    efqu a0 0
    fk a0 efind 01 fhit 02
    fa a0 fk
    zz fa
09

00 ============ 主流程 ============
tt main 01 argv 02 08
    tz md a0 0
    tz mc a0 0
    tz mjis a0 0
    tz mo a0 0
    tz mkeep a0 0
    tz mtmp2 a0 0
    tz dk a0 0
    tz p a0 0
    tz r a0 0
    tz k a0 0
    tz kk a0 0
    tz tq a0 0
    tz nr2 a0 0
    tz mnul a0 0
    tz mhas a0 0
    tz mtmp a0 0
    tz mdf a0 0
    tz mkk a0 0
    tz mnn a0 0
    tz mfl a0 0
    p a0 argv a7 1 a8
    00 卦方写法：men 源.j 、 输出
    md a0 argv a7 2 a8
    mnul a0 md a1 0
    mhas a0 1 hz mnul
    mjis a0 0
    lr mhas 08
        mc a0 fh 01 md 02
        mc a0 mc hs 255
        mtmp a0 mc a1 227
        mjis a0 mtmp
    09
    mo a0 argv a7 3 a8
    mkeep a0 1 hz mjis
    mtmp2 a0 mout hh mkeep
    mtmp2 a0 mtmp2 ht mo hh mjis
    mout a0 mtmp2
    mjis2 a0 mout a2 0
    00 先读文件，再取缓冲区指针（rdbuf 在 rdfile 之后才有效）
    r a0 rdfile 01 p 02
    jbuf a0 rdbuf 01 02
    jlen a0 r
    tlen a0 r64 01 16 02
    rlen a0 r64 01 24 02
    blen a0 r64 01 32 02
    nsym a0 r32 01 40 02
    nrel a0 r32 01 44 02
    arch a0 r32 01 48 02
    gen a0 r32 01 52 02
    k a0 checkall 01 02
    kk a0 0
    t3 a0 k a6 1
    lr t3 08
        alloc 01 02
        copysec 01 02
        nbad a0 rdb1 01 183 02
        nbad a0 text a7 119 a8
        nbad a0 0
        r a0 0
        nr2 a0 nrel
        ll r a3 nr2 08
            patch1 01 r 02
            r a0 r ht 1
        09
        tq a0 nbad a2 0
        lr tq 08
            zz 2
        09
        fentry a0 findentry 01 02
        putc 01 70 02
        puti 01 fentry 02
        putc 01 10 02
        elen a0 0
        tq a0 arch a6 120
        lr tq 08
            00 e_entry 指向 trampoline（不是 fn_main）
            00 trampoline 内部自己 call fn_main
            entry a0 0x4000b0
            elfx86 01 02
            phx86 01 02
            trampx86 01 02
        09
        tq a0 arch a6 120
        tq a0 1 hz tq
        lr tq 08
            entry a0 0x400078
            elfarm 01 02
            pharm 01 02
            tramparm 01 02
        09
        puttext 01 02
        putrodata 01 02
        00 有顿号写 mout，否则 out.elf
        mdf a0 03out.elf03
        mkk a0 1 hz mjis2
        mnn a0 mout hh mjis2
        mfl a0 mdf hh mkk
        mnn a0 mnn ht mfl
        wrfile 01 mnn a9 elf a9 elen 02
        kk a0 1
    09
    zz kk
09
