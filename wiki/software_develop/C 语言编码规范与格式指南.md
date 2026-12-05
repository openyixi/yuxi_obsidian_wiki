# C 语言编码规范与格式指南

适用于个人 C 项目，示例采用嵌入式 BLE 模块。加入已有工程时，沿用该工程的格式配置与命名约定。

## 1. 参考资料

| 指南 | 建议重点 |
| --- | --- |
| [BARR-C:2018 Embedded C Coding Standard](https://barrgroup.com/embedded-c-coding-standard) | 嵌入式 C 的主要参考。重点读命名、宏、头文件和减少固件缺陷的规则。 |
| [Linux Kernel Coding Style](https://cdn.kernel.org/doc/html/latest/process/coding-style.html) | 适合学习驱动和底层代码的函数组织、错误处理和注释。内核使用显示宽度为 8 的 Tab。 |
| [GNOME C Coding Style](https://developer.gnome.org/documentation/guidelines/programming/coding-style.html) | 对照缩进、大括号与空格的示例，了解同一段 C 代码的不同排版约定。 |

## 2. 缩进、空格与大括号

- 每级缩进 4 个空格，行宽以 100 列为目标。
- 函数定义的左大括号另起一行。控制语句的左大括号放在同一行，`else` 接在前一个右大括号之后。
- `if`、`else`、`for` 和 `while` 的语句体统一加大括号，单行也一样。`switch` 的 `case` 与 `switch` 对齐。
- 控制关键字与左括号之间留一个空格。函数名紧贴左括号，括号内侧留空为零，逗号后留一个空格。
- 赋值、算术、比较和逻辑等二元运算符两侧留空格。一元运算符紧贴操作数，如 `!ready` 和 `&device`。指针声明写成 `ble_device_t *device`。
- 长参数列表换行时每行一个参数。相关语句之间按逻辑分组，用空行隔开。

同一段代码的排版前后对照。

```c
int calculate_sum(int a,int b){if(a>0){return a+b;}else{return b;}}
```

```c
int calculate_sum(int a, int b)
{
    if (a > 0) {
        return a + b;
    } else {
        return b;
    }
}
```

## 3. 命名规则

| 对象 | 约定 | 示例 |
| --- | --- | --- |
| 局部变量、参数、成员 | 小写下划线，有单位时写入名称 | `device_count`、`timeout_ms` |
| 函数 | 小写下划线，公开函数带模块前缀 | `ble_device_init()` |
| 宏、枚举成员 | 全大写下划线，带模块前缀 | `BLE_MAX_DEVICES`、`BLE_STATE_IDLE` |
| 结构体或枚举的类型别名 | 小写下划线，本指南沿用 `_t` 项目约定 | `ble_device_t`、`ble_state_t` |
| 全局或文件内静态变量 | 可按项目约定分别使用 `g_`、`s_` | `g_device_count`、`s_retry_count` |

## 4. 头文件与模块组织

- 使用带模块前缀的 include guard，避免使用保留的前导下划线命名。
- 头文件直接包含其公开声明所需的依赖，确保它能被单独包含。标准库头文件用尖括号，项目头文件用双引号。
- 公开类型、必要的宏和函数声明放在 `.h`。普通函数和全局对象的定义放在 `.c`。仅供当前文件使用的函数和对象用 `static`。
- 实现文件先包含自己的头文件，再分组包含标准库头文件和其他项目头文件。

`ble_device.h`

```c
#ifndef BLE_DEVICE_H
#define BLE_DEVICE_H

#include <stdbool.h>
#include <stdint.h>

typedef enum {
    BLE_STATE_IDLE,
    BLE_STATE_CONNECTED,
} ble_state_t;

typedef struct {
    uint16_t connection_handle;
    ble_state_t state;
    bool encrypted;
} ble_device_t;

int ble_device_init(ble_device_t *device, uint16_t connection_handle);

#endif /* BLE_DEVICE_H */
```

`ble_device.c`

```c
#include "ble_device.h"

#include <stddef.h>

int ble_device_init(ble_device_t *device, uint16_t connection_handle)
{
    if (device == NULL) {
        return -1;
    }

    device->connection_handle = connection_handle;
    device->state = BLE_STATE_IDLE;
    device->encrypted = false;
    return 0;
}
```

一个函数承担一项明确的工作。参数校验可以提前返回。公开接口的注释应说明调用方需要知道的参数约束、返回值和副作用。实现内的注释用来解释硬件限制、协议时序等原因。

## 5. 用 clang-format 统一排版

将下面内容复制到 C 工程根目录的 `.clang-format`。单一配置省略 `Language`，供 C 项目中的 `.c` 和 `.h` 使用。

```yaml
BasedOnStyle: LLVM
IndentWidth: 4
TabWidth: 4
UseTab: Never
ColumnLimit: 100
BreakBeforeBraces: Linux
AllowShortFunctionsOnASingleLine: None
AllowShortIfStatementsOnASingleLine: Never
AllowShortLoopsOnASingleLine: false
AllowAllParametersOfDeclarationOnNextLine: false
BinPackParameters: false
IndentCaseLabels: false
SpaceBeforeParens: ControlStatements
PointerAlignment: Right
DerivePointerAlignment: false
SortIncludes: Never
```

`BreakBeforeBraces: Linux` 使函数的左大括号另起一行，控制语句的大括号同行。包含顺序按上文手动维护。此配置会排版已有大括号，命名与单行语句补括号仍需在代码审查中核对。

```bash
# 预览格式化结果，输出到终端
clang-format --style=file ble_device.c

# 检查格式，适用于提交前检查
clang-format --style=file --dry-run --Werror ble_device.c ble_device.h

# 写回指定文件
clang-format --style=file -i ble_device.c ble_device.h
```

旧工程先选一对 `.c` / `.h` 试跑并查看差异，再决定是否扩大范围。团队项目可统一 clang-format 版本。[LLVM 配置参考](https://clang.llvm.org/docs/ClangFormatStyleOptions.html)

## 6. 学习顺序

1. 对照 GNOME 的示例，练习缩进、空格与大括号。
2. 阅读 BARR-C 的命名、宏和头文件规则，再整理一个自己的模块。
3. 阅读 Linux 内核的函数和注释章节，观察错误路径与正常路径如何组织。
4. 将 `.clang-format` 放进练习工程，先预览，再对改动的文件运行格式检查。
