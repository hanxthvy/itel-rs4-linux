savedcmd_dsi_dcs.o := aarch64-linux-gnu-gcc -Wp,-MMD,./.dsi_dcs.o.d -nostdinc -I/root/s666ln-work/src/linux-7.3/arch/arm64/include -I/root/s666ln-work/src/linux-7.3/arch/arm64/include/generated -I/root/s666ln-work/src/linux-7.3/include -I/root/s666ln-work/src/linux-7.3/include -I/root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi -I/root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/uapi -I/root/s666ln-work/src/linux-7.3/include/uapi -I/root/s666ln-work/src/linux-7.3/include/generated/uapi -include /root/s666ln-work/src/linux-7.3/include/linux/compiler-version.h -include /root/s666ln-work/src/linux-7.3/include/linux/kconfig.h -include /root/s666ln-work/src/linux-7.3/include/linux/compiler_types.h -D__KERNEL__ -mlittle-endian -DCC_USING_PATCHABLE_FUNCTION_ENTRY -DKASAN_SHADOW_SCALE_SHIFT= -fshort-wchar -funsigned-char -fno-common -fno-PIE -fno-strict-aliasing -std=gnu11 -fms-extensions -mgeneral-regs-only -DCONFIG_CC_HAS_K_CONSTRAINT=1 -Wno-psabi -mabi=lp64 -fno-asynchronous-unwind-tables -fno-unwind-tables -mbranch-protection=pac-ret -Wa,-march=armv8.5-a -DARM64_ASM_ARCH='"armv8.5-a"' -ffixed-x18 -DKASAN_SHADOW_SCALE_SHIFT= -fno-delete-null-pointer-checks -O2 -fno-allow-store-data-races -fstack-protector-strong -fno-omit-frame-pointer -fno-optimize-sibling-calls -ftrivial-auto-var-init=zero -fno-stack-clash-protection -fpatchable-function-entry=4,2 -fsanitize=shadow-call-stack -fmin-function-alignment=8 -fstrict-flex-arrays=3 -fno-strict-overflow -fno-stack-check -fconserve-stack -fno-builtin-wcslen -Wall -Wextra -Wundef -Werror=implicit-function-declaration -Werror=implicit-int -Werror=return-type -Werror=strict-prototypes -Wno-format-security -Wno-trigraphs -Wno-frame-address -Wno-address-of-packed-member -Wmissing-declarations -Wmissing-prototypes -Wframe-larger-than=2048 -Wno-main -Wno-type-limits -Wno-dangling-pointer -Wvla-larger-than=1 -Wno-pointer-sign -Wcast-function-type -Wno-array-bounds -Wno-stringop-overflow -Wno-alloc-size-larger-than -Wimplicit-fallthrough=5 -Werror=date-time -Werror=incompatible-pointer-types -Werror=designated-init -Wenum-conversion -Wunused -Wno-unused-but-set-variable -Wno-unused-const-variable -Wno-packed-not-aligned -Wno-format-overflow -Wno-format-truncation -Wno-stringop-truncation -Wno-override-init -Wno-missing-field-initializers -Wno-shift-negative-value -Wno-maybe-uninitialized -Wno-sign-compare -Wno-unused-parameter -g -fno-var-tracking -femit-struct-debug-baseonly -DGCC_PLUGINS -mstack-protector-guard=sysreg -mstack-protector-guard-reg=sp_el0 -mstack-protector-guard-offset=1344  -DMODULE  -DKBUILD_BASENAME='"dsi_dcs"' -DKBUILD_MODNAME='"dsi_dcs"' -D__KBUILD_MODNAME=dsi_dcs -c -o dsi_dcs.o dsi_dcs.c  

source_dsi_dcs.o := dsi_dcs.c

deps_dsi_dcs.o := \
  /root/s666ln-work/src/linux-7.3/include/linux/compiler-version.h \
    $(wildcard include/config/CC_VERSION_TEXT) \
  /root/s666ln-work/src/linux-7.3/include/generated/gcc-plugins.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kconfig.h \
    $(wildcard include/config/CPU_BIG_ENDIAN) \
    $(wildcard include/config/BOOGER) \
    $(wildcard include/config/FOO) \
  /root/s666ln-work/src/linux-7.3/include/linux/compiler_types.h \
    $(wildcard include/config/DEBUG_INFO_BTF) \
    $(wildcard include/config/PAHOLE_HAS_BTF_TAG) \
    $(wildcard include/config/FUNCTION_ALIGNMENT) \
    $(wildcard include/config/CC_HAS_SANE_FUNCTION_ALIGNMENT) \
    $(wildcard include/config/X86_64) \
    $(wildcard include/config/ARM64) \
    $(wildcard include/config/LD_DEAD_CODE_DATA_ELIMINATION) \
    $(wildcard include/config/LTO_CLANG) \
    $(wildcard include/config/HAVE_ARCH_COMPILER_H) \
    $(wildcard include/config/KCSAN) \
    $(wildcard include/config/CC_HAS_ASSUME) \
    $(wildcard include/config/CC_HAS_COUNTED_BY) \
    $(wildcard include/config/FORTIFY_SOURCE) \
    $(wildcard include/config/UBSAN_BOUNDS) \
    $(wildcard include/config/CC_HAS_COUNTED_BY_PTR) \
    $(wildcard include/config/CC_HAS_MULTIDIMENSIONAL_NONSTRING) \
    $(wildcard include/config/CFI) \
    $(wildcard include/config/ARCH_USES_CFI_GENERIC_LLVM_PASS) \
    $(wildcard include/config/CC_HAS_BROKEN_COUNTED_BY_REF) \
    $(wildcard include/config/CC_HAS_ASM_INLINE) \
  /root/s666ln-work/src/linux-7.3/include/linux/compiler-context-analysis.h \
  /root/s666ln-work/src/linux-7.3/include/linux/compiler_attributes.h \
  /root/s666ln-work/src/linux-7.3/include/linux/compiler-gcc.h \
    $(wildcard include/config/ARCH_USE_BUILTIN_BSWAP) \
    $(wildcard include/config/SHADOW_CALL_STACK) \
    $(wildcard include/config/KCOV) \
    $(wildcard include/config/CC_HAS_TYPEOF_UNQUAL) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/compiler.h \
    $(wildcard include/config/ARM64_PTR_AUTH_KERNEL) \
    $(wildcard include/config/ARM64_PTR_AUTH) \
    $(wildcard include/config/BUILTIN_RETURN_ADDRESS_STRIPS_PAC) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/percpu_types.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/percpu_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/delay.h \
    $(wildcard include/config/HIGH_RES_TIMERS) \
  /root/s666ln-work/src/linux-7.3/include/linux/math.h \
  /root/s666ln-work/src/linux-7.3/include/linux/types.h \
    $(wildcard include/config/HAVE_UID16) \
    $(wildcard include/config/UID16) \
    $(wildcard include/config/ARCH_DMA_ADDR_T_64BIT) \
    $(wildcard include/config/PHYS_ADDR_T_64BIT) \
    $(wildcard include/config/64BIT) \
    $(wildcard include/config/ARCH_32BIT_USTAT_F_TINODE) \
    $(wildcard include/config/KVFREE_RCU_BATCHED) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/types.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/uapi/asm/types.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/types.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/int-ll64.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/int-ll64.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/bitsperlong.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitsperlong.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/bitsperlong.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/posix_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/stddef.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/stddef.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/posix_types.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/posix_types.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/div64.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/div64.h \
    $(wildcard include/config/CC_OPTIMIZE_FOR_PERFORMANCE) \
  /root/s666ln-work/src/linux-7.3/include/linux/compiler.h \
    $(wildcard include/config/TRACE_BRANCH_PROFILING) \
    $(wildcard include/config/PROFILE_ALL_BRANCHES) \
    $(wildcard include/config/OBJTOOL) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/rwonce.h \
    $(wildcard include/config/LTO) \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/rwonce.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kasan-checks.h \
    $(wildcard include/config/KASAN_GENERIC) \
    $(wildcard include/config/KASAN_SW_TAGS) \
  /root/s666ln-work/src/linux-7.3/include/linux/kcsan-checks.h \
    $(wildcard include/config/KCSAN_WEAK_MEMORY) \
    $(wildcard include/config/KCSAN_IGNORE_ATOMICS) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/kernel.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/sysinfo.h \
  /root/s666ln-work/src/linux-7.3/include/linux/const.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/const.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/const.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched.h \
    $(wildcard include/config/LOCKDEP) \
    $(wildcard include/config/DEBUG_ATOMIC_SLEEP) \
    $(wildcard include/config/PREEMPT_RT) \
    $(wildcard include/config/VIRT_CPU_ACCOUNTING_NATIVE) \
    $(wildcard include/config/SCHED_INFO) \
    $(wildcard include/config/SCHEDSTATS) \
    $(wildcard include/config/SCHED_CORE) \
    $(wildcard include/config/FAIR_GROUP_SCHED) \
    $(wildcard include/config/RT_GROUP_SCHED) \
    $(wildcard include/config/RT_MUTEXES) \
    $(wildcard include/config/UCLAMP_TASK) \
    $(wildcard include/config/UCLAMP_BUCKETS_COUNT) \
    $(wildcard include/config/KMAP_LOCAL) \
    $(wildcard include/config/SMP) \
    $(wildcard include/config/PREEMPTION) \
    $(wildcard include/config/THREAD_INFO_IN_TASK) \
    $(wildcard include/config/MEM_ALLOC_PROFILING) \
    $(wildcard include/config/SCHED_CLASS_EXT) \
    $(wildcard include/config/CGROUP_SCHED) \
    $(wildcard include/config/CFS_BANDWIDTH) \
    $(wildcard include/config/PREEMPT_NOTIFIERS) \
    $(wildcard include/config/BLK_DEV_IO_TRACE) \
    $(wildcard include/config/PREEMPT_RCU) \
    $(wildcard include/config/TASKS_RCU) \
    $(wildcard include/config/TASKS_TRACE_RCU) \
    $(wildcard include/config/TRIVIAL_PREEMPT_RCU) \
    $(wildcard include/config/MEMCG_V1) \
    $(wildcard include/config/LRU_GEN) \
    $(wildcard include/config/COMPAT_BRK) \
    $(wildcard include/config/CGROUPS) \
    $(wildcard include/config/BLK_CGROUP) \
    $(wildcard include/config/PSI) \
    $(wildcard include/config/PAGE_OWNER) \
    $(wildcard include/config/EVENTFD) \
    $(wildcard include/config/ARCH_HAS_CPU_PASID) \
    $(wildcard include/config/X86_BUS_LOCK_DETECT) \
    $(wildcard include/config/TASK_DELAY_ACCT) \
    $(wildcard include/config/STACKPROTECTOR) \
    $(wildcard include/config/ARCH_HAS_SCALED_CPUTIME) \
    $(wildcard include/config/VIRT_CPU_ACCOUNTING_GEN) \
    $(wildcard include/config/NO_HZ_FULL) \
    $(wildcard include/config/POSIX_CPUTIMERS) \
    $(wildcard include/config/POSIX_CPU_TIMERS_TASK_WORK) \
    $(wildcard include/config/KEYS) \
    $(wildcard include/config/SYSVIPC) \
    $(wildcard include/config/DETECT_HUNG_TASK) \
    $(wildcard include/config/IO_URING) \
    $(wildcard include/config/AUDIT) \
    $(wildcard include/config/AUDITSYSCALL) \
    $(wildcard include/config/DETECT_HUNG_TASK_BLOCKER) \
    $(wildcard include/config/TRACE_IRQFLAGS) \
    $(wildcard include/config/UBSAN) \
    $(wildcard include/config/UBSAN_TRAP) \
    $(wildcard include/config/COMPACTION) \
    $(wildcard include/config/TASK_XACCT) \
    $(wildcard include/config/CPUSETS) \
    $(wildcard include/config/X86_CPU_RESCTRL) \
    $(wildcard include/config/PERF_EVENTS) \
    $(wildcard include/config/DEBUG_PREEMPT) \
    $(wildcard include/config/NUMA) \
    $(wildcard include/config/NUMA_BALANCING) \
    $(wildcard include/config/SCHED_CACHE) \
    $(wildcard include/config/ARCH_HAS_LAZY_MMU_MODE) \
    $(wildcard include/config/FAULT_INJECTION) \
    $(wildcard include/config/LATENCYTOP) \
    $(wildcard include/config/KMSAN) \
    $(wildcard include/config/KUNIT) \
    $(wildcard include/config/FUNCTION_GRAPH_TRACER) \
    $(wildcard include/config/TRACING) \
    $(wildcard include/config/MEMCG) \
    $(wildcard include/config/UPROBES) \
    $(wildcard include/config/BCACHE) \
    $(wildcard include/config/MMU) \
    $(wildcard include/config/VMAP_STACK) \
    $(wildcard include/config/LIVEPATCH) \
    $(wildcard include/config/SECURITY) \
    $(wildcard include/config/BPF_SYSCALL) \
    $(wildcard include/config/KSTACK_ERASE) \
    $(wildcard include/config/KSTACK_ERASE_METRICS) \
    $(wildcard include/config/X86_MCE) \
    $(wildcard include/config/KRETPROBES) \
    $(wildcard include/config/RETHOOK) \
    $(wildcard include/config/ARCH_HAS_PARANOID_L1D_FLUSH) \
    $(wildcard include/config/RV) \
    $(wildcard include/config/RV_PER_TASK_MONITORS) \
    $(wildcard include/config/USER_EVENTS) \
    $(wildcard include/config/UNWIND_USER) \
    $(wildcard include/config/SCHED_PROXY_EXEC) \
    $(wildcard include/config/PREEMPT_DYNAMIC) \
    $(wildcard include/config/HAVE_PREEMPT_DYNAMIC_CALL) \
    $(wildcard include/config/HAVE_PREEMPT_DYNAMIC_KEY) \
    $(wildcard include/config/MEM_ALLOC_PROFILING_DEBUG) \
    $(wildcard include/config/SCHED_MM_CID) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/sched.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/current.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/processor.h \
    $(wildcard include/config/COMPAT) \
    $(wildcard include/config/ARM64_64K_PAGES) \
    $(wildcard include/config/KUSER_HELPERS) \
    $(wildcard include/config/ARM64_FORCE_52BIT) \
    $(wildcard include/config/HAVE_HW_BREAKPOINT) \
    $(wildcard include/config/ARM64_MTE) \
    $(wildcard include/config/ARM64_GCS) \
    $(wildcard include/config/ARM64_TAGGED_ADDR_ABI) \
  /root/s666ln-work/src/linux-7.3/include/linux/build_bug.h \
  /root/s666ln-work/src/linux-7.3/include/linux/cache.h \
    $(wildcard include/config/ARCH_HAS_CACHE_LINE_SIZE) \
  /root/s666ln-work/src/linux-7.3/include/vdso/cache.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/cache.h \
    $(wildcard include/config/KASAN_HW_TAGS) \
  /root/s666ln-work/src/linux-7.3/include/linux/bitops.h \
  /root/s666ln-work/src/linux-7.3/include/linux/bits.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/bits.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/bits.h \
  /root/s666ln-work/src/linux-7.3/include/linux/overflow.h \
  /root/s666ln-work/src/linux-7.3/include/linux/limits.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/limits.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/limits.h \
  /root/s666ln-work/src/linux-7.3/include/linux/typecheck.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/generic-non-atomic.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/barrier.h \
    $(wildcard include/config/ARM64_PSEUDO_NMI) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/alternative-macros.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/cpucaps.h \
    $(wildcard include/config/ARM64_EPAN) \
    $(wildcard include/config/ARM64_SVE) \
    $(wildcard include/config/ARM64_SME) \
    $(wildcard include/config/ARM64_CNP) \
    $(wildcard include/config/ARM64_BTI) \
    $(wildcard include/config/ARM64_TLB_RANGE) \
    $(wildcard include/config/ARM64_POE) \
    $(wildcard include/config/ARM64_HAFT) \
    $(wildcard include/config/UNMAP_KERNEL_AT_EL0) \
    $(wildcard include/config/ARM64_ERRATUM_843419) \
    $(wildcard include/config/ARM64_ERRATUM_1742098) \
    $(wildcard include/config/ARM64_ERRATUM_2645198) \
    $(wildcard include/config/ARM64_ERRATUM_2658417) \
    $(wildcard include/config/CAVIUM_ERRATUM_23154) \
    $(wildcard include/config/ARM64_WORKAROUND_DISABLE_CNP) \
    $(wildcard include/config/ARM64_WORKAROUND_REPEAT_TLBI_SYNC) \
    $(wildcard include/config/ARM64_ERRATUM_3194386) \
    $(wildcard include/config/ARM64_ERRATUM_4193714) \
    $(wildcard include/config/HW_PERF_EVENTS) \
    $(wildcard include/config/ARM64_LSUI) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/cpucap-defs.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/insn-def.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/brk-imm.h \
  /root/s666ln-work/src/linux-7.3/include/linux/stringify.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/barrier.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/bitops.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/builtin-__ffs.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/builtin-ffs.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/builtin-__fls.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/builtin-fls.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/ffz.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/fls64.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/sched.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/hweight.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/arch_hweight.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/const_hweight.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/atomic.h \
  /root/s666ln-work/src/linux-7.3/include/linux/atomic.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/atomic.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/cmpxchg.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/lse.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/atomic_ll_sc.h \
    $(wildcard include/config/CC_HAS_K_CONSTRAINT) \
  /root/s666ln-work/src/linux-7.3/include/linux/export.h \
    $(wildcard include/config/MODVERSIONS) \
    $(wildcard include/config/GENDWARFKSYMS) \
  /root/s666ln-work/src/linux-7.3/include/linux/linkage.h \
    $(wildcard include/config/ARCH_USE_SYM_ANNOTATIONS) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/linkage.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/alternative.h \
    $(wildcard include/config/MODULES) \
  /root/s666ln-work/src/linux-7.3/include/linux/init.h \
    $(wildcard include/config/MEMORY_HOTPLUG) \
    $(wildcard include/config/HAVE_ARCH_PREL32_RELOCATIONS) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/atomic_lse.h \
  /root/s666ln-work/src/linux-7.3/include/linux/atomic/atomic-arch-fallback.h \
    $(wildcard include/config/GENERIC_ATOMIC64) \
  /root/s666ln-work/src/linux-7.3/include/linux/atomic/atomic-long.h \
  /root/s666ln-work/src/linux-7.3/include/linux/atomic/atomic-instrumented.h \
  /root/s666ln-work/src/linux-7.3/include/linux/instrumented.h \
    $(wildcard include/config/DEBUG_ATOMIC) \
    $(wildcard include/config/DEBUG_ATOMIC_LARGEST_ALIGN) \
  /root/s666ln-work/src/linux-7.3/include/linux/bug.h \
    $(wildcard include/config/GENERIC_BUG) \
    $(wildcard include/config/PRINTK) \
    $(wildcard include/config/BUG_ON_DATA_CORRUPTION) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/bug.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/asm-bug.h \
    $(wildcard include/config/DEBUG_BUGVERBOSE) \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bug.h \
    $(wildcard include/config/DEBUG_BUGVERBOSE_DETAILED) \
    $(wildcard include/config/BUG) \
    $(wildcard include/config/GENERIC_BUG_RELATIVE_POINTERS) \
  /root/s666ln-work/src/linux-7.3/include/linux/instrumentation.h \
    $(wildcard include/config/NOINSTR_VALIDATION) \
  /root/s666ln-work/src/linux-7.3/include/linux/once_lite.h \
  /root/s666ln-work/src/linux-7.3/include/linux/panic.h \
    $(wildcard include/config/PANIC_TIMEOUT) \
  /root/s666ln-work/src/linux-7.3/include/linux/stdarg.h \
  /root/s666ln-work/src/linux-7.3/include/linux/printk.h \
    $(wildcard include/config/MESSAGE_LOGLEVEL_DEFAULT) \
    $(wildcard include/config/CONSOLE_LOGLEVEL_DEFAULT) \
    $(wildcard include/config/CONSOLE_LOGLEVEL_QUIET) \
    $(wildcard include/config/EARLY_PRINTK) \
    $(wildcard include/config/PRINTK_INDEX) \
    $(wildcard include/config/DYNAMIC_DEBUG) \
    $(wildcard include/config/DYNAMIC_DEBUG_CORE) \
  /root/s666ln-work/src/linux-7.3/include/linux/kern_levels.h \
  /root/s666ln-work/src/linux-7.3/include/linux/ratelimit_types.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/param.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/param.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/param.h \
    $(wildcard include/config/HZ) \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/param.h \
  /root/s666ln-work/src/linux-7.3/include/linux/spinlock_types_raw.h \
    $(wildcard include/config/DEBUG_SPINLOCK) \
    $(wildcard include/config/DEBUG_LOCK_ALLOC) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/spinlock_types.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/qspinlock_types.h \
    $(wildcard include/config/NR_CPUS) \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/qrwlock_types.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/byteorder.h \
  /root/s666ln-work/src/linux-7.3/include/linux/byteorder/little_endian.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/byteorder/little_endian.h \
  /root/s666ln-work/src/linux-7.3/include/linux/swab.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/swab.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/uapi/asm/swab.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/swab.h \
  /root/s666ln-work/src/linux-7.3/include/linux/byteorder/generic.h \
  /root/s666ln-work/src/linux-7.3/include/linux/lockdep_types.h \
    $(wildcard include/config/PROVE_RAW_LOCK_NESTING) \
    $(wildcard include/config/LOCK_STAT) \
  /root/s666ln-work/src/linux-7.3/include/linux/dynamic_debug.h \
    $(wildcard include/config/JUMP_LABEL) \
  /root/s666ln-work/src/linux-7.3/include/linux/jump_label.h \
    $(wildcard include/config/HAVE_ARCH_JUMP_LABEL_RELATIVE) \
  /root/s666ln-work/src/linux-7.3/include/linux/cleanup.h \
  /root/s666ln-work/src/linux-7.3/include/linux/err.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/uapi/asm/errno.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/errno.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/errno-base.h \
  /root/s666ln-work/src/linux-7.3/include/linux/args.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/jump_label.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/insn.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kmsan-checks.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/instrumented-atomic.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/lock.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/instrumented-lock.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/non-atomic.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/non-instrumented-non-atomic.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/le.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/bitops/ext2-atomic-setbit.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kasan-enabled.h \
    $(wildcard include/config/ARCH_DEFER_KASAN) \
    $(wildcard include/config/KASAN) \
  /root/s666ln-work/src/linux-7.3/include/linux/static_key.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/cputype.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/sysreg.h \
    $(wildcard include/config/BROKEN_GAS_INST) \
    $(wildcard include/config/ARM64_PA_BITS_52) \
    $(wildcard include/config/ARM64_4K_PAGES) \
    $(wildcard include/config/ARM64_16K_PAGES) \
    $(wildcard include/config/AMPERE_ERRATUM_AC04_CPU_23) \
  /root/s666ln-work/src/linux-7.3/include/linux/kasan-tags.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/gpr-num.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/sysreg-defs.h \
  /root/s666ln-work/src/linux-7.3/include/linux/bitfield.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/mte-def.h \
  /root/s666ln-work/src/linux-7.3/include/linux/string.h \
    $(wildcard include/config/BINARY_PRINTF) \
  /root/s666ln-work/src/linux-7.3/include/linux/array_size.h \
  /root/s666ln-work/src/linux-7.3/include/linux/errno.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/errno.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/string.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/string.h \
    $(wildcard include/config/ARCH_HAS_UACCESS_FLUSHCACHE) \
  /root/s666ln-work/src/linux-7.3/include/linux/thread_info.h \
    $(wildcard include/config/GENERIC_ENTRY) \
    $(wildcard include/config/ARCH_HAS_PREEMPT_LAZY) \
    $(wildcard include/config/HAVE_ARCH_WITHIN_STACK_FRAMES) \
    $(wildcard include/config/SH) \
  /root/s666ln-work/src/linux-7.3/include/linux/restart_block.h \
  /root/s666ln-work/src/linux-7.3/include/linux/time64.h \
  /root/s666ln-work/src/linux-7.3/include/linux/math64.h \
    $(wildcard include/config/ARCH_SUPPORTS_INT128) \
  /root/s666ln-work/src/linux-7.3/include/vdso/math64.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/time64.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/time.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/time_types.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/thread_info.h \
    $(wildcard include/config/ARM64_SW_TTBR0_PAN) \
    $(wildcard include/config/ARM64_MPAM) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/memory.h \
    $(wildcard include/config/ARM64_VA_BITS) \
    $(wildcard include/config/KASAN_SHADOW_OFFSET) \
    $(wildcard include/config/RANDOMIZE_BASE) \
    $(wildcard include/config/DEBUG_VIRTUAL) \
    $(wildcard include/config/EFI) \
    $(wildcard include/config/ARM_GIC_V3_ITS) \
  /root/s666ln-work/src/linux-7.3/include/linux/sizes.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/page-def.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/page.h \
    $(wildcard include/config/PAGE_SHIFT) \
  /root/s666ln-work/src/linux-7.3/include/linux/mmdebug.h \
    $(wildcard include/config/DEBUG_VM) \
    $(wildcard include/config/DEBUG_VM_IRQSOFF) \
    $(wildcard include/config/DEBUG_VM_PGFLAGS) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/boot.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/sections.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/sections.h \
    $(wildcard include/config/HAVE_FUNCTION_DESCRIPTORS) \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/memory_model.h \
    $(wildcard include/config/FLATMEM) \
    $(wildcard include/config/SPARSEMEM_VMEMMAP) \
    $(wildcard include/config/SPARSEMEM) \
  /root/s666ln-work/src/linux-7.3/include/linux/pfn.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/stack_pointer.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/processor.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/vdso/processor.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/cpufeature.h \
    $(wildcard include/config/ARM64_DEBUG_PRIORITY_MASKING) \
    $(wildcard include/config/ARM64_BTI_KERNEL) \
    $(wildcard include/config/ARM64_PA_BITS) \
    $(wildcard include/config/ARM64_HW_AFDBM) \
    $(wildcard include/config/ARM64_AMU_EXTN) \
    $(wildcard include/config/ARM64_LPA2) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/hwcap.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/hwcap.h \
  /root/s666ln-work/src/linux-7.3/include/linux/log2.h \
    $(wildcard include/config/ARCH_HAS_ILOG2_U32) \
    $(wildcard include/config/ARCH_HAS_ILOG2_U64) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/kernel-hwcap.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kernel.h \
    $(wildcard include/config/PREEMPT_VOLUNTARY_BUILD) \
    $(wildcard include/config/PREEMPT_) \
    $(wildcard include/config/PROVE_LOCKING) \
    $(wildcard include/config/DYNAMIC_FTRACE) \
  /root/s666ln-work/src/linux-7.3/include/linux/align.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/align.h \
  /root/s666ln-work/src/linux-7.3/include/linux/container_of.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kstrtox.h \
  /root/s666ln-work/src/linux-7.3/include/linux/minmax.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sprintf.h \
  /root/s666ln-work/src/linux-7.3/include/linux/static_call_types.h \
    $(wildcard include/config/HAVE_STATIC_CALL) \
    $(wildcard include/config/HAVE_STATIC_CALL_INLINE) \
  /root/s666ln-work/src/linux-7.3/include/linux/trace_printk.h \
  /root/s666ln-work/src/linux-7.3/include/linux/instruction_pointer.h \
  /root/s666ln-work/src/linux-7.3/include/linux/util_macros.h \
    $(wildcard include/config/FOO_SUSPEND) \
  /root/s666ln-work/src/linux-7.3/include/linux/wordpart.h \
  /root/s666ln-work/src/linux-7.3/include/linux/cpumask.h \
    $(wildcard include/config/FORCE_NR_CPUS) \
    $(wildcard include/config/HOTPLUG_CPU) \
    $(wildcard include/config/DEBUG_PER_CPU_MAPS) \
    $(wildcard include/config/CPUMASK_OFFSTACK) \
  /root/s666ln-work/src/linux-7.3/include/linux/bitmap.h \
  /root/s666ln-work/src/linux-7.3/include/linux/find.h \
  /root/s666ln-work/src/linux-7.3/include/linux/bitmap-str.h \
  /root/s666ln-work/src/linux-7.3/include/linux/cpumask_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/threads.h \
    $(wildcard include/config/BASE_SMALL) \
  /root/s666ln-work/src/linux-7.3/include/linux/gfp_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/numa.h \
    $(wildcard include/config/NUMA_KEEP_MEMINFO) \
    $(wildcard include/config/HAVE_ARCH_NODE_DEV_GROUP) \
  /root/s666ln-work/src/linux-7.3/include/linux/nodemask.h \
    $(wildcard include/config/HIGHMEM) \
  /root/s666ln-work/src/linux-7.3/include/linux/nodemask_types.h \
    $(wildcard include/config/NODES_SHIFT) \
  /root/s666ln-work/src/linux-7.3/include/linux/random.h \
    $(wildcard include/config/VMGENID) \
  /root/s666ln-work/src/linux-7.3/include/linux/list.h \
    $(wildcard include/config/LIST_HARDENED) \
    $(wildcard include/config/DEBUG_LIST) \
  /root/s666ln-work/src/linux-7.3/include/linux/poison.h \
    $(wildcard include/config/ILLEGAL_POINTER_VALUE) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/random.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/ioctl.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/uapi/asm/ioctl.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/ioctl.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/ioctl.h \
  /root/s666ln-work/src/linux-7.3/include/linux/irqnr.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/irqnr.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/sparsemem.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/pgtable-prot.h \
    $(wildcard include/config/HAVE_ARCH_USERFAULTFD_WP) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/pgtable-hwdef.h \
    $(wildcard include/config/PGTABLE_LEVELS) \
    $(wildcard include/config/ARM64_CONT_PTE_SHIFT) \
    $(wildcard include/config/ARM64_CONT_PMD_SHIFT) \
    $(wildcard include/config/ARM64_VA_BITS_52) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/pgtable-types.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/rsi.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/rsi_cmds.h \
  /root/s666ln-work/src/linux-7.3/include/linux/arm-smccc.h \
    $(wildcard include/config/HAVE_ARM_SMCCC) \
    $(wildcard include/config/ARM) \
  /root/s666ln-work/src/linux-7.3/include/linux/uuid.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/rsi_smc.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/hw_breakpoint.h \
    $(wildcard include/config/CPU_PM) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/virt.h \
    $(wildcard include/config/KVM) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/ptrace.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/ptrace.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/sve_context.h \
  /root/s666ln-work/src/linux-7.3/include/linux/irqchip/arm-gic-v3-prio.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/stacktrace/frame.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/kasan.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/mte-kasan.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/pointer_auth.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/prctl.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/spectre.h \
  /root/s666ln-work/src/linux-7.3/include/linux/smp.h \
    $(wildcard include/config/UP_LATE_INIT) \
    $(wildcard include/config/CSD_LOCK_WAIT_DEBUG) \
  /root/s666ln-work/src/linux-7.3/include/linux/smp_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/llist.h \
    $(wildcard include/config/ARCH_HAVE_NMI_SAFE_CMPXCHG) \
  /root/s666ln-work/src/linux-7.3/include/linux/preempt.h \
    $(wildcard include/config/HAS_SEPARATE_PREEMPT_RESCHED_BITS) \
    $(wildcard include/config/PREEMPT_COUNT) \
    $(wildcard include/config/TRACE_PREEMPT_TOGGLE) \
    $(wildcard include/config/PREEMPT_NONE) \
    $(wildcard include/config/PREEMPT_VOLUNTARY) \
    $(wildcard include/config/PREEMPT) \
    $(wildcard include/config/PREEMPT_LAZY) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/preempt.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/smp.h \
    $(wildcard include/config/ARM64_ACPI_PARKING_PROTOCOL) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/percpu.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/percpu.h \
    $(wildcard include/config/HAVE_SETUP_PER_CPU_AREA) \
  /root/s666ln-work/src/linux-7.3/include/linux/percpu-defs.h \
    $(wildcard include/config/ARCH_MODULE_NEEDS_WEAK_PER_CPU) \
    $(wildcard include/config/AMD_MEM_ENCRYPT) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/fpsimd.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/sigcontext.h \
  /root/s666ln-work/src/linux-7.3/include/linux/futex_types.h \
    $(wildcard include/config/FUTEX) \
    $(wildcard include/config/FUTEX_PRIVATE_HASH) \
    $(wildcard include/config/FUTEX_ROBUST_UNLOCK) \
  /root/s666ln-work/src/linux-7.3/include/linux/mutex_types.h \
    $(wildcard include/config/MUTEX_SPIN_ON_OWNER) \
    $(wildcard include/config/DEBUG_MUTEXES) \
  /root/s666ln-work/src/linux-7.3/include/linux/osq_lock.h \
  /root/s666ln-work/src/linux-7.3/include/linux/spinlock_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rwlock_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/irqflags_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/pid_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sem_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/shm.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/page.h \
  /root/s666ln-work/src/linux-7.3/include/linux/personality.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/personality.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/getorder.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/shmparam.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/shmparam.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kmsan_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/plist_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/hrtimer_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/timerqueue_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rbtree_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/timer_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/seccomp_types.h \
    $(wildcard include/config/SECCOMP) \
  /root/s666ln-work/src/linux-7.3/include/linux/refcount_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/resource.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/resource.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/uapi/asm/resource.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/resource.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/resource.h \
  /root/s666ln-work/src/linux-7.3/include/linux/latencytop.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/prio.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/signal_types.h \
    $(wildcard include/config/OLD_SIGACTION) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/signal.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/signal.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/signal.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/signal.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/signal.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/signal-defs.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/uapi/asm/siginfo.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/siginfo.h \
  /root/s666ln-work/src/linux-7.3/include/linux/spinlock.h \
  /root/s666ln-work/src/linux-7.3/include/linux/irqflags.h \
    $(wildcard include/config/IRQSOFF_TRACER) \
    $(wildcard include/config/PREEMPT_TRACER) \
    $(wildcard include/config/DEBUG_IRQFLAGS) \
    $(wildcard include/config/TRACE_IRQFLAGS_SUPPORT) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/irqflags.h \
  /root/s666ln-work/src/linux-7.3/include/linux/interrupt_rc.h \
  /root/s666ln-work/src/linux-7.3/include/linux/processor.h \
  /root/s666ln-work/src/linux-7.3/include/linux/bottom_half.h \
  /root/s666ln-work/src/linux-7.3/include/linux/lockdep.h \
    $(wildcard include/config/DEBUG_LOCKING_API_SELFTESTS) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/mmiowb.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/mmiowb.h \
    $(wildcard include/config/MMIOWB) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/spinlock.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/qspinlock.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/qspinlock.h \
    $(wildcard include/config/QUEUED_SPINLOCKS_TRACE_CONTENDED_RELEASE) \
  /root/s666ln-work/src/linux-7.3/include/linux/tracepoint-defs.h \
    $(wildcard include/config/TRACEPOINTS) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/qrwlock.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/qrwlock.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rwlock.h \
  /root/s666ln-work/src/linux-7.3/include/linux/spinlock_api_smp.h \
    $(wildcard include/config/INLINE_SPIN_LOCK) \
    $(wildcard include/config/INLINE_SPIN_LOCK_BH) \
    $(wildcard include/config/INLINE_SPIN_LOCK_IRQ) \
    $(wildcard include/config/INLINE_SPIN_LOCK_IRQSAVE) \
    $(wildcard include/config/INLINE_SPIN_TRYLOCK) \
    $(wildcard include/config/INLINE_SPIN_TRYLOCK_BH) \
    $(wildcard include/config/UNINLINE_SPIN_UNLOCK) \
    $(wildcard include/config/INLINE_SPIN_UNLOCK_BH) \
    $(wildcard include/config/INLINE_SPIN_UNLOCK_IRQ) \
    $(wildcard include/config/INLINE_SPIN_UNLOCK_IRQRESTORE) \
    $(wildcard include/config/GENERIC_LOCKBREAK) \
  /root/s666ln-work/src/linux-7.3/include/linux/rwlock_api_smp.h \
    $(wildcard include/config/INLINE_READ_LOCK) \
    $(wildcard include/config/INLINE_WRITE_LOCK) \
    $(wildcard include/config/INLINE_READ_LOCK_BH) \
    $(wildcard include/config/INLINE_WRITE_LOCK_BH) \
    $(wildcard include/config/INLINE_READ_LOCK_IRQ) \
    $(wildcard include/config/INLINE_WRITE_LOCK_IRQ) \
    $(wildcard include/config/INLINE_READ_LOCK_IRQSAVE) \
    $(wildcard include/config/INLINE_WRITE_LOCK_IRQSAVE) \
    $(wildcard include/config/INLINE_READ_TRYLOCK) \
    $(wildcard include/config/INLINE_WRITE_TRYLOCK) \
    $(wildcard include/config/INLINE_READ_UNLOCK) \
    $(wildcard include/config/INLINE_WRITE_UNLOCK) \
    $(wildcard include/config/INLINE_READ_UNLOCK_BH) \
    $(wildcard include/config/INLINE_WRITE_UNLOCK_BH) \
    $(wildcard include/config/INLINE_READ_UNLOCK_IRQ) \
    $(wildcard include/config/INLINE_WRITE_UNLOCK_IRQ) \
    $(wildcard include/config/INLINE_READ_UNLOCK_IRQRESTORE) \
    $(wildcard include/config/INLINE_WRITE_UNLOCK_IRQRESTORE) \
  /root/s666ln-work/src/linux-7.3/include/linux/syscall_user_dispatch_types.h \
    $(wildcard include/config/SYSCALL_USER_DISPATCH) \
  /root/s666ln-work/src/linux-7.3/include/linux/mm_types_task.h \
    $(wildcard include/config/ARCH_WANT_BATCHED_UNMAP_TLB_FLUSH) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/tlbbatch.h \
  /root/s666ln-work/src/linux-7.3/include/linux/netdevice_xmit.h \
    $(wildcard include/config/NET_ACT_MIRRED) \
    $(wildcard include/config/NET_EGRESS) \
    $(wildcard include/config/NF_DUP_NETDEV) \
  /root/s666ln-work/src/linux-7.3/include/linux/task_io_accounting.h \
    $(wildcard include/config/TASK_IO_ACCOUNTING) \
  /root/s666ln-work/src/linux-7.3/include/linux/posix-timers_types.h \
    $(wildcard include/config/POSIX_TIMERS) \
  /root/s666ln-work/src/linux-7.3/include/linux/rseq_types.h \
    $(wildcard include/config/RSEQ) \
    $(wildcard include/config/RSEQ_SLICE_EXTENSION) \
  /root/s666ln-work/src/linux-7.3/include/linux/irq_work_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/workqueue_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/seqlock_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kcsan.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rv.h \
    $(wildcard include/config/RV_LTL_MONITOR) \
    $(wildcard include/config/RV_HA_MONITOR) \
    $(wildcard include/config/RV_REACTORS) \
  /root/s666ln-work/src/linux-7.3/include/linux/uidgid_types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/unwind_deferred_types.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/kmap_size.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/kmap_size.h \
    $(wildcard include/config/DEBUG_KMAP_LOCAL) \
  /root/s666ln-work/src/linux-7.3/include/generated/rq-offsets.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/ext.h \
    $(wildcard include/config/EXT_SUB_SCHED) \
    $(wildcard include/config/EXT_GROUP_SCHED) \
  /root/s666ln-work/src/linux-7.3/include/linux/jiffies.h \
  /root/s666ln-work/src/linux-7.3/include/linux/time.h \
  /root/s666ln-work/src/linux-7.3/include/linux/time32.h \
  /root/s666ln-work/src/linux-7.3/include/linux/timex.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/timex.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/timex.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/arch_timer.h \
    $(wildcard include/config/ARM_ARCH_TIMER_OOL_WORKAROUND) \
  /root/s666ln-work/src/linux-7.3/include/linux/percpu.h \
    $(wildcard include/config/KMALLOC_PARTITION_CACHES) \
    $(wildcard include/config/PAGE_SIZE_4KB) \
    $(wildcard include/config/NEED_PER_CPU_PAGE_FIRST_CHUNK) \
  /root/s666ln-work/src/linux-7.3/include/linux/alloc_tag.h \
    $(wildcard include/config/MEM_ALLOC_PROFILING_ENABLED_BY_DEFAULT) \
  /root/s666ln-work/src/linux-7.3/include/linux/codetag.h \
    $(wildcard include/config/CODE_TAGGING) \
  /root/s666ln-work/src/linux-7.3/include/clocksource/arm_arch_timer.h \
    $(wildcard include/config/ARM_ARCH_TIMER) \
  /root/s666ln-work/src/linux-7.3/include/linux/timecounter.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/timex.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/time32.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/time.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/jiffies.h \
  /root/s666ln-work/src/linux-7.3/include/generated/timeconst.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/delay.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/delay.h \
  /root/s666ln-work/src/linux-7.3/include/linux/module.h \
    $(wildcard include/config/SYSFS) \
    $(wildcard include/config/MODULES_TREE_LOOKUP) \
    $(wildcard include/config/STACKTRACE_BUILD_ID) \
    $(wildcard include/config/ARCH_USES_CFI_TRAPS) \
    $(wildcard include/config/MODULE_SIG) \
    $(wildcard include/config/KALLSYMS) \
    $(wildcard include/config/TREE_SRCU) \
    $(wildcard include/config/BPF_EVENTS) \
    $(wildcard include/config/DEBUG_INFO_BTF_MODULES) \
    $(wildcard include/config/EVENT_TRACING) \
    $(wildcard include/config/KPROBES) \
    $(wildcard include/config/MODULE_UNLOAD) \
    $(wildcard include/config/CONSTRUCTORS) \
    $(wildcard include/config/FUNCTION_ERROR_INJECTION) \
    $(wildcard include/config/MITIGATION_RETPOLINE) \
  /root/s666ln-work/src/linux-7.3/include/linux/stat.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/stat.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/uapi/asm/stat.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/stat.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/compat.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/compat.h \
    $(wildcard include/config/COMPAT_FOR_U64_ALIGNMENT) \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/task_stack.h \
    $(wildcard include/config/STACK_GROWSUP) \
    $(wildcard include/config/DEBUG_STACK_USAGE) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/magic.h \
  /root/s666ln-work/src/linux-7.3/include/linux/refcount.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kasan.h \
    $(wildcard include/config/KASAN_STACK) \
    $(wildcard include/config/KASAN_VMALLOC) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/stat.h \
  /root/s666ln-work/src/linux-7.3/include/linux/uidgid.h \
    $(wildcard include/config/MULTIUSER) \
    $(wildcard include/config/USER_NS) \
  /root/s666ln-work/src/linux-7.3/include/linux/highuid.h \
  /root/s666ln-work/src/linux-7.3/include/linux/buildid.h \
    $(wildcard include/config/VMCORE_INFO) \
  /root/s666ln-work/src/linux-7.3/include/linux/kmod.h \
  /root/s666ln-work/src/linux-7.3/include/linux/umh.h \
  /root/s666ln-work/src/linux-7.3/include/linux/gfp.h \
    $(wildcard include/config/ZONE_DMA) \
    $(wildcard include/config/ZONE_DMA32) \
    $(wildcard include/config/ZONE_DEVICE) \
    $(wildcard include/config/CONTIG_ALLOC) \
  /root/s666ln-work/src/linux-7.3/include/linux/mmzone.h \
    $(wildcard include/config/ARCH_FORCE_MAX_ORDER) \
    $(wildcard include/config/PAGE_BLOCK_MAX_ORDER) \
    $(wildcard include/config/HAVE_GIGANTIC_FOLIOS) \
    $(wildcard include/config/HUGETLB_PAGE) \
    $(wildcard include/config/HUGETLB_PAGE_OPTIMIZE_VMEMMAP) \
    $(wildcard include/config/CMA) \
    $(wildcard include/config/MEMORY_ISOLATION) \
    $(wildcard include/config/ZSMALLOC) \
    $(wildcard include/config/UNACCEPTED_MEMORY) \
    $(wildcard include/config/IOMMU_SUPPORT) \
    $(wildcard include/config/SWAP) \
    $(wildcard include/config/TRANSPARENT_HUGEPAGE) \
    $(wildcard include/config/LRU_GEN_STATS) \
    $(wildcard include/config/LRU_GEN_WALKS_MMU) \
    $(wildcard include/config/MEMORY_FAILURE) \
    $(wildcard include/config/PAGE_EXTENSION) \
    $(wildcard include/config/DEFERRED_STRUCT_PAGE_INIT) \
    $(wildcard include/config/HAVE_MEMORYLESS_NODES) \
    $(wildcard include/config/SPARSEMEM_EXTREME) \
    $(wildcard include/config/SPARSEMEM_VMEMMAP_PREINIT) \
    $(wildcard include/config/HAVE_ARCH_PFN_VALID) \
  /root/s666ln-work/src/linux-7.3/include/linux/list_nulls.h \
  /root/s666ln-work/src/linux-7.3/include/linux/wait.h \
  /root/s666ln-work/src/linux-7.3/include/linux/seqlock.h \
    $(wildcard include/config/CC_IS_GCC) \
    $(wildcard include/config/GCC_VERSION) \
    $(wildcard include/config/UBSAN_ALIGNMENT) \
  /root/s666ln-work/src/linux-7.3/include/linux/mutex.h \
  /root/s666ln-work/src/linux-7.3/include/linux/debug_locks.h \
  /root/s666ln-work/src/linux-7.3/include/linux/pageblock-flags.h \
    $(wildcard include/config/HUGETLB_PAGE_SIZE_VARIABLE) \
  /root/s666ln-work/src/linux-7.3/include/linux/page-flags-layout.h \
  /root/s666ln-work/src/linux-7.3/include/generated/bounds.h \
  /root/s666ln-work/src/linux-7.3/include/linux/mm_types.h \
    $(wildcard include/config/HAVE_ALIGNED_STRUCT_PAGE) \
    $(wildcard include/config/SLAB_OBJ_EXT) \
    $(wildcard include/config/HUGETLB_PMD_PAGE_TABLE_SHARING) \
    $(wildcard include/config/SLAB_FREELIST_HARDENED) \
    $(wildcard include/config/USERFAULTFD) \
    $(wildcard include/config/ANON_VMA_NAME) \
    $(wildcard include/config/PER_VMA_LOCK) \
    $(wildcard include/config/HAVE_ARCH_COMPAT_MMAP_BASES) \
    $(wildcard include/config/MEMBARRIER) \
    $(wildcard include/config/ARCH_HAS_ELF_CORE_EFLAGS) \
    $(wildcard include/config/AIO) \
    $(wildcard include/config/MMU_NOTIFIER) \
    $(wildcard include/config/SPLIT_PMD_PTLOCKS) \
    $(wildcard include/config/IOMMU_MM_DATA) \
    $(wildcard include/config/KSM) \
    $(wildcard include/config/MM_ID) \
    $(wildcard include/config/CORE_DUMP_DEFAULT_ELF_HEADERS) \
  /root/s666ln-work/src/linux-7.3/include/linux/auxvec.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/auxvec.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/auxvec.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kref.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rbtree.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rcupdate.h \
    $(wildcard include/config/TINY_RCU) \
    $(wildcard include/config/RCU_STRICT_GRACE_PERIOD) \
    $(wildcard include/config/RCU_LAZY) \
    $(wildcard include/config/RCU_STALL_COMMON) \
    $(wildcard include/config/VIRT_XFER_TO_GUEST_WORK) \
    $(wildcard include/config/RCU_NOCB_CPU) \
    $(wildcard include/config/TASKS_RCU_GENERIC) \
    $(wildcard include/config/TASKS_RUDE_RCU) \
    $(wildcard include/config/TREE_RCU) \
    $(wildcard include/config/DEBUG_OBJECTS_RCU_HEAD) \
    $(wildcard include/config/PROVE_RCU) \
    $(wildcard include/config/ARCH_WEAK_RELEASE_ACQUIRE) \
  /root/s666ln-work/src/linux-7.3/include/linux/context_tracking_irq.h \
    $(wildcard include/config/CONTEXT_TRACKING_IDLE) \
  /root/s666ln-work/src/linux-7.3/include/linux/rcutree.h \
  /root/s666ln-work/src/linux-7.3/include/linux/maple_tree.h \
    $(wildcard include/config/DEBUG_MAPLE_TREE) \
  /root/s666ln-work/src/linux-7.3/include/linux/rwsem.h \
    $(wildcard include/config/RWSEM_SPIN_ON_OWNER) \
    $(wildcard include/config/DEBUG_RWSEMS) \
  /root/s666ln-work/src/linux-7.3/include/linux/completion.h \
  /root/s666ln-work/src/linux-7.3/include/linux/swait.h \
  /root/s666ln-work/src/linux-7.3/include/linux/uprobes.h \
  /root/s666ln-work/src/linux-7.3/include/linux/timer.h \
    $(wildcard include/config/DEBUG_OBJECTS_TIMERS) \
    $(wildcard include/config/NO_HZ_COMMON) \
  /root/s666ln-work/src/linux-7.3/include/linux/ktime.h \
  /root/s666ln-work/src/linux-7.3/include/vdso/ktime.h \
  /root/s666ln-work/src/linux-7.3/include/linux/timekeeping.h \
    $(wildcard include/config/POSIX_AUX_CLOCKS) \
    $(wildcard include/config/GENERIC_CMOS_UPDATE) \
  /root/s666ln-work/src/linux-7.3/include/linux/clocksource_ids.h \
  /root/s666ln-work/src/linux-7.3/include/linux/debugobjects.h \
    $(wildcard include/config/DEBUG_OBJECTS) \
    $(wildcard include/config/DEBUG_OBJECTS_FREE) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/uprobes.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/debug-monitors.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/esr.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/probes.h \
  /root/s666ln-work/src/linux-7.3/include/linux/workqueue.h \
    $(wildcard include/config/DEBUG_OBJECTS_WORK) \
    $(wildcard include/config/FREEZER) \
    $(wildcard include/config/WQ_WATCHDOG) \
  /root/s666ln-work/src/linux-7.3/include/linux/percpu_counter.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/mmu.h \
    $(wildcard include/config/ARM64_E0PD) \
  /root/s666ln-work/src/linux-7.3/include/linux/page-flags.h \
    $(wildcard include/config/PAGE_IDLE_FLAG) \
    $(wildcard include/config/ARCH_USES_PG_ARCH_2) \
    $(wildcard include/config/ARCH_USES_PG_ARCH_3) \
    $(wildcard include/config/MIGRATION) \
    $(wildcard include/config/DEBUG_KMAP_LOCAL_FORCE_MAP) \
  /root/s666ln-work/src/linux-7.3/include/linux/local_lock.h \
  /root/s666ln-work/src/linux-7.3/include/linux/local_lock_internal.h \
  /root/s666ln-work/src/linux-7.3/include/linux/zswap.h \
    $(wildcard include/config/ZSWAP) \
  /root/s666ln-work/src/linux-7.3/include/linux/memory_hotplug.h \
    $(wildcard include/config/ARCH_HAS_ADD_PAGES) \
    $(wildcard include/config/MEMORY_HOTREMOVE) \
  /root/s666ln-work/src/linux-7.3/include/linux/notifier.h \
  /root/s666ln-work/src/linux-7.3/include/linux/srcu.h \
    $(wildcard include/config/TINY_SRCU) \
    $(wildcard include/config/NEED_SRCU_NMI_SAFE) \
  /root/s666ln-work/src/linux-7.3/include/linux/rcu_segcblist.h \
  /root/s666ln-work/src/linux-7.3/include/linux/srcutree.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rcu_node_tree.h \
    $(wildcard include/config/RCU_FANOUT) \
    $(wildcard include/config/RCU_FANOUT_LEAF) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/mmzone.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/mmzone.h \
  /root/s666ln-work/src/linux-7.3/include/linux/topology.h \
    $(wildcard include/config/USE_PERCPU_NUMA_NODE_ID) \
    $(wildcard include/config/SCHED_SMT) \
    $(wildcard include/config/GENERIC_ARCH_TOPOLOGY) \
  /root/s666ln-work/src/linux-7.3/include/linux/arch_topology.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/topology.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/numa.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/numa.h \
    $(wildcard include/config/NUMA_EMU) \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/topology.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sysctl.h \
    $(wildcard include/config/SYSCTL) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/sysctl.h \
  /root/s666ln-work/src/linux-7.3/include/linux/elf.h \
    $(wildcard include/config/ARCH_HAVE_EXTRA_ELF_NOTES) \
    $(wildcard include/config/ARCH_USE_GNU_PROPERTY) \
    $(wildcard include/config/ARCH_HAVE_ELF_PROT) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/elf.h \
    $(wildcard include/config/COMPAT_VDSO) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/user.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/user.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/elf.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/elf-em.h \
  /root/s666ln-work/src/linux-7.3/include/linux/fs.h \
    $(wildcard include/config/FANOTIFY_ACCESS_PERMISSIONS) \
    $(wildcard include/config/FS_POSIX_ACL) \
    $(wildcard include/config/CGROUP_WRITEBACK) \
    $(wildcard include/config/IMA) \
    $(wildcard include/config/FILE_LOCKING) \
    $(wildcard include/config/FSNOTIFY) \
    $(wildcard include/config/EPOLL) \
    $(wildcard include/config/FS_DAX) \
    $(wildcard include/config/BLOCK) \
    $(wildcard include/config/UNICODE) \
  /root/s666ln-work/src/linux-7.3/include/linux/fs/super.h \
  /root/s666ln-work/src/linux-7.3/include/linux/fs/super_types.h \
    $(wildcard include/config/QUOTA) \
    $(wildcard include/config/FS_ENCRYPTION) \
    $(wildcard include/config/FS_VERITY) \
  /root/s666ln-work/src/linux-7.3/include/linux/fs_dirent.h \
  /root/s666ln-work/src/linux-7.3/include/linux/errseq.h \
  /root/s666ln-work/src/linux-7.3/include/linux/list_lru.h \
  /root/s666ln-work/src/linux-7.3/include/linux/shrinker.h \
    $(wildcard include/config/SHRINKER_DEBUG) \
  /root/s666ln-work/src/linux-7.3/include/linux/xarray.h \
    $(wildcard include/config/XARRAY_MULTI) \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/mm.h \
    $(wildcard include/config/MMU_LAZY_TLB_REFCOUNT) \
    $(wildcard include/config/ARCH_HAS_MEMBARRIER_CALLBACKS) \
    $(wildcard include/config/ARCH_HAS_SYNC_CORE_BEFORE_USERMODE) \
  /root/s666ln-work/src/linux-7.3/include/linux/sync_core.h \
    $(wildcard include/config/ARCH_HAS_PREPARE_SYNC_CORE_CMD) \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/coredump.h \
  /root/s666ln-work/src/linux-7.3/include/linux/list_bl.h \
  /root/s666ln-work/src/linux-7.3/include/linux/bit_spinlock.h \
  /root/s666ln-work/src/linux-7.3/include/linux/percpu-rwsem.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rcuwait.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/signal.h \
    $(wildcard include/config/SCHED_AUTOGROUP) \
    $(wildcard include/config/BSD_PROCESS_ACCT) \
    $(wildcard include/config/TASKSTATS) \
  /root/s666ln-work/src/linux-7.3/include/linux/rculist.h \
    $(wildcard include/config/PROVE_RCU_LIST) \
  /root/s666ln-work/src/linux-7.3/include/linux/signal.h \
    $(wildcard include/config/DYNAMIC_SIGFRAME) \
    $(wildcard include/config/PROC_FS) \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/jobctl.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/task.h \
    $(wildcard include/config/HAVE_EXIT_THREAD) \
    $(wildcard include/config/ARCH_WANTS_DYNAMIC_TASK_STRUCT) \
    $(wildcard include/config/HAVE_ARCH_THREAD_STRUCT_WHITELIST) \
  /root/s666ln-work/src/linux-7.3/include/linux/uaccess.h \
    $(wildcard include/config/ARCH_HAS_SUBPAGE_FAULTS) \
    $(wildcard include/config/ARCH_MEMORY_ORDER_TSO) \
    $(wildcard include/config/HARDENED_USERCOPY) \
  /root/s666ln-work/src/linux-7.3/include/linux/fault-inject-usercopy.h \
    $(wildcard include/config/FAULT_INJECTION_USERCOPY) \
  /root/s666ln-work/src/linux-7.3/include/linux/nospec.h \
  /root/s666ln-work/src/linux-7.3/include/linux/ucopysize.h \
    $(wildcard include/config/HARDENED_USERCOPY_DEFAULT_ON) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/uaccess.h \
    $(wildcard include/config/CC_HAS_ASM_GOTO_OUTPUT) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/kernel-pgtable.h \
    $(wildcard include/config/RELOCATABLE) \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/asm-extable.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/mte.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/extable.h \
    $(wildcard include/config/BPF_JIT) \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/access_ok.h \
    $(wildcard include/config/ALTERNATE_USER_ADDRESS_SPACE) \
  /root/s666ln-work/src/linux-7.3/include/linux/cred.h \
  /root/s666ln-work/src/linux-7.3/include/linux/capability.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/capability.h \
  /root/s666ln-work/src/linux-7.3/include/linux/key.h \
    $(wildcard include/config/KEY_NOTIFICATIONS) \
    $(wildcard include/config/NET) \
  /root/s666ln-work/src/linux-7.3/include/linux/assoc_array.h \
    $(wildcard include/config/ASSOCIATIVE_ARRAY) \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/user.h \
    $(wildcard include/config/VFIO_PCI_ZDEV_KVM) \
    $(wildcard include/config/IOMMUFD) \
    $(wildcard include/config/SECRETMEM) \
    $(wildcard include/config/WATCH_QUEUE) \
  /root/s666ln-work/src/linux-7.3/include/linux/ratelimit.h \
  /root/s666ln-work/src/linux-7.3/include/linux/pid.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rhashtable-types.h \
  /root/s666ln-work/src/linux-7.3/include/linux/posix-timers.h \
  /root/s666ln-work/src/linux-7.3/include/linux/alarmtimer.h \
    $(wildcard include/config/RTC_CLASS) \
  /root/s666ln-work/src/linux-7.3/include/linux/hrtimer.h \
    $(wildcard include/config/TIME_LOW_RES) \
    $(wildcard include/config/TIMERFD) \
  /root/s666ln-work/src/linux-7.3/include/linux/hrtimer_rearm.h \
    $(wildcard include/config/HRTIMER_REARM_DEFERRED) \
  /root/s666ln-work/src/linux-7.3/include/linux/timerqueue.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rcuref.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rcu_sync.h \
  /root/s666ln-work/src/linux-7.3/include/linux/quota.h \
    $(wildcard include/config/QUOTA_NETLINK_INTERFACE) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/dqblk_xfs.h \
  /root/s666ln-work/src/linux-7.3/include/linux/dqblk_v1.h \
  /root/s666ln-work/src/linux-7.3/include/linux/dqblk_v2.h \
  /root/s666ln-work/src/linux-7.3/include/linux/dqblk_qtree.h \
  /root/s666ln-work/src/linux-7.3/include/linux/projid.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/quota.h \
  /root/s666ln-work/src/linux-7.3/include/linux/unicode.h \
  /root/s666ln-work/src/linux-7.3/include/linux/dcache.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rculist_bl.h \
  /root/s666ln-work/src/linux-7.3/include/linux/lockref.h \
    $(wildcard include/config/ARCH_USE_CMPXCHG_LOCKREF) \
  /root/s666ln-work/src/linux-7.3/include/linux/stringhash.h \
    $(wildcard include/config/DCACHE_WORD_ACCESS) \
  /root/s666ln-work/src/linux-7.3/include/linux/hash.h \
    $(wildcard include/config/HAVE_ARCH_HASH) \
  /root/s666ln-work/src/linux-7.3/include/linux/vfsdebug.h \
    $(wildcard include/config/DEBUG_VFS) \
  /root/s666ln-work/src/linux-7.3/include/linux/wait_bit.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kdev_t.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/kdev_t.h \
  /root/s666ln-work/src/linux-7.3/include/linux/path.h \
  /root/s666ln-work/src/linux-7.3/include/linux/radix-tree.h \
  /root/s666ln-work/src/linux-7.3/include/linux/semaphore.h \
  /root/s666ln-work/src/linux-7.3/include/linux/fcntl.h \
    $(wildcard include/config/ARCH_32BIT_OFF_T) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/fcntl.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/uapi/asm/fcntl.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/asm-generic/fcntl.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/openat2.h \
  /root/s666ln-work/src/linux-7.3/include/linux/migrate_mode.h \
  /root/s666ln-work/src/linux-7.3/include/linux/delayed_call.h \
  /root/s666ln-work/src/linux-7.3/include/linux/ioprio.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/rt.h \
  /root/s666ln-work/src/linux-7.3/include/linux/iocontext.h \
    $(wildcard include/config/BLK_ICQ) \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/ioprio.h \
  /root/s666ln-work/src/linux-7.3/include/linux/mount.h \
  /root/s666ln-work/src/linux-7.3/include/linux/mnt_idmapping.h \
  /root/s666ln-work/src/linux-7.3/include/linux/slab.h \
    $(wildcard include/config/FAILSLAB) \
    $(wildcard include/config/KFENCE) \
    $(wildcard include/config/SLUB_TINY) \
    $(wildcard include/config/SLUB_DEBUG) \
    $(wildcard include/config/KMALLOC_PARTITION_RANDOM) \
    $(wildcard include/config/KMALLOC_PARTITION_TYPED) \
    $(wildcard include/config/SLAB_BUCKETS) \
  /root/s666ln-work/src/linux-7.3/include/linux/percpu-refcount.h \
  /root/s666ln-work/src/linux-7.3/include/linux/rw_hint.h \
  /root/s666ln-work/src/linux-7.3/include/linux/file_ref.h \
  /root/s666ln-work/src/linux-7.3/include/uapi/linux/fs.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kobject.h \
    $(wildcard include/config/UEVENT_HELPER) \
    $(wildcard include/config/DEBUG_KOBJECT_RELEASE) \
  /root/s666ln-work/src/linux-7.3/include/linux/sysfs.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kernfs.h \
    $(wildcard include/config/KERNFS) \
  /root/s666ln-work/src/linux-7.3/include/linux/idr.h \
  /root/s666ln-work/src/linux-7.3/include/linux/kobject_ns.h \
  /root/s666ln-work/src/linux-7.3/include/linux/moduleparam.h \
    $(wildcard include/config/ALPHA) \
    $(wildcard include/config/PPC64) \
  /root/s666ln-work/src/linux-7.3/include/linux/rbtree_latch.h \
  /root/s666ln-work/src/linux-7.3/include/linux/error-injection.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/error-injection.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/asm/module.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/module.h \
    $(wildcard include/config/HAVE_MOD_ARCH_SPECIFIC) \
  /root/s666ln-work/src/linux-7.3/include/linux/of.h \
    $(wildcard include/config/OF_DYNAMIC) \
    $(wildcard include/config/SPARC) \
    $(wildcard include/config/OF_PROMTREE) \
    $(wildcard include/config/OF_KOBJ) \
    $(wildcard include/config/OF) \
    $(wildcard include/config/OF_NUMA) \
    $(wildcard include/config/OF_OVERLAY) \
  /root/s666ln-work/src/linux-7.3/include/linux/device-id/of.h \
  /root/s666ln-work/src/linux-7.3/include/linux/property.h \
  /root/s666ln-work/src/linux-7.3/include/linux/fwnode.h \
  /root/s666ln-work/src/linux-7.3/include/linux/proc_fs.h \
    $(wildcard include/config/PROC_PID_ARCH_STATUS) \
  /root/s666ln-work/src/linux-7.3/include/drm/drm_mipi_dsi.h \
  /root/s666ln-work/src/linux-7.3/include/linux/device.h \
    $(wildcard include/config/GENERIC_MSI_IRQ) \
    $(wildcard include/config/ENERGY_MODEL) \
    $(wildcard include/config/PINCTRL) \
    $(wildcard include/config/ARCH_HAS_DMA_OPS) \
    $(wildcard include/config/DMA_DECLARE_COHERENT) \
    $(wildcard include/config/DMA_CMA) \
    $(wildcard include/config/SWIOTLB) \
    $(wildcard include/config/SWIOTLB_DYNAMIC) \
    $(wildcard include/config/PM) \
    $(wildcard include/config/PM_SLEEP) \
    $(wildcard include/config/DEVTMPFS) \
  /root/s666ln-work/src/linux-7.3/include/linux/dev_printk.h \
  /root/s666ln-work/src/linux-7.3/include/linux/energy_model.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/cpufreq.h \
    $(wildcard include/config/CPU_FREQ) \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/topology.h \
    $(wildcard include/config/SCHED_CLUSTER) \
    $(wildcard include/config/SCHED_MC) \
    $(wildcard include/config/CPU_FREQ_GOV_SCHEDUTIL) \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/idle.h \
  /root/s666ln-work/src/linux-7.3/include/linux/sched/sd_flags.h \
  /root/s666ln-work/src/linux-7.3/include/linux/ioport.h \
  /root/s666ln-work/src/linux-7.3/include/linux/klist.h \
  /root/s666ln-work/src/linux-7.3/include/linux/pm.h \
    $(wildcard include/config/VT_CONSOLE_SLEEP) \
    $(wildcard include/config/CXL_SUSPEND) \
    $(wildcard include/config/PM_CLK) \
    $(wildcard include/config/PM_GENERIC_DOMAINS) \
  /root/s666ln-work/src/linux-7.3/include/linux/device/bus.h \
    $(wildcard include/config/ACPI) \
  /root/s666ln-work/src/linux-7.3/include/linux/device/class.h \
  /root/s666ln-work/src/linux-7.3/include/linux/device/devres.h \
    $(wildcard include/config/HAS_IOMEM) \
  /root/s666ln-work/src/linux-7.3/include/linux/device/driver.h \
  /root/s666ln-work/src/linux-7.3/include/linux/device-id/acpi.h \
  /root/s666ln-work/src/linux-7.3/arch/arm64/include/generated/asm/device.h \
  /root/s666ln-work/src/linux-7.3/include/asm-generic/device.h \
  /root/s666ln-work/src/linux-7.3/include/linux/pm_wakeup.h \

dsi_dcs.o: $(deps_dsi_dcs.o)

$(deps_dsi_dcs.o):
