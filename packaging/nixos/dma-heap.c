// SPDX-License-Identifier: GPL-2.0
// The kernel's DMA-BUF heap core and its system heap, as one module. Empty
// where the kernel already provides both built-in. The core and the system
// heap are separate Kconfig options: a kernel can have CONFIG_DMABUF_HEAPS=y
// with CONFIG_DMABUF_HEAPS_SYSTEM=m (or n), in which case only the system heap
// needs to be supplied here. IS_BUILTIN, not IS_ENABLED, is what distinguishes
// "=y" from "=m" on newer kernels.
#include <linux/module.h>

#if !IS_BUILTIN(CONFIG_DMABUF_HEAPS)
#pragma push_macro("module_init")
#undef module_init
#define module_init(start)
#undef subsys_initcall
#define subsys_initcall(start)
#include "core.c"
#pragma pop_macro("module_init")
#endif

#if !IS_BUILTIN(CONFIG_DMABUF_HEAPS_SYSTEM)
#pragma push_macro("module_init")
#undef module_init
#define module_init(start)
#undef subsys_initcall
#define subsys_initcall(start)
#include "system_heap.c"
#pragma pop_macro("module_init")
#endif

#if !IS_BUILTIN(CONFIG_DMABUF_HEAPS) || !IS_BUILTIN(CONFIG_DMABUF_HEAPS_SYSTEM)
static int __init start(void)
{
	int ret = 0;
#if !IS_BUILTIN(CONFIG_DMABUF_HEAPS)
	ret = dma_heap_init();
	if (ret)
		return ret;
#endif
#if !IS_BUILTIN(CONFIG_DMABUF_HEAPS_SYSTEM)
	ret = system_heap_create();
#endif
	return ret;
}
module_init(start);
MODULE_IMPORT_NS("DMA_BUF");
#endif
MODULE_DESCRIPTION("DMA-BUF system heap");
MODULE_LICENSE("GPL");
